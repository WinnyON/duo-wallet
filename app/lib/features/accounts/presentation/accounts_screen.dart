import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/auth/backend_session.dart';
import '../../../core/catalog/brand_catalog.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/tables/tables.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../theme.dart';
import '../../../router.dart';
import '../../transfers/presentation/transfer_sheet.dart';

double? parseSignedAccountAmount(String text) {
  final value = text.trim();
  final negative = value.startsWith('-');
  final parsed = parsePositiveAmount(negative ? value.substring(1) : value,
      allowZero: true);
  return parsed == null
      ? null
      : negative
          ? -parsed
          : parsed;
}

String accountTypeLabel(AccountType type, AppLocalizations l10n) =>
    switch (type) {
      AccountType.bank => l10n.t('Bank', 'Bankszámla'),
      AccountType.cash => l10n.t('Cash', 'Készpénz'),
      AccountType.savings => l10n.t('Savings', 'Megtakarítás'),
      AccountType.deposit => l10n.t('Deposit', 'Lekötött betét'),
      AccountType.investment => l10n.t('Investment', 'Befektetés'),
    };
String compoundingLabel(Compounding value, AppLocalizations l10n) =>
    switch (value) {
      Compounding.daily => l10n.t('Daily', 'Naponta'),
      Compounding.monthly => l10n.t('Monthly', 'Havonta'),
      Compounding.quarterly => l10n.t('Quarterly', 'Negyedévente'),
      Compounding.yearly => l10n.t('Yearly', 'Évente'),
    };

