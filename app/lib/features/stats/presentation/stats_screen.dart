import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/tables/tables.dart';
import '../../../core/domain/insights.dart';
import '../../../core/domain/cash_flow.dart';
import '../../../core/domain/views.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../theme.dart';
import '../../../router.dart';

class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  ExpenseView _view = ExpenseView.together;
  ReportingRange _range = ReportingRange.month;
  bool _upToToday = true;
  int _year = DateTime.now().year, _month = DateTime.now().month;
  bool _bars = false;
  DateTime? _selectedPeriodStart;

  void _openEntries(CashFlowBucket bucket) {
    final end = DateTime(bucket.end.year, bucket.end.month, bucket.end.day - 1);
    context.go(Uri(path: '/transactions', queryParameters: {
      'from': DateFormat('yyyy-MM-dd').format(bucket.start),
      'to': DateFormat('yyyy-MM-dd').format(end),
      'view': _view.name,
      'request': DateTime.now().microsecondsSinceEpoch.toString(),
    }).toString());
  }

  String _bucketLabel(CashFlowBucket bucket, String locale) => switch (_range) {
        ReportingRange.allTime => '${bucket.start.year}',
        ReportingRange.year => DateFormat.yMMMM(locale).format(bucket.start),
        ReportingRange.month ||
        ReportingRange.week =>
          DateFormat.yMMMd(locale).format(bucket.start),
      };

  Color _parseColor(String hex, Color fallback) {
    final cleaned = hex.replaceFirst('#', '');
    final val = int.tryParse('FF$cleaned', radix: 16);
    return val != null ? Color(val) : fallback;
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(dbTickProvider);
    final db = ref.watch(appDatabaseProvider);
    final meId = ref.watch(currentUserIdProvider);
    final hideAmounts = ref.watch(hideAmountsProvider);
    final l10n = AppLocalizations.of(context);
    final localeStr = l10n.locale.languageCode;
    final now = DateTime.now();
    final duo = context.duo;
    final textTheme = Theme.of(context).textTheme;

    final visible = db.transactions
        .where((t) =>
            t.deletedAt == null &&
            (t.visibility == VisibilityLevel.shared || t.createdBy == meId))
        .toList();
    final recordedYears = {
      now.year,
      _year,
      ...visible.map((t) => t.occurredOn.year)
    }.toList()
      ..sort();
    final years = List.generate(recordedYears.last - recordedYears.first + 1,
        (index) => recordedYears.last - index);
    final buckets = cashFlowBuckets(
        transactions: visible,
        range: _range,
        year: _year,
        month: _month,
        view: _view,
        meId: meId,
        now: now,
        upToToday: _upToToday);
    final rangeStart = buckets.first.start, rangeEnd = buckets.last.end;
    final displayEnd =
        (_upToToday || _range == ReportingRange.week) &&
                rangeEnd.subtract(const Duration(days: 1)).isAfter(now)
            ? DateUtils.dateOnly(now)
            : rangeEnd.subtract(const Duration(days: 1));
    final txns = visible
        .where((t) =>
            !t.occurredOn.isBefore(rangeStart) &&
            t.occurredOn.isBefore(rangeEnd))
        .toList();
    final categoryTotals = <String, int>{};
    final merchantTotals = <String, int>{};
    var totalSpendMinor = 0;
    var totalIncomeMinor = 0;
    var myShareTogetherMinor = 0;
    var myIndividualMinor = 0;

    for (final t in txns) {
      if (t.deletedAt != null) continue;
      if (t.kind == TxnKind.expense) {
        final amt = amountFor(t, _view, meId);
        if (amt > 0) {
          totalSpendMinor += amt;
          final catKey = t.categoryId ?? 'uncategorized';
          categoryTotals[catKey] = (categoryTotals[catKey] ?? 0) + amt;
          final merchant = (t.merchant ?? '').trim();
          if (merchant.isNotEmpty) {
            merchantTotals[merchant] = (merchantTotals[merchant] ?? 0) + amt;
          }
        }
        if (t.scope == Scope.together) {
          myShareTogetherMinor += t.baseShares[meId] ?? 0;
        } else if (t.scope == Scope.individual && t.createdBy == meId) {
          myIndividualMinor += t.baseAmountMinor;
        }
      } else if (t.kind == TxnKind.income) {
        totalIncomeMinor += incomeFor(t, _view, meId);
      }
    }

    final savingsRatePct = totalIncomeMinor > 0
        ? ((totalIncomeMinor - totalSpendMinor) / totalIncomeMinor) * 100
        : 0.0;

    final sortedCats = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topMerchants = merchantTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final myCombinedMinor = myShareTogetherMinor + myIndividualMinor;
    final togetherPct = myCombinedMinor > 0
        ? ((myShareTogetherMinor / myCombinedMinor) * 100).round()
        : 0;
    final individualPct = myCombinedMinor > 0 ? 100 - togetherPct : 0;

    final net = totalIncomeMinor - totalSpendMinor;
    final insights = <InsightItem>[
      if (totalIncomeMinor != 0 || totalSpendMinor != 0)
        InsightItem(
            id: 'period-balance',
            titleEn: net >= 0
                ? 'Income exceeds spending by ${Money(net).format(locale: localeStr, hideAmounts: hideAmounts)} in this period.'
                : 'Spending exceeds income by ${Money(-net).format(locale: localeStr, hideAmounts: hideAmounts)} in this period.',
            titleHu: net >= 0
                ? 'A bevétel ${Money(net).format(locale: localeStr, hideAmounts: hideAmounts)} összeggel meghaladja a kiadást ebben az időszakban.'
                : 'A kiadás ${Money(-net).format(locale: localeStr, hideAmounts: hideAmounts)} összeggel meghaladja a bevételt ebben az időszakban.',
            severity:
                net >= 0 ? InsightSeverity.success : InsightSeverity.warning),
      if (sortedCats.isNotEmpty)
        InsightItem(
            id: 'period-category',
            titleEn:
                '${db.findCategory(sortedCats.first.key)?.nameEn ?? 'Uncategorized'} is the largest expense category in this period.',
            titleHu:
                '${db.findCategory(sortedCats.first.key)?.nameHu ?? 'Kategória nélkül'} a legnagyobb kiadási kategória ebben az időszakban.'),
    ];
    final periodIndex =
        buckets.indexWhere((bucket) => bucket.start == _selectedPeriodStart);
    final pickedIndex = periodIndex < 0 ? null : periodIndex;
    final selected = pickedIndex == null ? null : buckets[pickedIndex];
    final trendTitle = switch (_range) {
      ReportingRange.allTime =>
        l10n.t('Yearly Cash-Flow Trend', 'Éves pénzmozgás trend'),
      ReportingRange.year =>
        l10n.t('Monthly Cash-Flow Trend', 'Havi pénzmozgás trend'),
      ReportingRange.month ||
      ReportingRange.week =>
        l10n.t('Daily Cash-Flow Trend', 'Napi pénzmozgás trend'),
    };

    return Scaffold(
      appBar: AppBar(
          leading: IconButton(
              icon: const Icon(Icons.menu),
              tooltip: l10n.t("Menu", "Menü"),
              onPressed: () => AppShell.openDrawer(context)),
          title: Text(l10n.stats)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final option in ReportingRange.values)
              ChoiceChip(
                  label: Text(switch (option) {
                    ReportingRange.week => l10n.t('Week', 'Hét'),
                    ReportingRange.month => l10n.t('Month', 'Hónap'),
                    ReportingRange.year => l10n.t('Year', 'Év'),
                    ReportingRange.allTime => l10n.t('All time', 'Összes idő'),
                  }),
                  selected: _range == option,
                  onSelected: (_) => setState(() {
                        _range = option;
                        _upToToday = true;
                        _selectedPeriodStart = null;
                      })),
          ]),
          if (_range == ReportingRange.year ||
              _range == ReportingRange.month) ...[
            const SizedBox(height: 12),
            Builder(builder: (context) {
              final yearDropdown = DropdownButtonFormField<int?>(
                  key: ValueKey(
                      'statistics-year-field-${_range.name}-$_upToToday'),
                  initialValue: _upToToday ? null : _year,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.t('Year', 'Év')),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text(l10n.t('Latest', 'Legutóbbi'),
                          overflow: TextOverflow.ellipsis),
                    ),
                    for (final y in years)
                      DropdownMenuItem<int?>(value: y, child: Text('$y')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      if (value == null) {
                        _upToToday = true;
                        _year = now.year;
                        _month = now.month;
                      } else {
                        _upToToday = false;
                        _year = value;
                      }
                      _selectedPeriodStart = null;
                    });
                  });
              final monthDropdown = DropdownButtonFormField<int?>(
                  key: ValueKey('statistics-month-field-$_upToToday'),
                  initialValue: _upToToday ? null : _month,
                  isExpanded: true,
                  decoration:
                      InputDecoration(labelText: l10n.t('Month', 'Hónap')),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text(l10n.t('Latest', 'Legutóbbi'),
                          overflow: TextOverflow.ellipsis),
                    ),
                    for (var i = 0; i < 12; i++)
                      DropdownMenuItem<int?>(
                          value: i + 1,
                          child: Text(DateFormat.MMMM(localeStr)
                              .format(DateTime(2000, i + 1)))),
                  ],
                  onChanged: (value) {
                    setState(() {
                      if (value == null) {
                        _upToToday = true;
                        _year = now.year;
                        _month = now.month;
                      } else {
                        _upToToday = false;
                        _month = value;
                      }
                      _selectedPeriodStart = null;
                    });
                  });
              if (_range == ReportingRange.year) {
                return SizedBox(
                    key: const ValueKey('statistics-year'),
                    width: 160,
                    child: yearDropdown);
              }
              final large = MediaQuery.textScalerOf(context).scale(14) > 20;
              if (large) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KeyedSubtree(
                        key: const ValueKey('statistics-year'),
                        child: yearDropdown),
                    const SizedBox(height: 10),
                    KeyedSubtree(
                        key: const ValueKey('statistics-month'),
                        child: monthDropdown),
                  ],
                );
              }
              return Row(children: [
                Expanded(
                    flex: 2,
                    child: KeyedSubtree(
                        key: const ValueKey('statistics-year'),
                        child: yearDropdown)),
                const SizedBox(width: 10),
                Expanded(
                    flex: 3,
                    child: KeyedSubtree(
                        key: const ValueKey('statistics-month'),
                        child: monthDropdown)),
              ]);
            }),
          ],
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 8),
            child: Text(
              '${DateFormat.yMMMd(localeStr).format(rangeStart)} – ${DateFormat.yMMMd(localeStr).format(displayEnd)} • HUF',
              style: textTheme.bodySmall,
            ),
          ),
          if (_view == ExpenseView.myTotal &&
              txns.any((t) =>
                  t.kind == TxnKind.income &&
                  (t.paidFromCommon || t.scope == Scope.together) &&
                  !t.baseShares.containsKey(meId)))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                l10n.t(
                    'Shared income without a recorded personal share is excluded from personal income.',
                    'A rögzített saját részesedés nélküli közös bevétel nem szerepel a saját bevételben.'),
                style: textTheme.bodySmall,
              ),
            ),
          SegmentedButton<ExpenseView>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: ExpenseView.together,
                label: Text(l10n.viewTogether),
              ),
              ButtonSegment(
                value: ExpenseView.myTotal,
                label: Text(l10n.viewMyTotal),
              ),
            ],
            selected: {_view},
            onSelectionChanged: (s) => setState(() {
              _view = s.first;
              _selectedPeriodStart = null;
            }),
          ),
          const SizedBox(height: 14),

          // 1. Spend Overview + Interactive Chart + DuoWell Summary Metrics
          DuoSection(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DuoSectionHeader(
                    title: trendTitle,
                    trailing: ToggleButtons(
                        isSelected: [!_bars, _bars],
                        constraints:
                            const BoxConstraints(minWidth: 44, minHeight: 40),
                        borderRadius: BorderRadius.circular(10),
                        borderColor: duo.hairline,
                        selectedBorderColor:
                            Theme.of(context).colorScheme.primary,
                        selectedColor: Colors.white,
                        fillColor: Theme.of(context).colorScheme.primary,
                        onPressed: (index) =>
                            setState(() => _bars = index == 1),
                        children: [
                          Tooltip(
                              message: l10n.t('Line chart', 'Vonaldiagram'),
                              child: const Icon(Icons.show_chart, size: 20)),
                          Tooltip(
                              message: l10n.t('Bar chart', 'Oszlopdiagram'),
                              child: const Icon(Icons.bar_chart, size: 20))
                        ])),
                const SizedBox(height: 8),
                DuoAmount(
                  money: Money(totalSpendMinor, CurrencyCode.huf),
                  locale: localeStr,
                  hideAmounts: hideAmounts,
                  animate: true,
                  fontSize: 34,
                ),
                const SizedBox(height: 14),
                _CashFlowChart(
                    key: ValueKey(
                        'cash-flow-${_range.name}-$_upToToday-$_year-$_month-${_view.name}-$_bars'),
                    buckets: buckets,
                    range: _range,
                    bars: _bars,
                    locale: localeStr,
                    hideAmounts: hideAmounts,
                    expenseLabel: l10n.expense,
                    incomeLabel: l10n.income,
                    viewEntriesLabel:
                        l10n.t('View entries', 'Tételek megtekintése'),
                    closeLabel: l10n.t('Close', 'Bezárás'),
                    selectedIndex: pickedIndex,
                    bucketTitle: (b) => _bucketLabel(b, localeStr),
                    onSelect: (index) => setState(
                        () => _selectedPeriodStart = buckets[index].start),
                    onClearSelection: () =>
                        setState(() => _selectedPeriodStart = null),
                    onViewEntries:
                        selected == null ? null : () => _openEntries(selected)),
                const SizedBox(height: 14),
                DuoWell(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: _statColumn(
                          context,
                          l10n.expense,
                          Money(totalSpendMinor, CurrencyCode.huf)
                              .formatCompact(
                            locale: localeStr,
                            hideAmounts: hideAmounts,
                          ),
                          duo.negative,
                        ),
                      ),
                      Expanded(
                        child: _statColumn(
                          context,
                          l10n.income,
                          Money(totalIncomeMinor, CurrencyCode.huf)
                              .formatCompact(
                            locale: localeStr,
                            hideAmounts: hideAmounts,
                          ),
                          duo.positive,
                        ),
                      ),
                      Expanded(
                        child: _statColumn(
                          context,
                          l10n.t('Savings Rate', 'Megtakarítási ráta'),
                          totalIncomeMinor > 0
                              ? '${savingsRatePct.toStringAsFixed(1)}%'
                              : '—',
                          savingsRatePct >= 0 ? duo.positive : duo.negative,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 2. Category Breakdown & Donut Chart with Center Total
          DuoSection(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t('Category Breakdown', 'Kategória megoszlás'),
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 16),
                if (sortedCats.isEmpty)
                  Text(
                    l10n.t('No expenses recorded.', 'Nincs rögzített kiadás.'),
                    style: textTheme.bodyMedium?.copyWith(color: duo.muted),
                  )
                else ...[
                  SizedBox(
                    height: 196,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            centerSpaceRadius: 58,
                            sectionsSpace: 3,
                            sections: sortedCats.map((entry) {
                              final cat = db.findCategory(entry.key);
                              final color = cat != null
                                  ? _parseColor(cat.color, duo.muted)
                                  : duo.muted;
                              return PieChartSectionData(
                                value: entry.value.toDouble(),
                                color: color,
                                radius: 32,
                                title: '',
                                titleStyle: textTheme.labelSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              );
                            }).toList(),
                          ),
                          swapAnimationDuration:
                              MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 150),
                        ),
                        SizedBox(
                          width: 104,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                l10n.t('Total', 'Összesen'),
                                style: textTheme.labelSmall?.copyWith(
                                  color: duo.muted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              DuoAmount(
                                money: Money(totalSpendMinor, CurrencyCode.huf),
                                locale: localeStr,
                                hideAmounts: hideAmounts,
                                compact: true,
                                fontSize: 18,
                                alignment: Alignment.center,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Column(
                    children: [
                      for (var i = 0; i < sortedCats.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        Builder(
                          builder: (context) {
                            final entry = sortedCats[i];
                            final cat = db.findCategory(entry.key);
                            final name = cat != null
                                ? cat.localizedName(localeStr)
                                : l10n.t('Uncategorized', 'Kategória nélkül');
                            final color = cat != null
                                ? _parseColor(cat.color, duo.muted)
                                : duo.muted;
                            final ratio = totalSpendMinor > 0
                                ? (entry.value / totalSpendMinor).clamp(0.0, 1.0)
                                : 0.0;
                            final pct = (ratio * 100).round();
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(children: [
                                  Container(
                                      width: 10,
                                      height: 10,
                                      decoration: BoxDecoration(
                                          color: color,
                                          shape: BoxShape.circle)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                      child: Text(name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: textTheme.bodyMedium?.copyWith(
                                              fontWeight: FontWeight.w600))),
                                  const SizedBox(width: 8),
                                  DuoBadge('$pct%', color: color),
                                  const SizedBox(width: 8),
                                  Text(
                                      Money(entry.value, CurrencyCode.huf)
                                          .format(
                                              locale: localeStr,
                                              hideAmounts: hideAmounts),
                                      style: textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w700)),
                                ]),
                                const SizedBox(height: 6),
                                DuoProgressBar(
                                  progress: ratio,
                                  color: color,
                                  height: 5,
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),

          // 3. Shared vs Personal Ratio (from my visible data only)
          DuoSection(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t(
                    'Shared vs Personal Ratio (My Cost)',
                    'Közös vs. Saját arány (Saját költség)',
                  ),
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  '${l10n.viewTogether}: $togetherPct% (${Money(myShareTogetherMinor, CurrencyCode.huf).format(locale: localeStr, hideAmounts: hideAmounts)})  •  '
                  '${l10n.viewIndividual}: $individualPct% (${Money(myIndividualMinor, CurrencyCode.huf).format(locale: localeStr, hideAmounts: hideAmounts)})',
                  style: textTheme.bodySmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 10),
                DuoProgressBar(
                  value: myCombinedMinor > 0
                      ? myShareTogetherMinor / myCombinedMinor
                      : 0.5,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ],
            ),
          ),

          // 4. Top Merchants
          DuoSection(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t('Top Merchants', 'Leggyakoribb kereskedők'),
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (topMerchants.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      l10n.t(
                          'No merchant data yet.', 'Még nincs kereskedő adat.'),
                      style: textTheme.bodyMedium?.copyWith(color: duo.muted),
                    ),
                  )
                else
                  for (var i = 0; i < topMerchants.take(5).length; i++) ...[
                    if (i > 0) const Divider(indent: 52),
                    DuoMoneyRow(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      leading: MerchantAvatar(
                        name: topMerchants[i].key,
                        category: 'Shopping',
                        size: 38,
                      ),
                      title: topMerchants[i].key,
                      amount: Money(topMerchants[i].value, CurrencyCode.huf)
                          .format(
                              locale: localeStr, hideAmounts: hideAmounts),
                    ),
                  ],
              ],
            ),
          ),

          // 5. Active Financial Insights
          DuoSection(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t('Financial Insights', 'Pénzügyi elemzések'),
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                if (insights.isEmpty)
                  Text(
                    l10n.t('No active insights.', 'Nincs aktív elemzés.'),
                    style: textTheme.bodyMedium?.copyWith(color: duo.muted),
                  )
                else
                  for (var i = 0; i < insights.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    Builder(builder: (context) {
                      final item = insights[i];
                      final color = switch (item.severity) {
                        InsightSeverity.warning => duo.warning,
                        InsightSeverity.success => duo.positive,
                        InsightSeverity.info => duo.info,
                      };
                      final icon = switch (item.severity) {
                        InsightSeverity.warning => Icons.warning_amber_rounded,
                        InsightSeverity.success => Icons.check_circle_outline,
                        InsightSeverity.info => Icons.lightbulb_outline,
                      };
                      return DuoWell(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DuoIconBox(icon, color: color, size: 34),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.localizedTitle(localeStr),
                                style: textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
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

  Widget _statColumn(
    BuildContext context,
    String label,
    String value,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ],
    );
  }
}

class _CashFlowChart extends StatelessWidget {
  const _CashFlowChart({
    super.key,
    required this.buckets,
    required this.range,
    required this.bars,
    required this.locale,
    required this.hideAmounts,
    required this.expenseLabel,
    required this.incomeLabel,
    required this.viewEntriesLabel,
    required this.closeLabel,
    required this.selectedIndex,
    required this.bucketTitle,
    required this.onSelect,
    required this.onClearSelection,
    required this.onViewEntries,
  });
  final List<CashFlowBucket> buckets;
  final ReportingRange range;
  final bool bars, hideAmounts;
  final String locale, expenseLabel, incomeLabel, viewEntriesLabel, closeLabel;
  final int? selectedIndex;
  final String Function(CashFlowBucket) bucketTitle;
  final ValueChanged<int> onSelect;
  final VoidCallback onClearSelection;
  final VoidCallback? onViewEntries;

  String _shortAxis(double minorValue) {
    if (hideAmounts) return '••';
    final major = minorValue / 100.0;
    if (major >= 1000000) {
      final m = major / 1000000;
      return '${m >= 10 ? m.round() : m.toStringAsFixed(1)}M';
    }
    if (major >= 1000) {
      final k = major / 1000;
      return '${k >= 10 ? k.round() : k.toStringAsFixed(1)}k';
    }
    return major.round().toString();
  }

  @override
  Widget build(BuildContext context) {
    final duo = context.duo;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final maxMinor = buckets.fold<int>(1,
        (value, b) => math.max(value, math.max(b.expenseMinor, b.incomeMinor)));
    final maxY = maxMinor * 1.18;
    final stride = (buckets.length / 6).ceil().clamp(1, 10000);
    final spansMultipleMonths = buckets.length > 1 &&
        (buckets.first.start.month != buckets.last.start.month ||
            buckets.first.start.year != buckets.last.start.year);
    final titles = FlTitlesData(
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: AxisTitles(
          sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 44,
              interval: maxY / 3,
              getTitlesWidget: (value, meta) {
                if (value <= 0 || value >= maxY * .98) {
                  return const SizedBox.shrink();
                }
                return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(_shortAxis(value),
                          style: text.labelSmall?.copyWith(color: duo.muted),
                          maxLines: 1,
                          overflow: TextOverflow.clip),
                    ));
              })),
      bottomTitles: AxisTitles(
          sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final index = value.round();
                if ((value - index).abs() > .01 ||
                    index < 0 ||
                    index >= buckets.length ||
                    index % stride != 0) {
                  return const SizedBox.shrink();
                }
                final date = buckets[index].start;
                final label = switch (range) {
                  ReportingRange.allTime => '${date.year}',
                  ReportingRange.year => DateFormat.MMM(locale).format(date),
                  ReportingRange.week => DateFormat.E(locale).format(date),
                  ReportingRange.month => spansMultipleMonths
                      ? DateFormat.MMMd(locale).format(date)
                      : '${date.day}',
                };
                final isPicked = selectedIndex == index;
                return InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => onSelect(index),
                    child: SizedBox(
                        height: 48,
                        child: Center(
                            child: Text(label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.labelSmall?.copyWith(
                                  color: isPicked ? scheme.primary : duo.info,
                                  fontWeight: isPicked
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                )))));
              })),
    );
    final grid = FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: maxY / 3,
        getDrawingHorizontalLine: (_) => FlLine(
            color: duo.hairline, strokeWidth: 1, dashArray: const [4, 4]));
    String amount(int value) =>
        Money(value).formatCompact(locale: locale, hideAmounts: hideAmounts);
    String fullAmount(int value) =>
        Money(value).format(locale: locale, hideAmounts: hideAmounts);
    Widget legend(Color color, String label) =>
        Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(label, style: text.labelSmall),
        ]);

    final selectedBucket = selectedIndex != null &&
            selectedIndex! >= 0 &&
            selectedIndex! < buckets.length
        ? buckets[selectedIndex!]
        : null;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 20, runSpacing: 8, children: [
        legend(duo.negative, expenseLabel),
        legend(duo.positive, incomeLabel)
      ]),
      const SizedBox(height: 10),
      AnimatedSwitcher(
        duration: reduceMotion ? Duration.zero : Motion.page,
        switchInCurve: Motion.easeOut,
        switchOutCurve: Motion.easeOut,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(animation),
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        ),
        child: selectedBucket == null
            ? const SizedBox.shrink(key: ValueKey('chart-popup-empty'))
            : Container(
                key: ValueKey('chart-selected-popup-${selectedBucket.start}'),
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                decoration: BoxDecoration(
                  color: duo.heroSurface,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.16),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            bucketTitle(selectedBucket),
                            style: text.labelLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          key: const ValueKey('chart-popup-close'),
                          onPressed: onClearSelection,
                          tooltip: closeLabel,
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                              minWidth: 32, minHeight: 32),
                          icon: const Icon(Icons.close,
                              size: 16, color: Colors.white70),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                  color: duo.negative, shape: BoxShape.circle)),
                          const SizedBox(width: 5),
                          Text(
                            '$expenseLabel: ${fullAmount(selectedBucket.expenseMinor)}',
                            style: text.bodySmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                        ]),
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                  color: duo.positive, shape: BoxShape.circle)),
                          const SizedBox(width: 5),
                          Text(
                            '$incomeLabel: ${fullAmount(selectedBucket.incomeMinor)}',
                            style: text.bodySmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                          ),
                        ]),
                        if (onViewEntries != null)
                          OutlinedButton.icon(
                            key: const ValueKey('chart-view-entries'),
                            onPressed: onViewEntries,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.12),
                              side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.28)),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              minimumSize: const Size(0, 34),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                              textStyle: text.labelMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            icon: const Icon(Icons.receipt_long_outlined,
                                size: 15),
                            label: Text(viewEntriesLabel),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
      Padding(
        padding: const EdgeInsets.only(right: 12),
        child: SizedBox(
            height: 224,
            child: LayoutBuilder(builder: (context, constraints) {
            if (bars) {
              final rodWidth =
                  (constraints.maxWidth / buckets.length / 4).clamp(2.5, 12.0);
              return BarChart(
                  BarChartData(
                    minY: 0,
                    maxY: maxY,
                    titlesData: titles,
                    gridData: grid,
                    borderData: FlBorderData(show: false),
                    barGroups: [
                      for (var i = 0; i < buckets.length; i++)
                        BarChartGroupData(x: i, barsSpace: 2, barRods: [
                          BarChartRodData(
                            toY: buckets[i].expenseMinor.toDouble(),
                            color: duo.negative,
                            width: rodWidth,
                            borderRadius: BorderRadius.circular(2),
                            backDrawRodData: BackgroundBarChartRodData(
                              show: true,
                              toY: maxY,
                              color: selectedIndex == i
                                  ? scheme.primary.withValues(alpha: 0.12)
                                  : Colors.transparent,
                            ),
                          ),
                          BarChartRodData(
                            toY: buckets[i].incomeMinor.toDouble(),
                            color: duo.positive,
                            width: rodWidth,
                            borderRadius: BorderRadius.circular(2),
                            backDrawRodData: BackgroundBarChartRodData(
                              show: true,
                              toY: maxY,
                              color: selectedIndex == i
                                  ? scheme.primary.withValues(alpha: 0.12)
                                  : Colors.transparent,
                            ),
                          ),
                        ])
                    ],
                    barTouchData: BarTouchData(
                        handleBuiltInTouches: true,
                        touchExtraThreshold:
                            const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
                        touchCallback: (event, response) {
                          if (event is FlTapUpEvent && response?.spot != null) {
                            onSelect(response!.spot!.touchedBarGroupIndex);
                          }
                        },
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipColor: (_) => duo.heroSurface,
                          fitInsideHorizontally: true,
                          fitInsideVertically: true,
                          getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                              BarTooltipItem(
                                  '${bucketTitle(buckets[groupIndex])}\n$expenseLabel: ${amount(buckets[groupIndex].expenseMinor)}\n$incomeLabel: ${amount(buckets[groupIndex].incomeMinor)}',
                                  const TextStyle(
                                      color: Colors.white, fontSize: 12)),
                        )),
                  ),
                  swapAnimationDuration: Duration.zero);
            }
            LineChartBarData series(bool income) {
              final lineColor = income ? duo.positive : duo.negative;
              return LineChartBarData(
                spots: [
                  for (var i = 0; i < buckets.length; i++)
                    FlSpot(
                        i.toDouble(),
                        (income
                                ? buckets[i].incomeMinor
                                : buckets[i].expenseMinor)
                            .toDouble())
                ],
                color: lineColor,
                barWidth: 2.5,
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (spot, percent, barData, index) =>
                      FlDotCirclePainter(
                    radius: selectedIndex == index ? 5.5 : 3.2,
                    color: lineColor,
                    strokeWidth: selectedIndex == index ? 2 : 0,
                    strokeColor: Colors.white,
                  ),
                ),
                isCurved: false,
                belowBarData: BarAreaData(
                    show: !income,
                    color: duo.negative.withValues(alpha: .08)),
              );
            }

            return LineChart(
                LineChartData(
                  minX: buckets.length == 1 ? -.5 : 0,
                  maxX: buckets.length == 1
                      ? .5
                      : (buckets.length - 1).toDouble(),
                  minY: 0,
                  maxY: maxY,
                  titlesData: titles,
                  gridData: grid,
                  borderData: FlBorderData(show: false),
                  extraLinesData: selectedIndex == null
                      ? const ExtraLinesData()
                      : ExtraLinesData(verticalLines: [
                          VerticalLine(
                            x: selectedIndex!.toDouble(),
                            color: scheme.primary.withValues(alpha: 0.45),
                            strokeWidth: 1.5,
                            dashArray: const [4, 3],
                          ),
                        ]),
                  lineBarsData: [series(false), series(true)],
                  lineTouchData: LineTouchData(
                      handleBuiltInTouches: true,
                      touchSpotThreshold: 24,
                      touchCallback: (event, response) {
                        if (event is FlTapUpEvent &&
                            response?.lineBarSpots?.isNotEmpty == true) {
                          onSelect(response!.lineBarSpots!.first.spotIndex);
                        }
                      },
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipColor: (_) => duo.heroSurface,
                        fitInsideHorizontally: true,
                        fitInsideVertically: true,
                        getTooltipItems: (spots) {
                          return [
                            for (var i = 0; i < spots.length; i++)
                              LineTooltipItem(
                                  '${i == 0 && spots[i].spotIndex >= 0 && spots[i].spotIndex < buckets.length ? '${bucketTitle(buckets[spots[i].spotIndex])}\n' : ''}${spots[i].barIndex == 0 ? expenseLabel : incomeLabel}: ${amount(spots[i].y.round())}',
                                  const TextStyle(
                                      color: Colors.white, fontSize: 12)),
                          ];
                        },
                      )),
                ),
                duration: Duration.zero);
          })),
      ),
    ]);
  }
}
