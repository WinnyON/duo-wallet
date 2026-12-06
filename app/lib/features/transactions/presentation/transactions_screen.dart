import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/catalog/brand_catalog.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/tables/tables.dart';
import '../../../core/domain/splits.dart';
import '../../../core/domain/views.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/fx_service.dart';
import '../../../core/money/money.dart';
import '../../../theme.dart';
import '../../../router.dart';
import '../../transfers/presentation/transfer_sheet.dart';
import 'transaction_period_picker.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen(
      {super.key, this.startDate, this.endDate, this.view, this.filterRequest});
  final DateTime? startDate, endDate;
  final String? filterRequest;
  final ExpenseView? view;

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  ExpenseView _selectedView = ExpenseView.together;
  final _search = TextEditingController();
  DateTimeRange? _dates;
  static const pageSize = 25;
  int _page = 0;
  final _scroll = ScrollController();

  void _applyRouteFilters() {
    _search.clear();
    final start = widget.startDate, end = widget.endDate;
    _dates = start != null && end != null && !end.isBefore(start)
        ? DateTimeRange(
            start: DateUtils.dateOnly(start), end: DateUtils.dateOnly(end))
        : rollingTransactionPeriod(DateTime.now(), TransactionPeriod.month);
    if (widget.view != null) _selectedView = widget.view!;
    _page = 0;
  }

  @override
  void initState() {
    super.initState();
    _applyRouteFilters();
  }

  @override
  void didUpdateWidget(covariant TransactionsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.startDate != widget.startDate ||
        oldWidget.endDate != widget.endDate ||
        oldWidget.view != widget.view ||
        oldWidget.filterRequest != widget.filterRequest) {
      _applyRouteFilters();
      if (_scroll.hasClients) _scroll.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(dbTickProvider);
    final l10n = AppLocalizations.of(context);
    final db = ref.watch(appDatabaseProvider);
    final me = ref.watch(currentUserIdProvider);
    final locale = ref.watch(appLocaleProvider);
    final hide = ref.watch(hideAmountsProvider);
    final query = _search.text.trim().toLowerCase();
    final rows = db.transactions.where((t) {
      if (t.deletedAt != null ||
          (t.visibility == VisibilityLevel.private && t.createdBy != me)) {
        return false;
      }
      if (_dates != null &&
          (t.occurredOn.isBefore(_dates!.start) ||
              !t.occurredOn.isBefore(DateTime(
                  _dates!.end.year, _dates!.end.month, _dates!.end.day + 1)))) {
        return false;
      }
      if (query.isNotEmpty &&
          ![
            t.merchant ?? '',
            t.note ?? '',
            ...t.tags,
            if (t.categoryId != null)
              db.findCategory(t.categoryId!)?.localizedName(locale) ?? ''
          ].join(' ').toLowerCase().contains(query)) {
        return false;
      }
      if (t.kind == TxnKind.expense) {
        return isIncludedInView(t, _selectedView, me);
      }
      if (t.kind == TxnKind.income) return incomeFor(t, _selectedView, me) > 0;
      return _selectedView == ExpenseView.together
          ? t.visibility == VisibilityLevel.shared
          : t.createdBy == me || t.visibility == VisibilityLevel.shared;
    }).toList()
      ..sort((a, b) {
        final date = b.occurredOn.compareTo(a.occurredOn);
        if (date != 0) return date;
        final created = b.createdAt.compareTo(a.createdAt);
        return created != 0 ? created : a.id.compareTo(b.id);
      });
    final total =
        rows.fold<int>(0, (sum, t) => sum + amountFor(t, _selectedView, me));
    final income =
        rows.fold<int>(0, (sum, t) => sum + incomeFor(t, _selectedView, me));
    final pageCount =
        rows.isEmpty ? 1 : (rows.length + pageSize - 1) ~/ pageSize;
    _page = _page.clamp(0, pageCount - 1);
    final currentPage = _page;
    final pageStart = currentPage * pageSize;
    final pageRows = rows.skip(pageStart).take(pageSize).toList();
    void goToPage(int page) {
      setState(() => _page = page);
      if (_scroll.hasClients) _scroll.jumpTo(0);
    }

    void reset() => setState(() {
          _page = 0;
          _search.clear();
          _dates =
              rollingTransactionPeriod(DateTime.now(), TransactionPeriod.month);
        });
    final text = Theme.of(context).textTheme;
    final duo = context.duo;
    final scheme = Theme.of(context).colorScheme;
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;

    // Group page rows by calendar day for clean date-grouped cards.
    final dayGroups = <({DateTime date, List<Txn> items})>[];
    for (final t in pageRows) {
      if (dayGroups.isEmpty ||
          !DateUtils.isSameDay(dayGroups.last.date, t.occurredOn)) {
        dayGroups.add((date: t.occurredOn, items: [t]));
      } else {
        dayGroups.last.items.add(t);
      }
    }

    Widget summaryMetric(String label, String formatted,
            {Key? valueKey, Color? color}) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: text.labelSmall?.copyWith(color: duo.muted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatted,
                key: valueKey,
                style: text.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: color ?? scheme.onSurface,
                ),
              ),
            ),
          ],
        );

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            onPressed: () => AppShell.openDrawer(context),
            icon: const Icon(Icons.menu),
            tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip),
        title: Text(l10n.transactions),
        actions: [
          IconButton(
              onPressed: () => TransferSheet.show(context),
              icon: const Icon(Icons.swap_horiz),
              tooltip: l10n.transfer),
          IconButton(
              onPressed: () => QuickAddTransactionSheet.show(context),
              icon: const Icon(Icons.add),
              tooltip: l10n.quickAdd),
        ],
      ),
      body: ListView(
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final view in ExpenseView.values)
              ChoiceChip(
                  selected: _selectedView == view,
                  label: Text(switch (view) {
                    ExpenseView.together => l10n.viewTogether,
                    ExpenseView.individual => l10n.viewIndividual,
                    ExpenseView.myTotal => l10n.viewMyTotal
                  }),
                  onSelected: (_) => setState(() {
                        _selectedView = view;
                        _page = 0;
                      }))
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _search,
            onChanged: (_) => setState(() => _page = 0),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              hintText: l10n.t('Search merchant, note or tag',
                  'Kereskedő, megjegyzés vagy címke keresése'),
              prefixIcon: Icon(Icons.search_rounded, color: duo.muted),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () => setState(() {
                            _search.clear();
                            _page = 0;
                          }),
                      icon: const Icon(Icons.clear),
                      tooltip: l10n.t('Clear search', 'Keresés törlése')),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: BorderSide(color: duo.hairline),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                onPressed: () async {
                  final dates = await showTransactionPeriodPicker(
                      context: context, initialRange: _dates);
                  if (dates != null && mounted) {
                    setState(() {
                      _dates = dates;
                      _page = 0;
                    });
                  }
                },
                icon: const Icon(Icons.calendar_today_outlined, size: 17),
                label: Text(_dates == null
                    ? l10n.t('All dates · choose period',
                        'Minden dátum · időszak választása')
                    : '${MaterialLocalizations.of(context).formatShortDate(_dates!.start)} – ${MaterialLocalizations.of(context).formatShortDate(_dates!.end)}'),
              ),
              if (query.isNotEmpty || _dates != null)
                TextButton(
                    onPressed: reset,
                    child: Text(l10n.t('Clear filters', 'Szűrők törlése'))),
            ],
          ),
          const SizedBox(height: 12),

          // Compact Cash-Flow Summary Card
          DuoCard(
            padding: const EdgeInsets.all(16),
            margin: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _dates == null
                      ? l10n.t('All-time spending · current filters',
                          'Összes eddigi kiadás · aktuális szűrők')
                      : l10n.t('Period spending · current filters',
                          'Időszak kiadásai · aktuális szűrők'),
                  style: text.labelMedium?.copyWith(color: duo.muted),
                ),
                const SizedBox(height: 12),
                if (largeText)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      summaryMetric(
                        l10n.expense,
                        Money(total).format(locale: locale, hideAmounts: hide),
                        valueKey: const ValueKey('transaction-spending-total'),
                      ),
                      const SizedBox(height: 10),
                      summaryMetric(
                        l10n.income,
                        Money(income).format(locale: locale, hideAmounts: hide),
                        valueKey: const ValueKey('transaction-income-total'),
                        color: duo.positive,
                      ),
                      const SizedBox(height: 10),
                      summaryMetric(
                        l10n.t('Balance', 'Egyenleg'),
                        Money(income - total)
                            .format(locale: locale, hideAmounts: hide),
                        color: income - total >= 0 ? duo.positive : duo.negative,
                      ),
                    ],
                  )
                else
                  DuoWell(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: summaryMetric(
                            l10n.expense,
                            Money(total)
                                .format(locale: locale, hideAmounts: hide),
                            valueKey:
                                const ValueKey('transaction-spending-total'),
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 32,
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          color: duo.hairline,
                        ),
                        Expanded(
                          child: summaryMetric(
                            l10n.income,
                            Money(income)
                                .format(locale: locale, hideAmounts: hide),
                            valueKey:
                                const ValueKey('transaction-income-total'),
                            color: duo.positive,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 32,
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          color: duo.hairline,
                        ),
                        Expanded(
                          child: summaryMetric(
                            l10n.t('Balance', 'Egyenleg'),
                            Money(income - total)
                                .format(locale: locale, hideAmounts: hide),
                            color: income - total >= 0
                                ? duo.positive
                                : duo.negative,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          if (rows.isEmpty)
            DuoCard(
              padding: const EdgeInsets.all(24),
              margin: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  DuoIconBox(Icons.receipt_long_outlined,
                      color: duo.muted, size: 44),
                  const SizedBox(height: 12),
                  Text(
                    l10n.t('No matching transactions.',
                        'Nincs megfelelő tranzakció.'),
                    style: text.titleSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  if (query.isNotEmpty || _dates != null)
                    OutlinedButton(
                        onPressed: reset,
                        child: Text(l10n.t('Clear filters', 'Szűrők törlése')))
                  else
                    FilledButton.icon(
                        onPressed: () => QuickAddTransactionSheet.show(context),
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(l10n.quickAdd)),
                ],
              ),
            ),

          for (final group in dayGroups) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
              child: Text(
                MaterialLocalizations.of(context).formatFullDate(group.date),
                style: text.labelMedium?.copyWith(
                  color: duo.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            DuoCard(
              padding: EdgeInsets.zero,
              margin: const EdgeInsets.only(bottom: 8),
              child: Column(
                children: [
                  for (var i = 0; i < group.items.length; i++) ...[
                    if (i > 0) const Divider(indent: 68),
                    Builder(builder: (context) {
                      final t = group.items[i];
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
                      final source = db.findAccount(t.accountId);
                      final accountLabel = source != null &&
                              (source.isCommon || source.ownerId == me)
                          ? source.name
                          : l10n.partnerPersonalAccount;
                      final value = t.kind == TxnKind.expense
                          ? amountFor(t, _selectedView, me)
                          : t.kind == TxnKind.income
                              ? incomeFor(t, _selectedView, me)
                              : t.baseAmountMinor;
                      final accent = t.kind == TxnKind.income
                          ? duo.positive
                          : t.kind == TxnKind.transfer
                              ? scheme.primary
                              : parseHexColor(category?.color, duo.icon);
                      final payerName =
                          db.findProfile(t.paidBy)?.displayName ?? t.paidBy;
                      final subtitleParts = <String>[
                        '$payerName · $accountLabel',
                        if (t.note?.isNotEmpty == true) t.note!,
                        if (t.tags.isNotEmpty) t.tags.join(' · '),
                      ];
                      return KeyedSubtree(
                        key: ValueKey('transaction-row-${t.id}'),
                        child: DuoMoneyRow(
                          padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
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
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                subtitleParts.first,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (subtitleParts.length > 1)
                                Text(
                                  subtitleParts.skip(1).join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.labelSmall
                                      ?.copyWith(color: duo.muted),
                                ),
                            ],
                          ),
                          amount:
                              '${t.kind == TxnKind.income ? '+' : t.kind == TxnKind.expense ? '−' : ''}${Money(value).format(locale: locale, hideAmounts: hide)}',
                          amountColor:
                              t.kind == TxnKind.income ? duo.positive : null,
                          amountSubtitle: t.currency != CurrencyCode.huf
                              ? Money(t.amountMinor, t.currency)
                                  .format(locale: locale, hideAmounts: hide)
                              : null,
                          trailing: PopupMenuButton<String>(
                            tooltip: l10n.t('Options', 'Műveletek'),
                            icon: Icon(Icons.more_vert_rounded,
                                size: 20, color: duo.muted),
                            onSelected: (action) {
                              if (action == 'edit') {
                                QuickAddTransactionSheet.show(context,
                                    existing: t);
                              } else {
                                confirmDeleteTransaction(context, db, t);
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                  value: 'edit',
                                  child: Text(l10n.t('Edit', 'Szerkesztés'))),
                              PopupMenuItem(
                                  value: 'delete',
                                  child: Text(l10n.t('Delete', 'Törlés'))),
                            ],
                          ),
                          onTap: () => showTransactionDetails(context, t),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ],

          if (rows.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(children: [
                Text(
                  l10n.t(
                      '${pageStart + 1}–${pageStart + pageRows.length} of ${rows.length} entries',
                      '${rows.length} tételből ${pageStart + 1}–${pageStart + pageRows.length}'),
                  style: text.bodySmall,
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.center,
                  children: [
                    OutlinedButton.icon(
                        onPressed: currentPage > 0
                            ? () => goToPage(currentPage - 1)
                            : null,
                        icon: const Icon(Icons.chevron_left),
                        label: Text(l10n.t('Previous', 'Előző'))),
                    Text('${currentPage + 1} / $pageCount',
                        style: text.labelLarge),
                    OutlinedButton.icon(
                        onPressed: currentPage + 1 < pageCount
                            ? () => goToPage(currentPage + 1)
                            : null,
                        icon: const Icon(Icons.chevron_right),
                        label: Text(l10n.t('Next', 'Következő'))),
                  ],
                ),
              ]),
            ),
        ],
      ),
    );
  }
}

Future<bool> confirmDeleteTransaction(
    BuildContext context, AppDatabase db, Txn transaction) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
              title: Text(l10n.t('Delete transaction?', 'Tranzakció törlése?')),
              content: Text(
                  '${transaction.merchant ?? l10n.transactions}\n${MaterialLocalizations.of(context).formatMediumDate(transaction.occurredOn)}\n${l10n.t('This removes the recorded account and debt effects.', 'Ez eltávolítja a rögzített számla- és tartozásmódosításokat.')}'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(l10n.t('Cancel', 'Mégse'))),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(l10n.t('Delete', 'Törlés')))
              ]));
  if (confirmed != true) return false;
  db.softDeleteTransaction(transaction.id);
  return true;
}