class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({super.key});

  static Future<void> showAccountDialog(
      BuildContext context, AppDatabase db, String meId,
      {Account? existing, AccountOwnership? initialOwnership}) async {
    final l10n = AppLocalizations.of(context);
    final form = GlobalKey<FormState>();
    final nameFocus = FocusNode();
    final openingFocus = FocusNode();
    final rateFocus = FocusNode();
    final taxFocus = FocusNode();
    final name = TextEditingController(text: existing?.name ?? '');
    final opening = TextEditingController(
        text: existing == null
            ? '0'
            : Money(existing.openingBalanceMinor, existing.currency)
                .majorAmount
                .toStringAsFixed(2));
    final rate = TextEditingController(
        text: existing?.interestRatePct?.toString() ?? '0');
    final tax =
        TextEditingController(text: (existing?.interestTaxPct ?? 0).toString());
    var type = existing?.type ?? AccountType.bank;
    var ownership =
        existing?.ownership ?? initialOwnership ?? AccountOwnership.personal;
    var currency = existing?.currency ?? CurrencyCode.huf;
    var compounding = existing?.compounding ?? Compounding.monthly;
    final linked = existing != null &&
        db.transactions.any(
            (t) => t.accountId == existing.id || t.toAccountId == existing.id);
    String draft() =>
        '${name.text}|${opening.text}|${rate.text}|${tax.text}|$type|$ownership|$currency|$compounding';
    final initial = draft();
    Future<void> close(BuildContext ctx) async {
      if (await confirmDiscardChanges(ctx, dirty: draft() != initial) &&
          ctx.mounted) {
        Navigator.pop(ctx);
      }
    }

    await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => StatefulBuilder(builder: (ctx, update) {
              final interest =
                  type == AccountType.savings || type == AccountType.deposit;
              final invalid =
                  l10n.t('Enter a valid number.', 'Adj meg érvényes számot.');
              final matchedBank = BrandCatalog.matchBank(name.text);
              final previewAsset = CustomPlaceIcons.assetForAccountType(
                type,
                isCommon: ownership == AccountOwnership.common,
              );
              return PopScope(
                  canPop: false,
                  onPopInvokedWithResult: (didPop, _) {
                    if (!didPop) close(ctx);
                  },
                  child: AlertDialog(
                      scrollable: true,
                      title: Text(existing == null
                          ? l10n.t('New account', 'Új számla')
                          : l10n.t('Edit account', 'Számla szerkesztése')),
                      content: SizedBox(
                        width: 360,
                        child: Form(
                            key: form,
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                              Row(children: [
                                AnimatedBrandAvatar(
                                  transitionKey:
                                      matchedBank?.id ?? previewAsset,
                                  child: MerchantAvatar(
                                    name: name.text,
                                    brandKind: BrandKind.bank,
                                    assetPath: previewAsset,
                                    customColor:
                                        Theme.of(ctx).colorScheme.primary,
                                    size: 44,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextFormField(
                                      controller: name,
                                      focusNode: nameFocus,
                                      onChanged: (_) => update(() {}),
                                      decoration: InputDecoration(
                                          labelText: l10n.t(
                                              'Account name', 'Számla neve')),
                                      validator: (v) =>
                                          v == null || v.trim().isEmpty
                                              ? l10n.t('Enter a name.',
                                                  'Adj meg nevet.')
                                              : null),
                                ),
                              ]),
                              const SizedBox(height: 10),
                              BrandQuickPicker(
                                kind: BrandKind.bank,
                                selectedName: name.text,
                                onSelected: (brand) => update(() {
                                  name.text = brand.name;
                                  if (existing == null) {
                                    type = brand.defaultAccountType;
                                    if (!linked &&
                                        brand.defaultCurrency != null) {
                                      currency = brand.defaultCurrency!;
                                    }
                                  }
                                }),
                              ),
                              const SizedBox(height: 12),
                            DropdownButtonFormField<AccountOwnership>(
                                isExpanded: true,
                                initialValue: ownership,
                                decoration: InputDecoration(
                                    labelText: l10n.t('Ownership / visibility',
                                        'Tulajdon / láthatóság')),
                                items: [
                                  DropdownMenuItem(
                                      value: AccountOwnership.personal,
                                      child: Text(l10n.personalAccount)),
                                  DropdownMenuItem(
                                      value: AccountOwnership.common,
                                      child: Text(l10n.commonAccount))
                                ],
                                onChanged: linked
                                    ? null
                                    : (v) {
                                        if (v != null) {
                                          update(() => ownership = v);
                                        }
                                      }),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<AccountType>(
                                isExpanded: true,
                                initialValue: type,
                                decoration: InputDecoration(
                                    labelText: l10n.t('Type', 'Típus')),
                                items: AccountType.values
                                    .map((t) => DropdownMenuItem(
                                        value: t,
                                        child: Text(accountTypeLabel(t, l10n))))
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) update(() => type = v);
                                }),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<CurrencyCode>(
                                isExpanded: true,
                                initialValue: currency,
                                decoration: InputDecoration(
                                    labelText: l10n.t('Currency', 'Pénznem')),
                                items: CurrencyCode.values
                                    .map((c) => DropdownMenuItem(
                                        value: c, child: Text(c.code)))
                                    .toList(),
                                onChanged: linked
                                    ? null
                                    : (v) {
                                        if (v != null) {
                                          update(() => currency = v);
                                        }
                                      }),
                            if (linked)
                              Text(l10n.t(
                                  'Currency and ownership are fixed because this account has recorded entries.',
                                  'A pénznem és tulajdon rögzített, mert a számlán már vannak tételek.')),
                            const SizedBox(height: 12),
                            TextFormField(
                                controller: opening,
                                focusNode: openingFocus,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true, signed: true),
                                decoration: InputDecoration(
                                    labelText: l10n.t(
                                        'Opening balance', 'Nyitó egyenleg')),
                                validator: (v) =>
                                    parseSignedAccountAmount(v ?? '') == null
                                        ? invalid
                                        : null),
                            if (interest) ...[
                              const SizedBox(height: 12),
                              TextFormField(
                                  controller: rate,
                                  focusNode: rateFocus,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true, signed: true),
                                  decoration: InputDecoration(
                                      labelText: l10n.t(
                                          'Annual interest %', 'Éves kamat %')),
                                  validator: (v) =>
                                      parseSignedAccountAmount(v ?? '') == null
                                          ? invalid
                                          : null),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<Compounding>(
                                  isExpanded: true,
                                  initialValue: compounding,
                                  decoration: InputDecoration(
                                      labelText:
                                          l10n.t('Compounding', 'Tőkésítés')),
                                  items: Compounding.values
                                      .map((c) => DropdownMenuItem(
                                          value: c,
                                          child:
                                              Text(compoundingLabel(c, l10n))))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      update(() => compounding = v);
                                    }
                                  }),
                              const SizedBox(height: 12),
                              TextFormField(
                                  controller: tax,
                                  focusNode: taxFocus,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  decoration: InputDecoration(
                                      labelText: l10n.t(
                                          'Interest tax %', 'Kamatadó %')),
                                  validator: (v) {
                                    final n = parsePositiveAmount(v ?? '',
                                        allowZero: true);
                                    return n == null || n > 100
                                        ? l10n.t(
                                            'Enter a percentage from 0 to 100.',
                                            'Adj meg 0 és 100 közötti százalékot.')
                                        : null;
                                  }),
                            ],
                          ]))),
                      actions: [
                        TextButton(
                            onPressed: () => close(ctx),
                            child: Text(l10n.t('Cancel', 'Mégse'))),
                        FilledButton(
                            onPressed: db.household == null
                                ? null
                                : () {
                                    if (!form.currentState!.validate()) {
                                      final focus = name.text.trim().isEmpty
                                          ? nameFocus
                                          : parseSignedAccountAmount(
                                                      opening.text) ==
                                                  null
                                              ? openingFocus
                                              : interest &&
                                                      parseSignedAccountAmount(
                                                              rate.text) ==
                                                          null
                                                  ? rateFocus
                                                  : taxFocus;
                                      focus.requestFocus();
                                      if (focus.context != null) {
                                        Scrollable.ensureVisible(
                                            focus.context!);
                                      }
                                      return;
                                    }
                                    db.upsertAccount(Account(
                                        id: existing?.id ?? const Uuid().v4(),
                                        householdId: existing?.householdId ??
                                            db.household!.id,
                                        name: name.text.trim(),
                                        type: type,
                                        ownership: ownership,
                                        ownerId: ownership == AccountOwnership.personal
                                            ? existing?.ownerId ?? meId
                                            : null,
                                        currency: currency,
                                        openingBalanceMinor:
                                            Money.fromMajor(parseSignedAccountAmount(opening.text)!, currency)
                                                .amountMinor,
                                        openingDate: existing?.openingDate ??
                                            DateTime.now(),
                                        interestRatePct: interest
                                            ? parseSignedAccountAmount(
                                                rate.text)
                                            : existing?.interestRatePct,
                                        compounding: interest
                                            ? compounding
                                            : existing?.compounding,
                                        interestTaxPct: interest
                                            ? parsePositiveAmount(tax.text,
                                                allowZero: true)!
                                            : existing?.interestTaxPct ?? 0,
                                        maturityDate: existing?.maturityDate,
                                        autoPostInterest:
                                            existing?.autoPostInterest ?? false,
                                        includeInNetWorth:
                                            existing?.includeInNetWorth ?? true,
                                        icon: existing?.icon,
                                        color: existing?.color,
                                        archived: existing?.archived ?? false,
                                        deletedAt: existing?.deletedAt,
                                        updatedAt: DateTime.now()));
                                    Navigator.pop(ctx);
                                  },
                            child: Text(l10n.t('Save', 'Mentés')))
                      ]));
            }));
    for (final focus in [nameFocus, openingFocus, rateFocus, taxFocus]) {
      focus.dispose();
    }
    name.dispose();
    opening.dispose();
    rate.dispose();
    tax.dispose();
  }

  static Future<void> showValuationDialog(
      BuildContext context, AppDatabase db, Account account) async {
    final l10n = AppLocalizations.of(context);
    final form = GlobalKey<FormState>();
    final valueFocus = FocusNode();
    final value = TextEditingController(
        text: Money(db.computeAccountBalanceMinor(account.id), account.currency)
            .majorAmount
            .toStringAsFixed(2));
    final note = TextEditingController();
    final initial = value.text;
    Future<void> close(BuildContext ctx) async {
      if (await confirmDiscardChanges(ctx,
              dirty: value.text != initial || note.text.isNotEmpty) &&
          ctx.mounted) {
        Navigator.pop(ctx);
      }
    }

    await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) close(ctx);
            },
            child: AlertDialog(
                scrollable: true,
                title: Text(l10n.t('Update valuation: ${account.name}',
                    'Értékbecslés: ${account.name}')),
                content: Form(
                    key: form,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      TextFormField(
                          controller: value,
                          focusNode: valueFocus,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                              labelText:
                                  '${l10n.t('Current value', 'Aktuális érték')} (${account.currency.code})'),
                          validator: (v) =>
                              parsePositiveAmount(v ?? '', allowZero: true) ==
                                      null
                                  ? l10n.t('Enter a valid nonnegative value.',
                                      'Adj meg érvényes nemnegatív értéket.')
                                  : null),
                      TextFormField(
                          controller: note,
                          decoration: InputDecoration(
                              labelText: l10n.t('Note', 'Megjegyzés'))),
                    ])),
                actions: [
                  TextButton(
                      onPressed: () => close(ctx),
                      child: Text(l10n.t('Cancel', 'Mégse'))),
                  FilledButton(
                      onPressed: () {
                        if (!form.currentState!.validate()) {
                          valueFocus.requestFocus();
                          return;
                        }
                        db.upsertValuation(AccountValuation(
                            id: const Uuid().v4(),
                            accountId: account.id,
                            valuedOn: DateTime.now(),
                            valueMinor: Money.fromMajor(
                                    parsePositiveAmount(value.text,
                                        allowZero: true)!,
                                    account.currency)
                                .amountMinor,
                            note: note.text.trim().isEmpty
                                ? null
                                : note.text.trim(),
                            createdAt: DateTime.now()));
                        Navigator.pop(ctx);
                      },
                      child: Text(l10n.t('Save snapshot', 'Érték mentése')))
                ])));
    valueFocus.dispose();
    value.dispose();
    note.dispose();
  }

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  Future<void> _showEditPledgeDialog(
      BuildContext context, AppDatabase db, Profile profile) async {
    final l10n = AppLocalizations.of(context);
    final form = GlobalKey<FormState>();
    final valueFocus = FocusNode();
    final value = TextEditingController(
        text: Money(profile.monthlyCommonContributionMinor ?? 0)
            .majorAmount
            .toStringAsFixed(2));
    final initial = value.text;
    Future<void> close(BuildContext ctx) async {
      if (await confirmDiscardChanges(ctx, dirty: value.text != initial) &&
          ctx.mounted) {
        Navigator.pop(ctx);
      }
    }

    await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) close(ctx);
            },
            child: AlertDialog(
                scrollable: true,
                title: Text(l10n.t('Monthly pledge (${profile.displayName})',
                    'Havi vállalás (${profile.displayName})')),
                content: Form(
                    key: form,
                    child: TextFormField(
                        controller: value,
                        focusNode: valueFocus,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                            labelText: l10n.t(
                                'Monthly amount (HUF)', 'Havi összeg (Ft)')),
                        validator: (v) =>
                            parsePositiveAmount(v ?? '', allowZero: true) ==
                                    null
                                ? l10n.t('Enter a valid nonnegative value.',
                                    'Adj meg érvényes nemnegatív értéket.')
                                : null)),
                actions: [
                  TextButton(
                      onPressed: () => close(ctx),
                      child: Text(l10n.t('Cancel', 'Mégse'))),
                  FilledButton(
                      onPressed: () {
                        if (!form.currentState!.validate()) {
                          valueFocus.requestFocus();
                          return;
                        }
                        db.upsertProfile(Profile(
                            id: profile.id,
                            householdId: profile.householdId,
                            displayName: profile.displayName,
                            color: profile.color,
                            locale: profile.locale,
                            avatarType: profile.avatarType,
                            avatarUrl: profile.avatarUrl,
                            monthlyCommonContributionMinor: Money.fromMajor(
                                    parsePositiveAmount(value.text,
                                        allowZero: true)!,
                                    CurrencyCode.huf)
                                .amountMinor,
                            updatedAt: DateTime.now()));
                        Navigator.pop(ctx);
                      },
                      child: Text(l10n.t('Save', 'Mentés')))
                ])));
    valueFocus.dispose();
    value.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(dbTickProvider);
    final l10n = AppLocalizations.of(context);
    final db = ref.watch(appDatabaseProvider);
    final meId = ref.watch(currentUserIdProvider);
    final locale = ref.watch(appLocaleProvider);
    final hideAmounts = ref.watch(hideAmountsProvider);

    final commonAccounts = db.accounts
        .where((a) => a.deletedAt == null && !a.archived && a.isCommon)
        .toList();
    final myPersonalAccounts = db.accounts
        .where((a) =>
            a.deletedAt == null &&
            !a.archived &&
            !a.isCommon &&
            a.ownerId == meId)
        .toList();

    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);

    // Common-account monthly cash-flow calculations
    final contributionsByUser = <String, int>{
      for (final p in db.profiles) p.id: 0,
    };
    var commonExpensesMinor = 0;
    var commonIncomeMinor = 0;

    for (final t in db.transactions) {
      if (t.occurredOn.isBefore(monthStart) ||
          !t.occurredOn.isBefore(DateTime(now.year, now.month + 1))) {
        continue;
      }
      if (t.kind == TxnKind.transfer && t.isContribution) {
        contributionsByUser[t.paidBy] =
            (contributionsByUser[t.paidBy] ?? 0) + t.baseAmountMinor;
      } else if (t.kind == TxnKind.expense && t.paidFromCommon) {
        commonExpensesMinor += t.baseAmountMinor;
      } else if (t.kind == TxnKind.income && t.paidFromCommon) {
        commonIncomeMinor += t.baseAmountMinor;
      }
    }

    int movement(Txn t, String id) {
      if (t.toAccountId == id && t.kind == TxnKind.transfer) {
        return t.toAccountAmountMinor ?? 0;
      }
      if (t.accountId != id) return 0;
      return t.kind == TxnKind.income
          ? t.accountAmountMinor
          : -t.accountAmountMinor;
    }

    String periodBalance(bool closing) {
      return CurrencyCode.values
          .where(
              (currency) => commonAccounts.any((a) => a.currency == currency))
          .map((currency) {
        var total = 0;
        for (final account
            in commonAccounts.where((a) => a.currency == currency)) {
          final boundary =
              closing ? DateTime(now.year, now.month + 1) : monthStart;
          if (closing
              ? !account.openingDate.isBefore(boundary)
              : account.openingDate.isAfter(boundary)) {
            continue;
          }
          total += account.openingBalanceMinor;
          for (final t in db.transactions.where(
              (t) => t.deletedAt == null && t.occurredOn.isBefore(boundary))) {
            total += movement(t, account.id);
          }
        }
        return Money(total, currency)
            .format(locale: locale, hideAmounts: hideAmounts);
      }).join(' / ');
    }

    final duo = context.duo;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isProd = ref.watch(productionModeProvider);
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;

    IconData iconFor(Account a) => switch (a.type) {
          AccountType.savings || AccountType.deposit => Icons.savings_outlined,
          AccountType.investment => Icons.trending_up_rounded,
          AccountType.cash => Icons.payments_outlined,
          AccountType.bank => a.isCommon
              ? Icons.account_balance_outlined
              : Icons.credit_card_outlined,
        };

    Color colorFor(Account a) => a.isCommon
        ? scheme.primary
        : a.type == AccountType.savings || a.type == AccountType.deposit
            ? duo.positive
            : a.type == AccountType.investment
                ? duo.warning
                : duo.icon;

    Widget accountRow(Account account) => Column(
          children: [
            DuoMoneyRow(
              leading: MerchantAvatar(
                name: account.name,
                brandKind: BrandKind.bank,
                assetPath: CustomPlaceIcons.assetForAccount(account),
                icon: iconFor(account),
                customColor: colorFor(account),
                size: 40,
              ),
              title: account.name,
              subtitle: Text(
                  '${accountTypeLabel(account.type, l10n)} · ${account.currency.code}'),
              amount: Money(
                      db.computeAccountBalanceMinor(account.id,
                          currentUserId: meId),
                      account.currency)
                  .format(locale: locale, hideAmounts: hideAmounts),
              trailing: Icon(Icons.chevron_right_rounded,
                  size: 18, color: duo.muted),
              onTap: () => context.push('/accounts/${account.id}'),
            ),
            if (account.type == AccountType.investment)
              Padding(
                padding: const EdgeInsets.fromLTRB(60, 0, 16, 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => AccountsScreen.showValuationDialog(
                        context, db, account),
                    icon: const Icon(Icons.candlestick_chart_outlined, size: 18),
                    label: Text(l10n.t(
                        'Update valuation', 'Értékbecslés frissítése')),
                  ),
                ),
              ),
          ],
        );

    Widget emptyGroup(bool common) => DuoCard(
          padding: const EdgeInsets.all(20),
          margin: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                common
                    ? l10n.t('No common accounts yet.', 'Még nincs közös számla.')
                    : l10n.t(
                        'No personal accounts yet.', 'Még nincs saját számla.'),
                style: textTheme.bodyMedium?.copyWith(color: duo.muted),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => AccountsScreen.showAccountDialog(
                    context, db, meId,
                    initialOwnership: common
                        ? AccountOwnership.common
                        : AccountOwnership.personal),
                icon: const Icon(Icons.add, size: 18),
                label: Text(common
                    ? l10n.t('Add common account', 'Közös számla létrehozása')
                    : l10n.t(
                        'Add personal account', 'Saját számla létrehozása')),
              ),
            ],
          ),
        );

    Widget metricCell(String label, String value, {Color? valueColor}) =>
        DuoWell(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: textTheme.labelSmall?.copyWith(color: duo.muted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Text(
                value,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: valueColor ?? scheme.onSurface,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            onPressed: () => AppShell.openDrawer(context),
            icon: const Icon(Icons.menu),
            tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip),
        title: Text(l10n.accounts),
        actions: [
          IconButton(
              onPressed: () => TransferSheet.show(context),
              tooltip: l10n.transfer,
              icon: const Icon(Icons.swap_horiz)),
          IconButton(
              onPressed: () =>
                  AccountsScreen.showAccountDialog(context, db, meId),
              tooltip: l10n.t('Add account', 'Új számla'),
              icon: const Icon(Icons.add)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // 1. Common Accounts
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
            child: Text(l10n.commonAccount,
                style: textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
          ),
          if (commonAccounts.isEmpty)
            emptyGroup(true)
          else
            DuoCard(
              padding: EdgeInsets.zero,
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < commonAccounts.length; i++) ...[
                    if (i > 0) const Divider(indent: 68),
                    accountRow(commonAccounts[i]),
                  ],
                ],
              ),
            ),

          const SizedBox(height: 20),

          // 2. Personal Accounts
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.personalAccount,
                    style: textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  isProd
                      ? l10n.t('Private to your account.',
                          'Csak a saját fiókodban látható.')
                      : l10n.t(
                          'Visible to your selected local profile.',
                          'A kiválasztott helyi profil számára látható.'),
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (myPersonalAccounts.isEmpty)
            emptyGroup(false)
          else
            DuoCard(
              padding: EdgeInsets.zero,
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < myPersonalAccounts.length; i++) ...[
                    if (i > 0) const Divider(indent: 68),
                    accountRow(myPersonalAccounts[i]),
                  ],
                ],
              ),
            ),

          // 3. Common Account Monthly Summary
          if (commonAccounts.isNotEmpty) ...[
            const SizedBox(height: 20),
            DuoCard(
              padding: const EdgeInsets.all(16),
              margin: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.t('Common account · this month',
                                'Közös számla · aktuális hónap'),
                            style: textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.t(
                                'Monthly pledges and common account cash flow.',
                                'Havi vállalások és közös számla forgalom.'),
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: myPersonalAccounts.isEmpty
                        ? null
                        : () => TransferSheet.show(context,
                            initialFromAccountId: myPersonalAccounts.first.id,
                            initialToAccountId: commonAccounts.first.id),
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(l10n.t(
                        'Record contribution', 'Befizetés rögzítése')),
                  ),
                  if (myPersonalAccounts.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        l10n.t(
                            'Add a personal account to record a contribution.',
                            'Befizetés rögzítéséhez hozz létre saját számlát.'),
                        style: textTheme.bodySmall,
                      ),
                    ),
                  const SizedBox(height: 12),
                  for (final profile in db.profiles)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Builder(builder: (context) {
                        final recorded = contributionsByUser[profile.id] ?? 0;
                        final pledge =
                            profile.monthlyCommonContributionMinor ?? 0;
                        final reached = pledge > 0 && recorded >= pledge;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(children: [
                              UserAvatar(
                                avatarType: profile.avatarType,
                                avatarUrl: profile.avatarUrl,
                                name: profile.displayName,
                                size: 30,
                                color: parseHexColor(
                                    profile.color, scheme.primary),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(profile.displayName,
                                    style: textTheme.titleSmall),
                              ),
                              if (pledge > 0)
                                DuoBadge(
                                  reached
                                      ? l10n.t('Pledge reached',
                                          'Vállalás teljesítve')
                                      : l10n.t('In progress', 'Folyamatban'),
                                  color: reached ? duo.positive : duo.info,
                                ),
                              if (profile.id == meId)
                                IconButton(
                                    onPressed: () => _showEditPledgeDialog(
                                        context, db, profile),
                                    tooltip: l10n.t('Edit monthly pledge',
                                        'Havi vállalás szerkesztése'),
                                    icon: Icon(Icons.edit_outlined,
                                        size: 19, color: duo.muted)),
                            ]),
                            const SizedBox(height: 6),
                            Text(
                              '${Money(recorded).format(locale: locale, hideAmounts: hideAmounts)} / ${Money(pledge).format(locale: locale, hideAmounts: hideAmounts)}',
                              style: textTheme.bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            if (pledge > 0) ...[
                              const SizedBox(height: 6),
                              DuoProgressBar(
                                  progress: (recorded / pledge).clamp(0, 1),
                                  color: reached ? duo.positive : scheme.primary),
                            ],
                          ],
                        );
                      }),
                    ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(),
                  ),
                  if (largeText)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        metricCell(
                            l10n.t('Common expenses', 'Közös kiadások'),
                            Money(commonExpensesMinor).format(
                                locale: locale, hideAmounts: hideAmounts),
                            valueColor: duo.negative),
                        const SizedBox(height: 8),
                        metricCell(
                            l10n.t('Common income', 'Közös bevételek'),
                            Money(commonIncomeMinor).format(
                                locale: locale, hideAmounts: hideAmounts),
                            valueColor: duo.positive),
                        const SizedBox(height: 8),
                        metricCell(
                            l10n.t(
                                'Month opening balance', 'Hónap nyitó egyenlege'),
                            periodBalance(false)),
                        const SizedBox(height: 8),
                        metricCell(
                            l10n.t('Month closing balance',
                                'Hónap záró egyenlege'),
                            periodBalance(true)),
                      ],
                    )
                  else ...[
                    Row(children: [
                      Expanded(
                        child: metricCell(
                            l10n.t('Common expenses', 'Közös kiadások'),
                            Money(commonExpensesMinor).format(
                                locale: locale, hideAmounts: hideAmounts),
                            valueColor: duo.negative),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: metricCell(
                            l10n.t('Common income', 'Közös bevételek'),
                            Money(commonIncomeMinor).format(
                                locale: locale, hideAmounts: hideAmounts),
                            valueColor: duo.positive),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(
                        child: metricCell(
                            l10n.t('Opening balance', 'Nyitó egyenleg'),
                            periodBalance(false)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: metricCell(
                            l10n.t('Closing balance', 'Záró egyenleg'),
                            periodBalance(true)),
                      ),
                    ]),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
