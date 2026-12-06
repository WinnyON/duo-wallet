import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/domain/cash_flow.dart';
import '../../../core/l10n/generated/app_localizations.dart';

enum TransactionPeriod { week, month, year }

/// Calendar-aligned period containing [date].
DateTimeRange transactionPeriod(DateTime date, TransactionPeriod period) {
  final day = DateUtils.dateOnly(date);
  return switch (period) {
    TransactionPeriod.week => DateTimeRange(
        start: DateTime(day.year, day.month, day.day - day.weekday + 1),
        end: DateTime(day.year, day.month, day.day - day.weekday + 7)),
    TransactionPeriod.month => DateTimeRange(
        start: DateTime(day.year, day.month),
        end: DateTime(day.year, day.month + 1, 0)),
    TransactionPeriod.year =>
      DateTimeRange(start: DateTime(day.year), end: DateTime(day.year, 12, 31)),
  };
}

/// Rolling whole-period range ending on [endDate] (defaults to today when used
/// as the initial filter, so it always covers a full week/month/year up to the
/// current day rather than collapsing to a single day).
DateTimeRange rollingTransactionPeriod(
    DateTime endDate, TransactionPeriod period) {
  final end = DateUtils.dateOnly(endDate);
  switch (period) {
    case TransactionPeriod.week:
      return DateTimeRange(
        start: DateTime(end.year, end.month, end.day - 6),
        end: end,
      );
    case TransactionPeriod.month:
      return DateTimeRange(
        start: subtractOneMonth(end),
        end: end,
      );
    case TransactionPeriod.year:
      final lastDay = DateTime(end.year - 1, end.month + 1, 0).day;
      return DateTimeRange(
        start: DateTime(
            end.year - 1, end.month, end.day > lastDay ? lastDay : end.day),
        end: end,
      );
  }
}

Future<DateTimeRange?> showTransactionPeriodPicker({
  required BuildContext context,
  DateTimeRange? initialRange,
}) async {
  final l10n = AppLocalizations.of(context);
  final today = DateUtils.dateOnly(DateTime.now());
  final initial = initialRange ??
      rollingTransactionPeriod(today, TransactionPeriod.month);
  var anchor = DateUtils.dateOnly(initial.end);
  var period = TransactionPeriod.values.firstWhere(
      (p) =>
          rollingTransactionPeriod(anchor, p) == initial ||
          transactionPeriod(anchor, p) == initial,
      orElse: () => TransactionPeriod.month);
  var displayMonth = DateTime(anchor.year, anchor.month, 1);
  var customRange = false;

  final result = await showDialog<DateTimeRange>(
    context: context,
    builder: (context) => StatefulBuilder(builder: (context, setState) {
      final range = rollingTransactionPeriod(anchor, period);
      final material = MaterialLocalizations.of(context);
      return AlertDialog(
        title: Text(l10n.t('Select period', 'Időszak kiválasztása')),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final p in TransactionPeriod.values)
                  ChoiceChip(
                    label: Text(switch (p) {
                      TransactionPeriod.week => l10n.t('Week', 'Hét'),
                      TransactionPeriod.month => l10n.t('Month', 'Hónap'),
                      TransactionPeriod.year => l10n.t('Year', 'Év'),
                    }),
                    selected: period == p,
                    onSelected: (_) => setState(() => period = p),
                  ),
                TextButton(
                  onPressed: () {
                    customRange = true;
                    Navigator.pop(context);
                  },
                  child: Text(l10n.t('Date range', 'Dátumtartomány')),
                ),
              ]),
              const SizedBox(height: 10),
              Text(
                l10n.t('Tap an end date (defaults to today).',
                    'Válassz zárónapot (alapértelmezetten ma).'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              _RangeMonthCalendar(
                displayMonth: displayMonth,
                selectedRange: range,
                locale: l10n.locale.languageCode,
                onMonthChanged: (m) => setState(() => displayMonth = m),
                onDaySelected: (day) => setState(() {
                  anchor = day;
                  displayMonth = DateTime(day.year, day.month, 1);
                }),
              ),
              const SizedBox(height: 8),
              Text(
                '${material.formatShortDate(range.start)} – '
                '${material.formatShortDate(range.end)}',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ]),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(material.cancelButtonLabel)),
          FilledButton(
              onPressed: () => Navigator.pop(context, range),
              child: Text(material.okButtonLabel)),
        ],
      );
    }),
  );
  if (!customRange || !context.mounted) return result;
  return showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
      initialDateRange: initialRange ??
          rollingTransactionPeriod(today, TransactionPeriod.month));
}

class _RangeMonthCalendar extends StatelessWidget {
  const _RangeMonthCalendar({
    required this.displayMonth,
    required this.selectedRange,
    required this.locale,
    required this.onMonthChanged,
    required this.onDaySelected,
  });

  final DateTime displayMonth;
  final DateTimeRange selectedRange;
  final String locale;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDaySelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final firstOfMonth = DateTime(displayMonth.year, displayMonth.month, 1);
    final daysInMonth =
        DateTime(displayMonth.year, displayMonth.month + 1, 0).day;
    final leadingBlanks = firstOfMonth.weekday - 1; // Monday = 1
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;
    final weekdayLabels = List.generate(
      7,
      (i) => DateFormat.E(locale).format(DateTime(2024, 1, 1 + i)),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left),
              onPressed: () => onMonthChanged(
                  DateTime(displayMonth.year, displayMonth.month - 1, 1)),
            ),
            Expanded(
              child: Text(
                DateFormat.yMMMM(locale).format(displayMonth),
                textAlign: TextAlign.center,
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right),
              onPressed: () => onMonthChanged(
                  DateTime(displayMonth.year, displayMonth.month + 1, 1)),
            ),
          ],
        ),
        Row(
          children: [
            for (final label in weekdayLabels)
              Expanded(
                child: Center(
                  child: Text(
                    label.length > 2 ? label.substring(0, 2) : label,
                    style: text.labelSmall,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (var row = 0; row < totalCells ~/ 7; row++)
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(
                  child: Builder(builder: (context) {
                    final dayNum = row * 7 + col - leadingBlanks + 1;
                    if (dayNum < 1 || dayNum > daysInMonth) {
                      return const SizedBox(height: 36);
                    }
                    final day =
                        DateTime(displayMonth.year, displayMonth.month, dayNum);
                    final isStart = DateUtils.isSameDay(day, selectedRange.start);
                    final isEnd = DateUtils.isSameDay(day, selectedRange.end);
                    final inRange = !day.isBefore(selectedRange.start) &&
                        !day.isAfter(selectedRange.end);
                    return InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => onDaySelected(day),
                      child: Container(
                        height: 36,
                        margin: const EdgeInsets.symmetric(vertical: 1),
                        decoration: BoxDecoration(
                          color: (isStart || isEnd)
                              ? scheme.primary
                              : inRange
                                  ? scheme.primary.withValues(alpha: 0.14)
                                  : Colors.transparent,
                          borderRadius: BorderRadius.horizontal(
                            left: Radius.circular(
                                isStart || col == 0 ? 18 : 0),
                            right:
                                Radius.circular(isEnd || col == 6 ? 18 : 0),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$dayNum',
                          style: text.bodySmall?.copyWith(
                            fontWeight: (isStart || isEnd)
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: (isStart || isEnd)
                                ? scheme.onPrimary
                                : scheme.onSurface,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
            ],
          ),
      ],
    );
  }
}
