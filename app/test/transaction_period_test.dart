import 'package:duo_wallet/core/db/app_database.dart';
import 'package:duo_wallet/core/db/tables/tables.dart';
import 'package:duo_wallet/core/domain/cash_flow.dart';
import 'package:duo_wallet/core/money/money.dart';
import 'package:duo_wallet/features/transactions/presentation/transaction_period_picker.dart';
import 'package:duo_wallet/router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'reporting_test.dart' show record, mount, tapVisible;

void main() {
  test('calendar and rolling periods include leap days and cross month/year boundaries', () {
    expect(transactionPeriod(DateTime(2024, 2, 15), TransactionPeriod.month),
        DateTimeRange(start: DateTime(2024, 2), end: DateTime(2024, 2, 29)));
    expect(
        transactionPeriod(DateTime(2025, 1, 1), TransactionPeriod.week),
        DateTimeRange(
            start: DateTime(2024, 12, 30), end: DateTime(2025, 1, 5)));
    expect(transactionPeriod(DateTime(2024, 12, 31), TransactionPeriod.year),
        DateTimeRange(start: DateTime(2024), end: DateTime(2024, 12, 31)));

    // Rolling periods end on the anchor date and always cover a full week/month/year
    expect(
        rollingTransactionPeriod(DateTime(2026, 12, 6), TransactionPeriod.week),
        DateTimeRange(
            start: DateTime(2026, 11, 30), end: DateTime(2026, 12, 6)));
    expect(
        rollingTransactionPeriod(
            DateTime(2026, 12, 6), TransactionPeriod.month),
        DateTimeRange(
            start: DateTime(2026, 11, 6), end: DateTime(2026, 12, 6)));
    expect(
        rollingTransactionPeriod(
            DateTime(2024, 3, 31), TransactionPeriod.month),
        DateTimeRange(
            start: DateTime(2024, 2, 29), end: DateTime(2024, 3, 31)));
    expect(
        rollingTransactionPeriod(
            DateTime(2024, 2, 29), TransactionPeriod.year),
        DateTimeRange(
            start: DateTime(2023, 2, 28), end: DateTime(2024, 2, 29)));
  });

  testWidgets(
      'transactions default and clear filters to the rolling month up to today',
      (tester) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final rollingStart = subtractOneMonth(today);
    final beforeRolling = rollingStart.subtract(const Duration(days: 1));
    final db = AppDatabase(seedDemo: false);
    for (final item in [
      record('current', today, TxnKind.expense, 1000),
      record('recent', rollingStart, TxnKind.expense, 2000),
      record('old', beforeRolling, TxnKind.expense, 9000),
    ]) {
      db.saveTransaction(item, fromSync: true);
    }
    final container = await mount(tester, db);
    container.read(appRouterProvider).go('/transactions');
    await tester.pumpAndSettle();
    String? total() => tester
        .widget<Text>(find.byKey(const ValueKey('transaction-spending-total')))
        .data;
    expect(total(), const Money(3000).format(locale: 'en'));
    container.read(appRouterProvider).go(
        '/transactions?from=${beforeRolling.toIso8601String()}&to=${beforeRolling.toIso8601String()}');
    await tester.pumpAndSettle();
    expect(total(), const Money(9000).format(locale: 'en'));
    await tapVisible(
        tester, find.widgetWithText(TextButton, 'Clear filters').first);
    expect(total(), const Money(3000).format(locale: 'en'));
  });

  testWidgets(
      'picker applies whole rolling periods and retains custom range selection',
      (tester) async {
    DateTimeRange? selected;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
      return Scaffold(
          body: TextButton(
              onPressed: () async {
                selected = await showTransactionPeriodPicker(
                    context: context,
                    initialRange: DateTimeRange(
                        start: DateTime(2024, 2), end: DateTime(2024, 2, 29)));
              },
              child: const Text('Open')));
    })));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Year'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(selected,
        DateTimeRange(start: DateTime(2023, 2, 28), end: DateTime(2024, 2, 29)));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Date range'));
    await tester.pumpAndSettle();
    expect(find.byType(DateRangePickerDialog), findsOneWidget);
  });
}
