import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/catalog/brand_catalog.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/tables/tables.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/money/money.dart';
import '../../../theme.dart';
import '../../../router.dart';
import '../../transactions/presentation/transactions_screen.dart';
import '../../transfers/presentation/transfer_sheet.dart';
import 'accounts_screen.dart';

class AccountDetailsScreen extends ConsumerWidget {
  const AccountDetailsScreen({
    super.key,
    required this.accountId,
  });

  final String accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(dbTickProvider);
    final l10n = AppLocalizations.of(context);
    final db = ref.watch(appDatabaseProvider);
    final meId = ref.watch(currentUserIdProvider);
    final locale = ref.watch(appLocaleProvider);
    final hideAmounts = ref.watch(hideAmountsProvider);
    final duo = context.duo;
    final textTheme = Theme.of(context).textTheme;

    final account = db.findAccount(accountId);
    if (account == null ||
        account.archived ||
        account.deletedAt != null ||
        (!account.isCommon && account.ownerId != meId)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.accounts)),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.account_balance_wallet_outlined,
                  size: 48, color: duo.icon),
              const SizedBox(height: 16),
              Text(
                l10n.t('Account unavailable', 'A számla nem elérhető'),
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () => AppShell.goBackOrHome(context),
                child: Text(l10n.t('Back', 'Vissza')),
              ),
            ],
          ),
        ),
      );
    }

    final balanceMinor =
        db.computeAccountBalanceMinor(account.id, currentUserId: meId);

    // Collect all transactions linked to this account
    final linkedTxns = db.transactions.where((t) {
      if (t.deletedAt != null ||
          (t.visibility == VisibilityLevel.private && t.createdBy != meId)) {
        return false;
      }
      return t.accountId == account.id || t.toAccountId == account.id;
    }).toList()
      ..sort((a, b) => b.occurredOn.compareTo(a.occurredOn));

    final scheme = Theme.of(context).colorScheme;
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;

    return Scaffold(
      appBar: AppBar(
          leading: IconButton(
              onPressed: () => AppShell.goBackOrHome(context),
              icon: const Icon(Icons.arrow_back),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip),
          title: Text(account.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          DuoCard(
            padding: const EdgeInsets.all(18),
            margin: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  MerchantAvatar(
                    name: account.name,
                    brandKind: BrandKind.bank,
                    assetPath: CustomPlaceIcons.assetForAccount(account),
                    customColor: account.isCommon ? scheme.primary : duo.icon,
                    size: 46,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Wrap(spacing: 8, runSpacing: 6, children: [
                      DuoBadge(
                        '${accountTypeLabel(account.type, l10n)} · ${account.currency.code}',
                        color: account.isCommon ? scheme.primary : duo.muted,
                      ),
                      DuoBadge(
                        account.isCommon
                            ? l10n.commonAccount
                            : l10n.personalAccount,
                        color: duo.muted,
                      ),
                    ]),
                  ),
                ]),
                const SizedBox(height: 14),
                Text(l10n.t('Recorded balance', 'Rögzített egyenleg'),
                    style: textTheme.labelMedium?.copyWith(color: duo.muted)),
                const SizedBox(height: 4),
                DuoAmount(
                  money: Money(balanceMinor, account.currency),
                  locale: locale,
                  hideAmounts: hideAmounts,
                  animate: true,
                  fontSize: 32,
                ),
                const SizedBox(height: 16),
                if (largeText)
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    OutlinedButton.icon(
                        onPressed: () => TransferSheet.show(context,
                            initialFromAccountId: account.id),
                        icon: const Icon(Icons.swap_horiz, size: 18),
                        label: Text(l10n.transfer)),
                    FilledButton.icon(
                        onPressed: () => AccountsScreen.showAccountDialog(
                            context, db, meId,
                            existing: account),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(
                            l10n.t('Edit account', 'Számla szerkesztése'))),
                  ])
                else
                  Row(children: [
                    Expanded(
                      child: OutlinedButton.icon(
                          onPressed: () => TransferSheet.show(context,
                              initialFromAccountId: account.id),
                          icon: const Icon(Icons.swap_horiz, size: 18),
                          label: Text(l10n.transfer,
                              maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                          onPressed: () => AccountsScreen.showAccountDialog(
                              context, db, meId,
                              existing: account),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: Text(
                              l10n.t('Edit account', 'Számla szerkesztése'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis)),
                    ),
                  ]),
                if (account.type == AccountType.investment) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                      onPressed: () => AccountsScreen.showValuationDialog(
                          context, db, account),
                      icon: const Icon(Icons.candlestick_chart_outlined,
                          size: 18),
                      label: Text(l10n.t(
                          'Update valuation', 'Értékbecslés frissítése'))),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(
              l10n.t('Account history (${linkedTxns.length})',
                  'Számlatörténet (${linkedTxns.length})'),
              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          DuoCard(
            padding: EdgeInsets.zero,
            margin: EdgeInsets.zero,
            child: linkedTxns.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.t(
                              'No transactions recorded for this account yet.',
                              'Még nincs rögzített tranzakció ezen a számlán.'),
                          style:
                              textTheme.bodyMedium?.copyWith(color: duo.muted),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                            onPressed: () => QuickAddTransactionSheet.show(
                                context,
                                initialAccountId: account.id),
                            icon: const Icon(Icons.add, size: 18),
                            label: Text(l10n.quickAdd)),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < linkedTxns.length; i++) ...[
                        if (i > 0) const Divider(indent: 68),
                        Builder(builder: (context) {
                          final t = linkedTxns[i];
                          final incoming = t.kind == TxnKind.income ||
                              (t.kind == TxnKind.transfer &&
                                  t.toAccountId == account.id);
                          final amount = t.kind == TxnKind.transfer &&
                                  t.toAccountId == account.id
                              ? t.toAccountAmountMinor ?? 0
                              : t.accountAmountMinor;
                          final category = t.categoryId == null
                              ? null
                              : db.findCategory(t.categoryId!);
                          final title = t.merchant?.isNotEmpty == true
                              ? t.merchant!
                              : category?.localizedName(locale) ??
                                  (t.kind == TxnKind.transfer
                                      ? l10n.transfer
                                      : t.kind == TxnKind.income
                                          ? l10n.income
                                          : l10n.expense);
                          final accent = incoming
                              ? duo.positive
                              : t.kind == TxnKind.transfer
                                  ? scheme.primary
                                  : parseHexColor(category?.color, duo.icon);
                          final dateLabel = MaterialLocalizations.of(context)
                              .formatMediumDate(t.occurredOn);
                          final subtitle = t.note?.isNotEmpty == true
                              ? '$dateLabel · ${t.note!}'
                              : dateLabel;
                          return DuoMoneyRow(
                            leading: MerchantAvatar(
                              name: t.merchant,
                              brandKind: BrandKind.merchant,
                              category: category?.icon,
                              icon: categoryIconFor(category?.icon,
                                  fallbackKind: t.kind),
                              customColor: accent,
                              size: 40,
                            ),
                            title: title,
                            subtitle: Text(subtitle,
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                            amount:
                                '${incoming ? '+' : '−'}${Money(amount, account.currency).format(locale: locale, hideAmounts: hideAmounts)}',
                            amountColor: incoming ? duo.positive : null,
                            onTap: () => showTransactionDetails(context, t),
                          );
                        }),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
