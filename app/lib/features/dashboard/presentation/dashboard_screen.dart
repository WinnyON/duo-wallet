import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/auth/backend_session.dart';
import '../../../core/auth/cloud_status.dart';
import '../../../core/catalog/brand_catalog.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/tables/tables.dart';
import '../../../core/domain/balance.dart';
import '../../../core/domain/views.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/fx_service.dart';
import '../../../core/money/money.dart';
import '../../../router.dart';
import '../../../theme.dart';
import '../../transactions/presentation/transactions_screen.dart';
import '../../transfers/presentation/transfer_sheet.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(dbTickProvider);
    final l = AppLocalizations.of(context);
    final db = ref.watch(appDatabaseProvider);
    final fx = ref.watch(fxServiceProvider);
    final me = ref.watch(currentUserIdProvider);
    final partner = ref.watch(partnerUserIdProvider);
    final locale = ref.watch(appLocaleProvider);
    final hide = ref.watch(hideAmountsProvider);
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final duo = context.duo;
    final now = DateTime.now();
    final month = db.transactions.where((t) =>
        t.deletedAt == null &&
        t.occurredOn.year == now.year &&
        t.occurredOn.month == now.month);
    int total(ExpenseView view) =>
        month.fold(0, (sum, t) => sum + amountFor(t, view, me));
    final accounts = db.accounts
        .where((a) => !a.archived && (a.isCommon || a.ownerId == me))
        .toList();
    var totalBalanceHuf = 0;
    for (final a in accounts) {
      final bal = db.computeAccountBalanceMinor(a.id, currentUserId: me);
      totalBalanceHuf += a.currency == CurrencyCode.huf
          ? bal
          : FxService.convertMinor(
              bal, fx.getRate(a.currency, CurrencyCode.huf).rate);
    }
    final recent = db.transactions
        .where((t) =>
            t.deletedAt == null &&
            (t.visibility == VisibilityLevel.shared || t.createdBy == me))
        .toList()
      ..sort((a, b) => b.occurredOn.compareTo(a.occurredOn));
    final balance = computeSettleUpBalance(
        meId: me,
        partnerId: partner,
        transactions: db.transactions,
        settlements: db.settlements);
    final profile = db.findProfile(me);
    final name = profile?.displayName ?? '';
    final partnerName =
        db.findProfile(partner)?.displayName ?? l.t('Your partner', 'A párod');
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 60,
        titleSpacing: 0,
        leading: IconButton(
          tooltip: l.t('Menu', 'Menü'),
          icon: const Icon(Icons.menu),
          onPressed: () => AppShell.openDrawer(context),
        ),
        title: DuoTapScale(
          pressedScale: 0.97,
          child: Material(
            color: Colors.white,
            shape: StadiumBorder(
              side: BorderSide(color: duo.hairline),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.go('/accounts'),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: Image.asset(
                        'assets/icons/cash.png',
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
                        frameBuilder: (_, child, frame, wasSync) =>
                            wasSync || frame != null
                                ? child
                                : Icon(Icons.account_balance_wallet_outlined,
                                    size: 16, color: scheme.primary),
                        errorBuilder: (_, __, ___) => Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 16,
                            color: scheme.primary),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        MediaQuery.sizeOf(context).width < 345
                            ? Money(totalBalanceHuf).formatCompact(
                                locale: locale, hideAmounts: hide)
                            : Money(totalBalanceHuf)
                                .format(locale: locale, hideAmounts: hide),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded,
                        size: 16, color: duo.muted),
                  ],
                ),
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: l.t('Search entries', 'Tételek keresése'),
            onPressed: () => context.go('/transactions'),
            icon: const Icon(Icons.search_rounded),
          ),
          IconButton(
            tooltip: l.t(
                'Hide / Show Amounts', 'Összegek elrejtése / mutatása'),
            onPressed: () =>
                ref.read(hideAmountsProvider.notifier).state = !hide,
            icon: Icon(hide
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: IconButton(
              tooltip: l.t('Profile', 'Profil'),
              onPressed: () => context.push('/auth'),
              icon: UserAvatar(
                avatarType: profile?.avatarType ?? 'initials',
                avatarUrl: profile?.avatarUrl,
                name: name.isEmpty ? l.appName : name,
                size: 30,
                color: parseHexColor(profile?.color, scheme.primary),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
            if (ref.watch(productionModeProvider))
              const CloudStatusCard(compact: true)
            else
              Padding(
                padding: const EdgeInsets.only(bottom: 8, left: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: DuoBadge(
                    l.t('Demo · temporary data', 'Demó · ideiglenes adatok'),
                    color: duo.muted,
                  ),
                ),
              ),

            // Hero Monthly Spending Card
            DuoEntrance(
              index: 0,
              child: DuoCard(
              padding: const EdgeInsets.all(18),
              margin: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l.t('Together this month',
                              'Közös kiadások ebben a hónapban'),
                          style: text.labelLarge?.copyWith(color: duo.muted),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  DuoAmount(
                    money: Money(total(ExpenseView.together)),
                    locale: locale,
                    hideAmounts: hide,
                    animate: true,
                    fontSize: 36,
                  ),
                  const SizedBox(height: 16),
                  DuoWell(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    child: largeText
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _subMetric(context, l.viewMyTotal,
                                  total(ExpenseView.myTotal), locale, hide),
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 10),
                                child: Divider(),
                              ),
                              _subMetric(context, l.viewIndividual,
                                  total(ExpenseView.individual), locale, hide),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: _subMetric(
                                    context,
                                    l.viewMyTotal,
                                    total(ExpenseView.myTotal),
                                    locale,
                                    hide),
                              ),
                              Container(
                                width: 1,
                                height: 38,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                color: duo.hairline,
                              ),
                              Expanded(
                                child: _subMetric(
                                    context,
                                    l.viewIndividual,
                                    total(ExpenseView.individual),
                                    locale,
                                    hide),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 16),
                  if (largeText || MediaQuery.sizeOf(context).width < 340)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton.icon(
                            onPressed: () =>
                                QuickAddTransactionSheet.show(context),
                            icon: const Icon(Icons.add, size: 19),
                            label: Text(l.quickAdd)),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                            onPressed: () => TransferSheet.show(context),
                            icon: const Icon(Icons.swap_horiz, size: 19),
                            label: Text(l.transfer)),
                      ],
                    )
                  else
                    Row(children: [
                      Expanded(
                        child: FilledButton.icon(
                            onPressed: () =>
                                QuickAddTransactionSheet.show(context),
                            icon: const Icon(Icons.add, size: 19),
                            label: Text(l.quickAdd,
                                maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                            onPressed: () => TransferSheet.show(context),
                            icon: const Icon(Icons.swap_horiz, size: 19),
                            label: Text(l.transfer,
                                maxLines: 1, overflow: TextOverflow.ellipsis)),
                      ),
                    ]),
                ],
              ),
            ),
            ),

            const SizedBox(height: 12),

            // Settle-Up Banner
            DuoEntrance(
              index: 1,
              child: balance.someoneOwes
                  ? DuoCard(
                      isHero: true,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      margin: EdgeInsets.zero,
                      onTap: () => context.go('/settle-up'),
                      child: Row(children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(Icons.swap_horiz_rounded,
                              color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                balance.partnerOwesMe
                                    ? l.t('$partnerName owes you',
                                        '$partnerName tartozik neked')
                                    : l.t('You owe $partnerName',
                                        'Tartozol neki: $partnerName'),
                                style: text.bodySmall?.copyWith(
                                    color:
                                        Colors.white.withValues(alpha: 0.82)),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                Money(balance.absoluteOwedMinor)
                                    .format(locale: locale, hideAmounts: hide),
                                style: text.titleLarge?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            color: Colors.white.withValues(alpha: 0.85)),
                      ]),
                    )
                  : DuoCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      margin: EdgeInsets.zero,
                      onTap: () => context.go('/settle-up'),
                      child: Row(children: [
                        DuoIconBox(Icons.check_circle_outline_rounded,
                            color: duo.positive, size: 36),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l.t('All settled up', 'Minden elszámolva'),
                            style: text.titleSmall,
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: duo.muted),
                      ]),
                    ),
            ),

            const SizedBox(height: 20),

            // Accounts Section
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 4),
              child: DuoSectionHeader(
                title: l.accounts,
                trailingLabel: l.t('View all', 'Összes'),
                onTap: () => context.go('/accounts'),
              ),
            ),
            DuoEntrance(
              index: 2,
              child: DuoCard(
                padding: EdgeInsets.zero,
                margin: EdgeInsets.zero,
                child: accounts.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(18),
                        child: Text(
                          l.t('Add an account to track your money.',
                              'Adj hozzá egy számlát a pénzügyeid követéséhez.'),
                          style: text.bodyMedium?.copyWith(color: duo.muted),
                        ),
                      )
                    : Column(
                        children: [
                          for (var i = 0; i < accounts.take(3).length; i++) ...[
                            if (i > 0) const Divider(indent: 68),
                            Builder(builder: (context) {
                              final account = accounts[i];
                              final accent = account.isCommon
                                  ? scheme.primary
                                  : account.type == AccountType.savings ||
                                          account.type == AccountType.deposit
                                      ? duo.positive
                                      : duo.icon;
                              final icon = switch (account.type) {
                                AccountType.savings ||
                                AccountType.deposit =>
                                  Icons.savings_outlined,
                                AccountType.investment =>
                                  Icons.trending_up_rounded,
                                AccountType.cash =>
                                  Icons.account_balance_wallet_outlined,
                                AccountType.bank => account.isCommon
                                    ? Icons.account_balance_outlined
                                    : Icons.credit_card_outlined,
                              };
                              return DuoMoneyRow(
                                leading: MerchantAvatar(
                                  name: account.name,
                                  brandKind: BrandKind.bank,
                                  assetPath:
                                      CustomPlaceIcons.assetForAccount(account),
                                  icon: icon,
                                  customColor: accent,
                                  size: 40,
                                ),
                                title: account.name,
                                subtitle: Text(account.isCommon
                                    ? l.commonAccount
                                    : l.personalAccount),
                                amount: Money(
                                        db.computeAccountBalanceMinor(
                                            account.id,
                                            currentUserId: me),
                                        account.currency)
                                    .format(locale: locale, hideAmounts: hide),
                                trailing: Icon(Icons.chevron_right_rounded,
                                    size: 18, color: duo.muted),
                                onTap: () =>
                                    context.push('/accounts/${account.id}'),
                              );
                            }),
                          ],
                        ],
                      ),
              ),
            ),

            const SizedBox(height: 20),

            // Recent Transactions Section
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 4),
              child: DuoSectionHeader(
                title: l.t('Recent transactions', 'Legutóbbi tranzakciók'),
                trailingLabel: l.t('View all', 'Összes'),
                onTap: () => context.go('/transactions'),
              ),
            ),
            DuoEntrance(
              index: 3,
              child: DuoCard(
                padding: EdgeInsets.zero,
                margin: EdgeInsets.zero,
                child: recent.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(18),
                        child: Text(
                          l.t('No transactions yet. Add your first expense.',
                              'Még nincs tranzakció. Rögzítsd az első kiadást.'),
                          style: text.bodyMedium?.copyWith(color: duo.muted),
                        ),
                      )
                    : Column(
                        children: [
                          for (var i = 0; i < recent.take(4).length; i++) ...[
                            if (i > 0) const Divider(indent: 68),
                            Builder(builder: (context) {
                              final t = recent[i];
                              final cat = t.categoryId == null
                                  ? null
                                  : db.findCategory(t.categoryId!);
                              final catName = cat?.localizedName(locale);
                              final title = t.merchant?.isNotEmpty == true
                                  ? t.merchant!
                                  : catName ??
                                      (t.kind == TxnKind.transfer
                                          ? l.transfer
                                          : t.kind == TxnKind.income
                                              ? l.income
                                              : l.t(
                                                  'Transaction', 'Tranzakció'));
                              final dateText =
                                  DateFormat.MMMd(locale).format(t.occurredOn);
                              final subtitleText =
                                  catName != null && catName != title
                                      ? '$catName · $dateText'
                                      : dateText;
                              final color = t.kind == TxnKind.income
                                  ? duo.positive
                                  : t.kind == TxnKind.transfer
                                      ? scheme.primary
                                      : parseHexColor(cat?.color, duo.icon);
                              final prefix = t.kind == TxnKind.income
                                  ? '+'
                                  : t.kind == TxnKind.expense
                                      ? '−'
                                      : '';
                              return DuoMoneyRow(
                                leading: MerchantAvatar(
                                  name: t.merchant,
                                  brandKind: BrandKind.merchant,
                                  category: cat?.icon,
                                  icon: categoryIconFor(cat?.icon,
                                      fallbackKind: t.kind),
                                  customColor: color,
                                  size: 40,
                                ),
                                title: title,
                                subtitle: Text(subtitleText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                                amount:
                                    '$prefix${Money(t.amountMinor, t.currency).format(locale: locale, hideAmounts: hide)}',
                                amountColor: t.kind == TxnKind.income
                                    ? duo.positive
                                    : null,
                                onTap: () => showTransactionDetails(context, t),
                              );
                            }),
                          ],
                        ],
                      ),
              ),
            ),
          ],
      ),
    );
  }

  Widget _subMetric(BuildContext context, String label, int value,
      String locale, bool hide) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: text.labelSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
        const SizedBox(height: 4),
        DuoAmount(
          money: Money(value),
          locale: locale,
          hideAmounts: hide,
          fontSize: 18,
        ),
      ],
    );
  }
}