Future<void> showTransactionDetails(
    BuildContext context, Txn transaction) async {
  await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Consumer(builder: (ctx, ref, _) {
            final db = ref.watch(appDatabaseProvider);
            final meId = ref.watch(currentUserIdProvider);
            final hide = ref.watch(hideAmountsProvider);
            final locale = ref.watch(appLocaleProvider);
            final l10n = AppLocalizations.of(ctx);
            if (transaction.deletedAt != null ||
                (transaction.visibility == VisibilityLevel.private &&
                    transaction.createdBy != meId)) {
              return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(l10n.t('Transaction unavailable.',
                      'A tranzakció nem elérhető.')));
            }
            final category = transaction.categoryId == null
                ? null
                : db.findCategory(transaction.categoryId!);
            final text = Theme.of(ctx).textTheme;
            final duo = ctx.duo;
            final scheme = Theme.of(ctx).colorScheme;
            final title = transaction.merchant?.isNotEmpty == true
                ? transaction.merchant!
                : category?.localizedName(locale) ??
                    (transaction.kind == TxnKind.transfer
                        ? l10n.transfer
                        : transaction.kind == TxnKind.income
                            ? l10n.income
                            : l10n.expense);
            final accent = transaction.kind == TxnKind.income
                ? duo.positive
                : transaction.kind == TxnKind.transfer
                    ? scheme.primary
                    : parseHexColor(category?.color, duo.icon);
            final source = db.findAccount(transaction.accountId);
            final accountLabel = source != null &&
                    (source.isCommon || source.ownerId == meId)
                ? source.name
                : l10n.partnerPersonalAccount;
            final payerName = db.findProfile(transaction.paidBy)?.displayName ??
                transaction.paidBy;
            final prefix = transaction.kind == TxnKind.income
                ? '+'
                : transaction.kind == TxnKind.expense
                    ? '−'
                    : '';

            Widget detailRow(String label, String value) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(label,
                            style: text.bodySmall?.copyWith(color: duo.muted)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 3,
                        child: Text(
                          value,
                          textAlign: TextAlign.end,
                          style: text.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                );

            return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(children: [
                        Expanded(
                            child: Text(
                                l10n.t('Transaction details',
                                    'Tranzakció részletei'),
                                style: text.titleLarge)),
                        IconButton(
                            onPressed: () => Navigator.pop(ctx),
                            icon: const Icon(Icons.close),
                            tooltip: l10n.t('Close', 'Bezárás'))
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        MerchantAvatar(
                          name: transaction.merchant,
                          brandKind: BrandKind.merchant,
                          category: category?.icon,
                          icon: categoryIconFor(category?.icon,
                              fallbackKind: transaction.kind),
                          customColor: accent,
                          size: 46,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.titleMedium),
                              const SizedBox(height: 2),
                              DuoBadge(
                                transaction.scope == Scope.together
                                    ? l10n.viewTogether
                                    : l10n.viewIndividual,
                                color: transaction.scope == Scope.together
                                    ? scheme.primary
                                    : duo.muted,
                              ),
                            ],
                          ),
                        ),
                      ]),
                      const SizedBox(height: 16),
                      Text(
                        '$prefix${Money(transaction.amountMinor, transaction.currency).format(locale: locale, hideAmounts: hide)}',
                        style: text.headlineMedium?.copyWith(
                          color: transaction.kind == TxnKind.income
                              ? duo.positive
                              : null,
                        ),
                      ),
                      const SizedBox(height: 16),
                      DuoWell(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            detailRow(
                                l10n.t('Date', 'Dátum'),
                                MaterialLocalizations.of(ctx)
                                    .formatFullDate(transaction.occurredOn)),
                            if (category != null) ...[
                              const Divider(),
                              detailRow(l10n.t('Category', 'Kategória'),
                                  category.localizedName(locale)),
                            ],
                            const Divider(),
                            detailRow(l10n.t('Account', 'Számla'), accountLabel),
                            const Divider(),
                            detailRow(l10n.t('Paid by', 'Fizette'), payerName),
                            if (transaction.note?.isNotEmpty == true) ...[
                              const Divider(),
                              detailRow(l10n.t('Note', 'Megjegyzés'),
                                  transaction.note!),
                            ],
                            if (transaction.tags.isNotEmpty) ...[
                              const Divider(),
                              detailRow(l10n.t('Tags', 'Címkék'),
                                  transaction.tags.join(' · ')),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(children: [
                        Expanded(
                          child: FilledButton.icon(
                              onPressed: () {
                                Navigator.pop(ctx);
                                QuickAddTransactionSheet.show(context,
                                    existing: transaction);
                              },
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: Text(l10n.t('Edit', 'Szerkesztés'))),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                  foregroundColor: duo.negative),
                              onPressed: () async {
                                if (await confirmDeleteTransaction(
                                        ctx, db, transaction) &&
                                    ctx.mounted) {
                                  Navigator.pop(ctx);
                                }
                              },
                              icon: const Icon(Icons.delete_outline, size: 18),
                              label: Text(l10n.t('Delete', 'Törlés'))),
                        ),
                      ]),
                    ]));
          }));
}

