import '../db/tables/tables.dart';
import 'views.dart';

enum ReportingRange { week, month, year, allTime }

class CashFlowBucket {
  const CashFlowBucket(
      {required this.start,
      required this.end,
      required this.expenseMinor,
      required this.incomeMinor});
  final DateTime start, end;
  final int expenseMinor, incomeMinor;
  int get balanceMinor => incomeMinor - expenseMinor;
  bool contains(DateTime date) => !date.isBefore(start) && date.isBefore(end);
}

DateTime subtractOneMonth(DateTime date) {
  final targetMonthStart = DateTime(date.year, date.month - 1, 1);
  final lastDay = DateTime(targetMonthStart.year, targetMonthStart.month + 1, 0).day;
  return DateTime(
      targetMonthStart.year, targetMonthStart.month, date.day > lastDay ? lastDay : date.day);
}

List<CashFlowBucket> cashFlowBuckets(
    {required Iterable<Txn> transactions,
    required ReportingRange range,
    required int year,
    required int month,
    required ExpenseView view,
    required String meId,
    required DateTime now,
    bool upToToday = false}) {
  final visible = transactions
      .where((t) =>
          t.deletedAt == null &&
          (t.visibility == VisibilityLevel.shared || t.createdBy == meId))
      .toList();
  final today = DateTime(now.year, now.month, now.day);
  final dates = visible.map((t) => t.occurredOn.year).toList()..sort();
  final firstYear = dates.isEmpty ? today.year : dates.first;
  final lastYear = dates.isEmpty ? today.year : dates.last;

  final List<(DateTime, DateTime)> spans;
  switch (range) {
    case ReportingRange.week:
      final startDay = DateTime(today.year, today.month, today.day - 6);
      spans = List.generate(7, (i) {
        final s = DateTime(startDay.year, startDay.month, startDay.day + i);
        return (s, DateTime(s.year, s.month, s.day + 1));
      });
    case ReportingRange.month:
      if (upToToday) {
        final startDay = subtractOneMonth(today);
        final count = today.difference(startDay).inDays + 1;
        spans = List.generate(count, (i) {
          final s = DateTime(startDay.year, startDay.month, startDay.day + i);
          return (s, DateTime(s.year, s.month, s.day + 1));
        });
      } else {
        final count = DateTime(year, month + 1, 0).day;
        spans = List.generate(count, (i) {
          final s = DateTime(year, month, i + 1);
          return (s, DateTime(s.year, s.month, s.day + 1));
        });
      }
    case ReportingRange.year:
      if (upToToday) {
        final firstMonth = DateTime(today.year, today.month - 11, 1);
        spans = List.generate(12, (i) {
          final s = DateTime(firstMonth.year, firstMonth.month + i, 1);
          return (s, DateTime(s.year, s.month + 1, 1));
        });
      } else {
        spans = List.generate(12, (i) {
          final s = DateTime(year, i + 1, 1);
          return (s, DateTime(s.year, s.month + 1, 1));
        });
      }
    case ReportingRange.allTime:
      final count = lastYear - firstYear + 1;
      spans = List.generate(count, (i) {
        final s = DateTime(firstYear + i, 1, 1);
        return (s, DateTime(s.year + 1, 1, 1));
      });
  }

  return [
    for (final (start, end) in spans)
      () {
        var expense = 0, income = 0;
        for (final t in visible) {
          if (!t.occurredOn.isBefore(start) && t.occurredOn.isBefore(end)) {
            expense += amountFor(t, view, meId);
            income += incomeFor(t, view, meId);
          }
        }
        return CashFlowBucket(
            start: start, end: end, expenseMinor: expense, incomeMinor: income);
      }(),
  ];
}
