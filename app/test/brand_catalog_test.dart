import 'dart:io';

import 'package:duo_wallet/core/catalog/brand_catalog.dart';
import 'package:duo_wallet/core/db/app_database.dart';
import 'package:duo_wallet/core/db/tables/tables.dart';
import 'package:duo_wallet/core/l10n/generated/app_localizations.dart';
import 'package:duo_wallet/core/money/currency.dart';
import 'package:duo_wallet/features/accounts/presentation/accounts_screen.dart';
import 'package:duo_wallet/features/transactions/presentation/transactions_screen.dart';
import 'package:duo_wallet/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
      'BrandCatalog matches HU, RO & EU brands and every brand has a bundled logo PNG',
      () {
    // Hungarian & European banks
    expect(BrandCatalog.matchBank('OTP Bank')?.id, 'otp');
    expect(BrandCatalog.matchBank('Revolut EUR')?.id, 'revolut');
    expect(BrandCatalog.matchBank('PMÁP / Savings')?.id, 'mak');
    expect(BrandCatalog.matchBank('Allamkincstar')?.id, 'mak');
    expect(BrandCatalog.matchBank('Sam Cash'), isNull);

    // Romanian banks
    expect(BrandCatalog.matchBank('Banca Transilvania RON')?.id, 'bt');
    expect(BrandCatalog.matchBank('BT Pay')?.id, 'bt');
    expect(BrandCatalog.matchBank('ING HomeBank')?.id, 'ing');
    expect(BrandCatalog.matchBank('BCR George')?.id, 'bcr');
    expect(BrandCatalog.matchBank('BRD')?.id, 'brd');
    expect(BrandCatalog.matchBank('Salt Bank')?.id, 'salt');

    // Hungarian, Romanian & European merchants
    expect(BrandCatalog.matchMerchant('Lidl')?.id, 'lidl');
    expect(BrandCatalog.matchMerchant('Kaufland')?.id, 'kaufland');
    expect(BrandCatalog.matchMerchant('Carrefour Market')?.id, 'carrefour');
    expect(BrandCatalog.matchMerchant('Mega Image')?.id, 'megaimage');
    expect(BrandCatalog.matchMerchant('eMAG')?.id, 'emag');
    expect(BrandCatalog.matchMerchant('Amazon.de')?.id, 'amazon');
    expect(BrandCatalog.matchMerchant('MediaMarkt')?.id, 'mediamarkt');
    expect(BrandCatalog.matchMerchant('Carturesti')?.id, 'carturesti');
    expect(BrandCatalog.matchMerchant('Cărturești')?.id, 'carturesti');
    expect(BrandCatalog.matchMerchant('Dedeman')?.id, 'dedeman');
    expect(BrandCatalog.matchMerchant('Glovo')?.id, 'glovo');
    expect(BrandCatalog.matchMerchant('MVM Next')?.id, 'mvm');
    expect(BrandCatalog.matchMerchant('Netflix Standard')?.id, 'netflix');
    expect(BrandCatalog.matchMerchant('Meki lunch')?.id, 'mcdonalds');
    expect(BrandCatalog.matchMerchant('Money transfer'), isNull);

    // Every single brand entry must have a unique id and bundled real PNG asset
    final all = [...BrandCatalog.banks, ...BrandCatalog.merchants];
    final ids = all.map((b) => b.id).toSet();
    expect(ids.length, all.length, reason: 'Duplicate brand IDs found');
    for (final brand in all) {
      expect(File(brand.logoAsset).existsSync(), isTrue,
          reason: 'Missing bundled logo asset ${brand.logoAsset}');
    }

    expect(CustomPlaceIcons.assetForCategoryKey('groceries'),
        'assets/icons/groceries.png');
    expect(CustomPlaceIcons.assetForAccountType(AccountType.cash),
        'assets/icons/cash.png');
    expect(
        CustomPlaceIcons.assetForAccountType(AccountType.bank, isCommon: true),
        'assets/icons/bank.png');
  });

  testWidgets(
      'QuickAdd merchant picker fills official name and renders brand logo',
      (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('hu')],
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => QuickAddTransactionSheet.show(context),
                child: const Text('Open QuickAdd'),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open QuickAdd'));
    await tester.pumpAndSettle();

    final lidlChip = find.widgetWithText(ChoiceChip, 'Lidl');
    expect(lidlChip, findsOneWidget);
    await tester.tap(lidlChip);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextFormField, 'Lidl'), findsOneWidget);
    expect(find.byType(BrandLogoBadge), findsAtLeastNWidgets(1));
  });

  testWidgets('Add Account bank picker fills Revolut and renders bank logo',
      (tester) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final db = container.read(appDatabaseProvider);
    final me = container.read(currentUserIdProvider);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('en'), Locale('hu')],
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => AccountsScreen.showAccountDialog(
                  context,
                  db,
                  me,
                ),
                child: const Text('Open Account'),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Account'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ChoiceChip, 'Banca Transilvania'), findsOneWidget);
    final revolutChip = find.widgetWithText(ChoiceChip, 'Revolut');
    await tester.scrollUntilVisible(
      revolutChip,
      120,
      scrollable: find
          .descendant(
            of: find.byType(BrandQuickPicker),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(revolutChip, findsOneWidget);
    await tester.tap(revolutChip);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextFormField, 'Revolut'), findsOneWidget);
    expect(find.text(CurrencyCode.eur.code), findsAtLeastNWidgets(1));
    expect(find.byType(BrandLogoBadge), findsAtLeastNWidgets(1));
  });
}