class QuickAddTransactionSheet extends ConsumerStatefulWidget {
  final Txn? existing;
  final String? initialAccountId;
  const QuickAddTransactionSheet(
      {super.key, this.existing, this.initialAccountId});
  static Future<void> show(BuildContext context,
      {Txn? existing, String? initialAccountId}) {
    if (existing?.kind == TxnKind.transfer) {
      return TransferSheet.show(context, existing: existing);
    }
    return showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        useSafeArea: true,
        sheetAnimationStyle: Motion.sheet,
        builder: (_) => QuickAddTransactionSheet(
            existing: existing, initialAccountId: initialAccountId));
  }

  @override
  ConsumerState<QuickAddTransactionSheet> createState() =>
      _QuickAddTransactionSheetState();
}

class _QuickAddTransactionSheetState
    extends ConsumerState<QuickAddTransactionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountFocus = FocusNode();
  final _rateFocus = FocusNode();
  final _accountFocus = FocusNode();
  final _categoryFocus = FocusNode();
  final _amountCtrl = TextEditingController();
  final _fxRateCtrl = TextEditingController(text: '1');
  final _merchantCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _tagsCtrl = TextEditingController();
  TxnKind _kind = TxnKind.expense;
  Scope _scope = Scope.together;
  CurrencyCode _currency = CurrencyCode.huf;
  String? _accountId;
  String? _categoryId;
  int _mySplitPct = 50;
  DateTime _occurredOn = DateTime.now();
  String? _initialDraft;
  bool _closing = false;
  bool _saving = false;
  String get _draft =>
      '$_kind|$_scope|$_currency|$_accountId|$_categoryId|$_mySplitPct|$_occurredOn|${_amountCtrl.text}|${_fxRateCtrl.text}|${_merchantCtrl.text}|${_noteCtrl.text}|${_tagsCtrl.text}';

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _accountId = widget.initialAccountId;
    if (ref.read(partnerUserIdProvider).isEmpty) _scope = Scope.individual;
    if (e != null) {
      _kind = e.kind;
      _scope = e.scope;
      _currency = e.currency;
      _amountCtrl.text =
          Money(e.amountMinor, e.currency).majorAmount.toStringAsFixed(2);
      _fxRateCtrl.text = e.fxRateToBase.toString();
      _accountId = e.accountId;
      _categoryId = e.categoryId;
      _merchantCtrl.text = e.merchant ?? '';
      _noteCtrl.text = e.note ?? '';
      _tagsCtrl.text = e.tags.join(', ');
      _occurredOn = e.occurredOn;
      final me = ref.read(currentUserIdProvider);
      if (e.baseAmountMinor > 0 && e.baseShares.isNotEmpty) {
        _mySplitPct = (((e.baseShares[me] ?? 0) / e.baseAmountMinor) * 100)
            .round()
            .clamp(0, 100);
      }
    }
  }

  @override
  void dispose() {
    for (final focus in [
      _amountFocus,
      _rateFocus,
      _accountFocus,
      _categoryFocus
    ]) {
      focus.dispose();
    }
    for (final c in [
      _amountCtrl,
      _fxRateCtrl,
      _merchantCtrl,
      _noteCtrl,
      _tagsCtrl
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _close() async {
    if (await confirmDiscardChanges(context, dirty: _draft != _initialDraft) &&
        mounted) {
      setState(() => _closing = true);
      Navigator.pop(context);
    }
  }

  void _submit(List<Account> accounts, bool partnerPaid) {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) {
      final focus = parsePositiveAmount(_amountCtrl.text) == null
          ? _amountFocus
          : _currency != CurrencyCode.huf &&
                  parsePositiveRate(_fxRateCtrl.text) == null
              ? _rateFocus
              : _accountId == null
                  ? _accountFocus
                  : _categoryFocus;
      focus.requestFocus();
      if (focus.context != null) Scrollable.ensureVisible(focus.context!);
      return;
    }
    final db = ref.read(appDatabaseProvider);
    final me = ref.read(currentUserIdProvider);
    final partner = ref.read(partnerUserIdProvider);
    final e = widget.existing;
    final selected = accounts.where((a) => a.id == _accountId).firstOrNull;
    if (db.household == null || (!partnerPaid && selected == null)) return;
    final amount =
        Money.fromMajor(parsePositiveAmount(_amountCtrl.text)!, _currency)
            .amountMinor;
    final rate = _currency == CurrencyCode.huf
        ? 1.0
        : parsePositiveRate(_fxRateCtrl.text)!;
    final base = FxService.convertMinor(amount, rate);
    final common = partnerPaid ? e!.paidFromCommon : selected!.isCommon;
    final scope = common
        ? Scope.together
        : !partnerPaid && partner.isEmpty
            ? Scope.individual
            : _scope;
    final split = scope == Scope.together && partner.isNotEmpty
        ? calculatePercentageSplit(
            amountMinor: amount,
            baseAmountMinor: base,
            userA: me,
            userB: partner,
            pctA: _mySplitPct)
        : calculateIndividualSplit(
            amountMinor: amount,
            baseAmountMinor: base,
            ownerId: e?.paidBy ?? me);
    final unchangedSplit = e != null &&
        e.amountMinor == amount &&
        e.baseAmountMinor == base &&
        e.scope == scope &&
        _mySplitPct ==
            (e.baseAmountMinor == 0
                ? 50
                : (((e.baseShares[me] ?? 0) / e.baseAmountMinor) * 100)
                    .round()
                    .clamp(0, 100));
    // Preserve the original split proportions, including rounding, for partner-paid edits.
    Map<String, int> proportional(
        Map<String, int> original, int total, int oldTotal) {
      if (original.isEmpty || oldTotal <= 0) return {};
      final result = <String, int>{};
      var allocated = 0;
      for (final key in original.keys) {
        final value = key == original.keys.last
            ? total - allocated
            : (original[key]! * total / oldTotal).round();
        result[key] = value;
        allocated += value;
      }
      return result;
    }

    final now = DateTime.now();
    setState(() => _saving = true);
    final saved = db.saveTransaction(Txn(
        id: e?.id ?? const Uuid().v4(),
        householdId: e?.householdId ?? db.household!.id,
        kind: _kind,
        scope: scope,
        visibility: scope == Scope.together
            ? VisibilityLevel.shared
            : VisibilityLevel.private,
        occurredOn: _occurredOn,
        amountMinor: amount,
        currency: _currency,
        fxRateToBase: rate,
        fxSource: e?.fxSource ??
            (_currency == CurrencyCode.huf ? FxSource.ecb : FxSource.manual),
        baseAmountMinor: base,
        paidBy: e?.paidBy ?? me,
        paidFromCommon: common,
        accountId: partnerPaid ? e!.accountId : _accountId!,
        accountAmountMinor: e != null &&
                e.currency == _currency &&
                e.accountId == _accountId &&
                e.amountMinor > 0
            ? (e.accountAmountMinor * amount / e.amountMinor).round()
            : (selected!.currency == _currency
                ? amount
                : FxService.convertMinor(
                    amount,
                    ref
                        .read(fxServiceProvider)
                        .getRate(_currency, selected.currency)
                        .rate)),
        categoryId: _categoryId,
        merchant: _merchantCtrl.text.trim().isEmpty
            ? null
            : _merchantCtrl.text.trim(),
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        recurringRuleId: e?.recurringRuleId,
        createdBy: e?.createdBy ?? me,
        createdAt: e?.createdAt ?? now,
        updatedAt: now,
        shares: unchangedSplit
            ? e.shares
            : partnerPaid
                ? proportional(e!.shares, amount, e.amountMinor)
                : split.sharesMinor,
        baseShares: unchangedSplit
            ? e.baseShares
            : partnerPaid
                ? proportional(e!.baseShares, base, e.baseAmountMinor)
                : split.baseSharesMinor,
        tags: _tagsCtrl.text
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList()));
    if (e == null && saved.visibility == VisibilityLevel.shared) {
      db.addActivity(ActivityEvent(
          id: const Uuid().v4(),
          householdId: saved.householdId,
          actorId: me,
          eventType:
              saved.kind == TxnKind.income ? 'income_added' : 'expense_added',
          summaryEn: 'Transaction recorded locally',
          summaryHu: 'Tranzakció helyben rögzítve',
          createdAt: now));
    }
    setState(() => _closing = true);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(dbTickProvider);
    final db = ref.watch(appDatabaseProvider);
    final me = ref.watch(currentUserIdProvider);
    final partner = ref.watch(partnerUserIdProvider);
    final locale = ref.watch(appLocaleProvider);
    final l10n = AppLocalizations.of(context);
    final e = widget.existing;
    final accounts = db.accounts
        .where((a) =>
            a.deletedAt == null &&
            !a.archived &&
            (a.isCommon || a.ownerId == me))
        .toList();
    final partnerPaid = e != null && e.paidBy != me && !e.paidFromCommon;
    final categories = db.categories
        .where(
            (c) => c.kind == (_kind == TxnKind.income ? 'income' : 'expense'))
        .toList();
    if (_initialDraft == null) {
      _accountId ??= accounts.firstOrNull?.id;
      _categoryId ??= categories.firstOrNull?.id;
      _initialDraft = _draft;
    }
    final selected = accounts.where((a) => a.id == _accountId).firstOrNull;
    final common = partnerPaid ? e.paidFromCommon : selected?.isCommon == true;
    final error = l10n.t(
        'Enter a valid positive amount.', 'Adj meg érvényes pozitív összeget.');
    return PopScope(
        canPop: _closing,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _close();
        },
        child: Padding(
            padding: EdgeInsets.fromLTRB(
                20, 4, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
            child: SingleChildScrollView(
                child: Form(
                    key: _formKey,
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(children: [
                            Expanded(
                                child: Text(
                                    e == null
                                        ? l10n.quickAdd
                                        : l10n.t('Edit transaction',
                                            'Tranzakció szerkesztése'),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge)),
                            if (e != null)
                              IconButton(
                                  onPressed: () async {
                                    if (await confirmDeleteTransaction(
                                            context, db, e) &&
                                        context.mounted) {
                                      setState(() => _closing = true);
                                      Navigator.pop(context);
                                    }
                                  },
                                  tooltip: l10n.t('Delete', 'Törlés'),
                                  icon: const Icon(Icons.delete_outline)),
                            IconButton(
                                onPressed: _close,
                                tooltip: l10n.t('Close', 'Bezárás'),
                                icon: const Icon(Icons.close))
                          ]),
                          if (db.household == null ||
                              (accounts.isEmpty && !partnerPaid))
                            Text(l10n.t(
                                'Create an account and local household before recording a transaction.',
                                'Tranzakció rögzítése előtt hozz létre számlát és helyi háztartást.')),
                          if (!partnerPaid)
                            Wrap(spacing: 8, runSpacing: 8, children: [
                              for (final kind in [
                                TxnKind.expense,
                                TxnKind.income
                              ])
                                ChoiceChip(
                                    label: Text(kind == TxnKind.expense
                                        ? l10n.expense
                                        : l10n.income),
                                    selected: _kind == kind,
                                    onSelected: (_) => setState(() {
                                          _kind = kind;
                                          _categoryId = null;
                                        })),
                              if (e == null)
                                ActionChip(
                                    label: Text(l10n.transfer),
                                    onPressed: () async {
                                      if (await confirmDiscardChanges(context,
                                              dirty: _draft != _initialDraft) &&
                                          context.mounted) {
                                        setState(() => _closing = true);
                                        Navigator.pop(context);
                                        TransferSheet.show(context);
                                      }
                                    }),
                            ]),
                          const SizedBox(height: 12),
                          Builder(builder: (context) {
                            final amountField = TextFormField(
                                controller: _amountCtrl,
                                focusNode: _amountFocus,
                                autofocus: false,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: InputDecoration(
                                    labelText: l10n.t('Amount', 'Összeg')),
                                validator: (v) =>
                                    parsePositiveAmount(v ?? '') == null ||
                                            Money.fromMajor(
                                                        parsePositiveAmount(
                                                            v ?? '')!,
                                                        _currency)
                                                    .amountMinor <=
                                                0
                                        ? error
                                        : null);
                            final currencyField =
                                DropdownButtonFormField<CurrencyCode>(
                                    isExpanded: true,
                                    initialValue: _currency,
                                    decoration: InputDecoration(
                                        labelText:
                                            l10n.t('Currency', 'Pénznem')),
                                    items: CurrencyCode.values
                                        .map((c) => DropdownMenuItem(
                                            value: c, child: Text(c.code)))
                                        .toList(),
                                    onChanged: partnerPaid
                                        ? null
                                        : (c) {
                                            if (c != null) {
                                              setState(() {
                                                _currency = c;
                                                _fxRateCtrl.text = ref
                                                    .read(fxServiceProvider)
                                                    .getRate(
                                                        c, CurrencyCode.huf)
                                                    .rate
                                                    .toString();
                                              });
                                            }
                                          });
                            if (MediaQuery.textScalerOf(context).scale(14) >
                                20) {
                              return Column(children: [
                                amountField,
                                const SizedBox(height: 12),
                                currencyField
                              ]);
                            }
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 3, child: amountField),
                                const SizedBox(width: 10),
                                Expanded(flex: 2, child: currencyField),
                              ],
                            );
                          }),
                          const SizedBox(height: 12),
                          Builder(builder: (context) {
                            final matchedBrand =
                                BrandCatalog.matchMerchant(_merchantCtrl.text);
                            final activeCat = categories
                                .where((c) => c.id == _categoryId)
                                .firstOrNull;
                            final typedSuggestions =
                                _merchantCtrl.text.trim().isEmpty
                                    ? const <BrandEntry>[]
                                    : BrandCatalog.search(
                                        BrandKind.merchant,
                                        _merchantCtrl.text,
                                        limit: 4,
                                      )
                                        .where((b) =>
                                            b.name.toLowerCase() !=
                                            _merchantCtrl.text
                                                .trim()
                                                .toLowerCase())
                                        .toList();
                            void selectBrand(BrandEntry brand) {
                              setState(() {
                                _merchantCtrl.text = brand.name;
                                final catId = BrandCatalog.resolveCategoryId(
                                    brand, categories);
                                if (catId != null) _categoryId = catId;
                              });
                            }

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(children: [
                                  AnimatedBrandAvatar(
                                    transitionKey: matchedBrand?.id ??
                                        activeCat?.icon ??
                                        _kind.name,
                                    child: MerchantAvatar(
                                      name: _merchantCtrl.text,
                                      brandKind: BrandKind.merchant,
                                      category: activeCat?.icon,
                                      icon: categoryIconFor(activeCat?.icon,
                                          fallbackKind: _kind),
                                      customColor: parseHexColor(
                                          activeCat?.color,
                                          Theme.of(context)
                                              .colorScheme
                                              .primary),
                                      size: 42,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _merchantCtrl,
                                      onChanged: (_) => setState(() {}),
                                      decoration: InputDecoration(
                                        labelText: l10n.t('Merchant / place',
                                            'Kereskedő / hely'),
                                        hintText: l10n.t(
                                            'Lidl, Wolt, MVM Next...',
                                            'Lidl, Wolt, MVM Next...'),
                                      ),
                                    ),
                                  ),
                                ]),
                                const SizedBox(height: 8),
                                if (typedSuggestions.isNotEmpty)
                                  SizedBox(
                                    height: 44,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      itemCount: typedSuggestions.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(width: 8),
                                      itemBuilder: (_, i) {
                                        final b = typedSuggestions[i];
                                        return ActionChip(
                                          avatar: BrandLogoBadge(
                                              brand: b, size: 22),
                                          label: Text(b.name),
                                          onPressed: () => selectBrand(b),
                                        );
                                      },
                                    ),
                                  )
                                else if (_kind == TxnKind.expense)
                                  BrandQuickPicker(
                                    kind: BrandKind.merchant,
                                    selectedName: _merchantCtrl.text,
                                    onSelected: selectBrand,
                                  ),
                              ],
                            );
                          }),
                          const SizedBox(height: 12),
                          if (partnerPaid)
                            DuoWell(
                              child: Text(l10n.t(
                                  'Paid by ${db.findProfile(e.paidBy)?.displayName ?? l10n.partnerPersonalAccount}. Original private account and split are preserved.',
                                  'Fizette: ${db.findProfile(e.paidBy)?.displayName ?? l10n.partnerPersonalAccount}. Az eredeti privát számla és megosztás megmarad.')),
                            )
                          else
                            DropdownButtonFormField<String>(
                                focusNode: _accountFocus,
                                isExpanded: true,
                                initialValue:
                                    accounts.any((a) => a.id == _accountId)
                                        ? _accountId
                                        : null,
                                decoration: InputDecoration(
                                    labelText: l10n.t('Account', 'Számla'),
                                    helperMaxLines: 5,
                                    helperText: common
                                        ? l10n.t(
                                            'Common account: shared expense with no personal settle-up debt.',
                                            'Közös számla: közös kiadás, személyes elszámolási tartozás nélkül.')
                                        : null),
                                items: accounts
                                    .map((a) => DropdownMenuItem(
                                        value: a.id,
                                        child: Row(children: [
                                          MerchantAvatar(
                                            name: a.name,
                                            brandKind: BrandKind.bank,
                                            assetPath:
                                                CustomPlaceIcons.assetForAccount(
                                                    a),
                                            customColor: a.isCommon
                                                ? Theme.of(context)
                                                    .colorScheme
                                                    .primary
                                                : context.duo.icon,
                                            size: 24,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                                '${a.name} (${a.currency.code})',
                                                overflow:
                                                    TextOverflow.ellipsis),
                                          ),
                                        ])))
                                    .toList(),
                                validator: (v) => v == null
                                    ? l10n.t('Choose an account.',
                                        'Válassz számlát.')
                                    : null,
                                onChanged: (v) => setState(() {
                                      _accountId = v;
                                      if (accounts
                                              .where((a) => a.id == v)
                                              .firstOrNull
                                              ?.isCommon ==
                                          true) {
                                        _scope = Scope.together;
                                      }
                                    })),
                          const SizedBox(height: 12),
                          DropdownButtonFormField<String>(
                              isExpanded: true,
                              key: ValueKey(_kind),
                              focusNode: _categoryFocus,
                              initialValue:
                                  categories.any((c) => c.id == _categoryId)
                                      ? _categoryId
                                      : null,
                              decoration: InputDecoration(
                                  labelText: l10n.t('Category', 'Kategória')),
                              items: categories
                                  .map((c) => DropdownMenuItem(
                                      value: c.id,
                                      child: Row(children: [
                                        MerchantAvatar(
                                          category: c.icon,
                                          icon: categoryIconFor(c.icon),
                                          customColor: parseHexColor(
                                              c.color, context.duo.info),
                                          size: 24,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(c.localizedName(locale),
                                              overflow: TextOverflow.ellipsis),
                                        ),
                                      ])))
                                  .toList(),
                              validator: (v) => v == null
                                  ? l10n.t(
                                      'Choose a category. Create one first if needed.',
                                      'Válassz kategóriát. Ha szükséges, előbb hozz létre egyet.')
                                  : null,
                              onChanged: (v) =>
                                  setState(() => _categoryId = v)),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                                onPressed: () async {
                                  final date = await showDatePicker(
                                      context: context,
                                      initialDate: _occurredOn,
                                      firstDate: DateTime(1900),
                                      lastDate: DateTime(2200));
                                  if (date != null && mounted) {
                                    setState(() => _occurredOn = date);
                                  }
                                },
                                icon: const Icon(Icons.calendar_today_outlined,
                                    size: 18),
                                label: Text(MaterialLocalizations.of(context)
                                    .formatMediumDate(_occurredOn))),
                          ),
                          if (_kind == TxnKind.expense &&
                              !partnerPaid &&
                              !common) ...[
                            const SizedBox(height: 6),
                            Wrap(spacing: 8, runSpacing: 8, children: [
                              for (final scope in Scope.values)
                                ChoiceChip(
                                    label: Text(scope == Scope.together
                                        ? l10n.viewTogether
                                        : l10n.viewIndividual),
                                    selected: _scope == scope,
                                    onSelected: scope == Scope.together &&
                                            partner.isEmpty
                                        ? null
                                        : (_) => setState(() => _scope = scope))
                            ]),
                            if (partner.isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                    l10n.t('Invite a partner to split expenses.',
                                        'Hívj meg egy társat a kiadások megosztásához.'),
                                    style:
                                        Theme.of(context).textTheme.bodySmall),
                              ),
                            if (_scope == Scope.together &&
                                partner.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: _amountCtrl,
                                builder: (context, amountVal, _) {
                                  final myName =
                                      db.findProfile(me)?.displayName ??
                                          l10n.viewIndividual;
                                  final partnerName =
                                      db.findProfile(partner)?.displayName ??
                                          l10n.partnerPersonalAccount;
                                  final parsed =
                                      parsePositiveAmount(amountVal.text);
                                  final totalMinor = parsed == null
                                      ? 0
                                      : Money.fromMajor(parsed, _currency)
                                          .amountMinor;
                                  final split = totalMinor > 0
                                      ? calculatePercentageSplit(
                                          amountMinor: totalMinor,
                                          baseAmountMinor: totalMinor,
                                          userA: me,
                                          userB: partner,
                                          pctA: _mySplitPct,
                                        )
                                      : null;
                                  final myAmountText = split == null
                                      ? '—'
                                      : Money(split.sharesMinor[me]!, _currency)
                                          .format(locale: locale);
                                  final partnerAmountText = split == null
                                      ? '—'
                                      : Money(split.sharesMinor[partner]!,
                                              _currency)
                                          .format(locale: locale);
                                  final large = MediaQuery.textScalerOf(context)
                                          .scale(14) >
                                      20;
                                  final text = Theme.of(context).textTheme;
                                  final duo = context.duo;
                                  Widget shareBlock(
                                    String name,
                                    int pct,
                                    String amount,
                                    CrossAxisAlignment align,
                                    Key amountKey,
                                  ) =>
                                      Column(
                                        crossAxisAlignment: align,
                                        children: [
                                          Text(
                                            '$name · $pct%',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: text.labelMedium?.copyWith(
                                              color: duo.muted,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment:
                                                align == CrossAxisAlignment.end
                                                    ? Alignment.centerRight
                                                    : Alignment.centerLeft,
                                            child: Text(
                                              amount,
                                              key: amountKey,
                                              style: text.titleSmall?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures()
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      );
                                  return DuoWell(
                                    padding: const EdgeInsets.fromLTRB(
                                        14, 12, 14, 4),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        if (large) ...[
                                          shareBlock(
                                            myName,
                                            _mySplitPct,
                                            myAmountText,
                                            CrossAxisAlignment.start,
                                            const ValueKey('split-my-amount'),
                                          ),
                                          const SizedBox(height: 8),
                                          shareBlock(
                                            partnerName,
                                            100 - _mySplitPct,
                                            partnerAmountText,
                                            CrossAxisAlignment.start,
                                            const ValueKey(
                                                'split-partner-amount'),
                                          ),
                                        ] else
                                          Row(
                                            children: [
                                              Expanded(
                                                child: shareBlock(
                                                  myName,
                                                  _mySplitPct,
                                                  myAmountText,
                                                  CrossAxisAlignment.start,
                                                  const ValueKey(
                                                      'split-my-amount'),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: shareBlock(
                                                  partnerName,
                                                  100 - _mySplitPct,
                                                  partnerAmountText,
                                                  CrossAxisAlignment.end,
                                                  const ValueKey(
                                                      'split-partner-amount'),
                                                ),
                                              ),
                                            ],
                                          ),
                                        Slider(
                                            value: _mySplitPct.toDouble(),
                                            min: 0,
                                            max: 100,
                                            divisions: 20,
                                            label: '$_mySplitPct%',
                                            onChanged: (v) => setState(() =>
                                                _mySplitPct = v.round())),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ],
                          const SizedBox(height: 6),
                          ExpansionTile(
                              key: ValueKey(_currency),
                              maintainState: true,
                              initiallyExpanded: _currency != CurrencyCode.huf,
                              shape: const Border(),
                              collapsedShape: const Border(),
                              tilePadding: EdgeInsets.zero,
                              childrenPadding:
                                  const EdgeInsets.only(top: 8, bottom: 8),
                              title: Text(
                                  l10n.t(
                                      'Optional details', 'További részletek'),
                                  style:
                                      Theme.of(context).textTheme.titleSmall),
                              children: [
                                if (_currency != CurrencyCode.huf) ...[
                                  TextFormField(
                                      controller: _fxRateCtrl,
                                      focusNode: _rateFocus,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                              decimal: true),
                                      decoration: InputDecoration(
                                          labelText:
                                              '${l10n.t('Exchange rate', 'Árfolyam')} (${_currency.code} → HUF)'),
                                      validator: (v) =>
                                          parsePositiveRate(v ?? '') == null
                                              ? error
                                              : null),
                                  const SizedBox(height: 12),
                                ],
                                TextFormField(
                                    controller: _noteCtrl,
                                    decoration: InputDecoration(
                                        labelText:
                                            l10n.t('Note', 'Megjegyzés'))),
                                const SizedBox(height: 12),
                                TextFormField(
                                    controller: _tagsCtrl,
                                    decoration: InputDecoration(
                                        labelText: l10n.t(
                                            'Tags (comma separated)',
                                            'Címkék (vesszővel elválasztva)'))),
                              ]),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                              onPressed: !_saving &&
                                      db.household != null &&
                                      (partnerPaid || accounts.isNotEmpty)
                                  ? () => _submit(accounts, partnerPaid)
                                  : null,
                              icon: const Icon(Icons.check),
                              label: Text(l10n.t('Save', 'Mentés'))),
                        ])))));
  }
}
