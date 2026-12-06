import 'package:flutter/material.dart';

import '../db/tables/tables.dart';
import '../l10n/generated/app_localizations.dart';
import '../money/currency.dart';

enum BrandKind { bank, merchant }

/// Official bank or merchant catalog entry backed by its real logo asset in `assets/brands/`.
class BrandEntry {
  const BrandEntry({
    required this.id,
    required this.name,
    required this.kind,
    required this.aliases,
    required this.bgColor,
    required this.fgColor,
    required this.monogram,
    this.defaultCategoryKey,
    this.defaultAccountType = AccountType.bank,
    this.defaultCurrency,
    this.featured = false,
  });

  final String id;
  final String name;
  final BrandKind kind;
  final List<String> aliases;
  final Color bgColor;
  final Color fgColor;
  final String monogram;
  final String? defaultCategoryKey;
  final AccountType defaultAccountType;
  final CurrencyCode? defaultCurrency;
  final bool featured;

  String get logoAsset => 'assets/brands/$id.png';
}

/// Maps category/account keys to custom generated 3D icon assets in `assets/icons/`.
class CustomPlaceIcons {
  static const String _dir = 'assets/icons';

  static const List<String> allAssets = [
    '$_dir/groceries.png',
    '$_dir/housing.png',
    '$_dir/dining.png',
    '$_dir/transport.png',
    '$_dir/health.png',
    '$_dir/entertainment.png',
    '$_dir/salary.png',
    '$_dir/savings.png',
    '$_dir/bank.png',
    '$_dir/card.png',
    '$_dir/cash.png',
    '$_dir/travel.png',
    '$_dir/investment.png',
    '$_dir/shopping.png',
    '$_dir/utilities.png',
    '$_dir/subscriptions.png',
  ];

  static String? assetForCategoryKey(String? key, {TxnKind? fallbackKind}) {
    final k = key?.toLowerCase().trim();
    return switch (k) {
      'groceries' || 'shopping_cart' || 'market' => '$_dir/groceries.png',
      'housing' || 'home' || 'rent' => '$_dir/housing.png',
      'utilities' || 'bolt' || 'bills' => '$_dir/utilities.png',
      'dining' || 'restaurant' || 'food' || 'coffee' => '$_dir/dining.png',
      'transport' || 'directions_car' || 'car' || 'fuel' =>
        '$_dir/transport.png',
      'health' || 'favorite' || 'medical' || 'local_hospital' =>
        '$_dir/health.png',
      'entertainment' ||
      'celebration' ||
      'movie' ||
      'fun' ||
      'gift' ||
      'card_giftcard' =>
        '$_dir/entertainment.png',
      'salary' || 'work' || 'payments' || 'income' => '$_dir/salary.png',
      'savings' || 'piggy' || 'deposit' => '$_dir/savings.png',
      'investment' || 'trending_up' || 'stocks' => '$_dir/investment.png',
      'shopping' || 'shopping_bag' => '$_dir/shopping.png',
      'subscriptions' || 'autorenew' || 'streaming' =>
        '$_dir/subscriptions.png',
      'travel' || 'flight' || 'vacation' => '$_dir/travel.png',
      'bank' || 'account_balance' => '$_dir/bank.png',
      'card' || 'credit_card' => '$_dir/card.png',
      'cash' || 'wallet' => '$_dir/cash.png',
      _ => switch (fallbackKind) {
          TxnKind.income => '$_dir/salary.png',
          TxnKind.transfer => '$_dir/bank.png',
          TxnKind.expense => '$_dir/shopping.png',
          null => null,
        },
    };
  }

  static String assetForAccount(Account account) => switch (account.type) {
        AccountType.savings || AccountType.deposit => '$_dir/savings.png',
        AccountType.investment => '$_dir/investment.png',
        AccountType.cash => '$_dir/cash.png',
        AccountType.bank =>
          account.isCommon ? '$_dir/bank.png' : '$_dir/card.png',
      };

  static String assetForAccountType(AccountType type, {bool isCommon = false}) =>
      switch (type) {
        AccountType.savings || AccountType.deposit => '$_dir/savings.png',
        AccountType.investment => '$_dir/investment.png',
        AccountType.cash => '$_dir/cash.png',
        AccountType.bank => isCommon ? '$_dir/bank.png' : '$_dir/card.png',
      };
}

/// Comprehensive offline catalog of Hungarian, Romanian, and major European
/// banks, fintechs, supermarkets, online stores, fuel, telecom & subscriptions.
class BrandCatalog {
  BrandCatalog._();

  static const List<BrandEntry> banks = [
    // --- Hungarian Banks & Treasury ---
    BrandEntry(
      id: 'otp',
      name: 'OTP Bank',
      kind: BrandKind.bank,
      aliases: ['otp', 'otp bank', 'otpbank', 'simple'],
      bgColor: Color(0xFF52AE30),
      fgColor: Colors.white,
      monogram: 'OTP',
      defaultCurrency: CurrencyCode.huf,
      featured: true,
    ),
    BrandEntry(
      id: 'bt',
      name: 'Banca Transilvania',
      kind: BrandKind.bank,
      aliases: ['bt', 'banca transilvania', 'bt pay', 'btpay'],
      bgColor: Color(0xFFF59E0B),
      fgColor: Color(0xFF111827),
      monogram: 'BT',
      featured: true,
    ),
    BrandEntry(
      id: 'revolut',
      name: 'Revolut',
      kind: BrandKind.bank,
      aliases: ['revolut', 'rev'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      monogram: 'R',
      defaultCurrency: CurrencyCode.eur,
      featured: true,
    ),
    BrandEntry(
      id: 'wise',
      name: 'Wise',
      kind: BrandKind.bank,
      aliases: ['wise', 'transferwise'],
      bgColor: Color(0xFF9FE870),
      fgColor: Color(0xFF163300),
      monogram: 'W',
      defaultCurrency: CurrencyCode.eur,
      featured: true,
    ),
    BrandEntry(
      id: 'ing',
      name: 'ING Bank',
      kind: BrandKind.bank,
      aliases: ['ing', 'ing bank', 'ing romania', 'homebank'],
      bgColor: Color(0xFFFF6200),
      fgColor: Colors.white,
      monogram: 'ING',
      featured: true,
    ),
    BrandEntry(
      id: 'bcr',
      name: 'BCR (George)',
      kind: BrandKind.bank,
      aliases: ['bcr', 'george', 'banca comerciala romana'],
      bgColor: Color(0xFF005AA9),
      fgColor: Colors.white,
      monogram: 'BCR',
      featured: true,
    ),
    BrandEntry(
      id: 'brd',
      name: 'BRD – Groupe Société Générale',
      kind: BrandKind.bank,
      aliases: ['brd', 'you brd', 'societe generale'],
      bgColor: Color(0xFFE60028),
      fgColor: Colors.white,
      monogram: 'BRD',
      featured: true,
    ),
    BrandEntry(
      id: 'kh',
      name: 'K&H Bank',
      kind: BrandKind.bank,
      aliases: ['k&h', 'kh', 'kh bank', 'k&h bank', 'kbc'],
      bgColor: Color(0xFF003B7E),
      fgColor: Colors.white,
      monogram: 'K&H',
      defaultCurrency: CurrencyCode.huf,
      featured: true,
    ),
    BrandEntry(
      id: 'erste',
      name: 'Erste Bank',
      kind: BrandKind.bank,
      aliases: ['erste', 'erste bank'],
      bgColor: Color(0xFF005AA9),
      fgColor: Colors.white,
      monogram: 'EB',
      defaultCurrency: CurrencyCode.huf,
      featured: true,
    ),
    BrandEntry(
      id: 'mbh',
      name: 'MBH Bank',
      kind: BrandKind.bank,
      aliases: ['mbh', 'mbh bank', 'mkb', 'takarek', 'budapest bank'],
      bgColor: Color(0xFF0033A0),
      fgColor: Colors.white,
      monogram: 'MBH',
      defaultCurrency: CurrencyCode.huf,
      featured: true,
    ),
    BrandEntry(
      id: 'raiffeisen',
      name: 'Raiffeisen Bank',
      kind: BrandKind.bank,
      aliases: ['raiffeisen', 'raiffeisen bank', 'rafi', 'smart mobile'],
      bgColor: Color(0xFFFFE600),
      fgColor: Color(0xFF111827),
      monogram: 'RB',
      featured: true,
    ),
    BrandEntry(
      id: 'mak',
      name: 'Magyar Államkincstár',
      kind: BrandKind.bank,
      aliases: [
        'mak',
        'allamkincstar',
        'webkincstar',
        'pmap',
        'dkj',
        'fixmap',
        'bmap',
        'allampapir',
      ],
      bgColor: Color(0xFF14532D),
      fgColor: Colors.white,
      monogram: 'MÁK',
      defaultAccountType: AccountType.savings,
      defaultCurrency: CurrencyCode.huf,
      featured: true,
    ),
    BrandEntry(
      id: 'unicredit',
      name: 'UniCredit Bank',
      kind: BrandKind.bank,
      aliases: ['unicredit', 'unicredit bank'],
      bgColor: Color(0xFFE2001A),
      fgColor: Colors.white,
      monogram: 'UC',
    ),
    BrandEntry(
      id: 'cib',
      name: 'CIB Bank',
      kind: BrandKind.bank,
      aliases: ['cib', 'cib bank'],
      bgColor: Color(0xFFD92B2B),
      fgColor: Colors.white,
      monogram: 'CIB',
      defaultCurrency: CurrencyCode.huf,
    ),
    BrandEntry(
      id: 'granit',
      name: 'Gránit Bank',
      kind: BrandKind.bank,
      aliases: ['granit', 'granit bank'],
      bgColor: Color(0xFF1E293B),
      fgColor: Color(0xFFFBBF24),
      monogram: 'GB',
      defaultCurrency: CurrencyCode.huf,
    ),
    BrandEntry(
      id: 'magnet',
      name: 'MagNet Bank',
      kind: BrandKind.bank,
      aliases: ['magnet', 'magnet bank'],
      bgColor: Color(0xFF9333EA),
      fgColor: Colors.white,
      monogram: 'MN',
      defaultCurrency: CurrencyCode.huf,
    ),
    BrandEntry(
      id: 'szep',
      name: 'SZÉP Kártya',
      kind: BrandKind.bank,
      aliases: ['szep', 'szep kartya', 'otp szep'],
      bgColor: Color(0xFF52AE30),
      fgColor: Colors.white,
      monogram: 'SZÉP',
      defaultCurrency: CurrencyCode.huf,
    ),
    BrandEntry(
      id: 'binx',
      name: 'BinX',
      kind: BrandKind.bank,
      aliases: ['binx'],
      bgColor: Color(0xFF0F172A),
      fgColor: Color(0xFF38BDF8),
      monogram: 'BX',
      defaultCurrency: CurrencyCode.huf,
    ),
    BrandEntry(
      id: 'erstebroker',
      name: 'Erste Broker',
      kind: BrandKind.bank,
      aliases: ['erste broker', 'erstebroker', 'netbroker'],
      bgColor: Color(0xFF1E3A8A),
      fgColor: Colors.white,
      monogram: 'EB',
      defaultAccountType: AccountType.investment,
      defaultCurrency: CurrencyCode.huf,
    ),

    // --- More Romanian Banks & Meal/Broker Cards ---
    BrandEntry(
      id: 'cec',
      name: 'CEC Bank',
      kind: BrandKind.bank,
      aliases: ['cec', 'cec bank'],
      bgColor: Color(0xFF166534),
      fgColor: Color(0xFFFACC15),
      monogram: 'CEC',
    ),
    BrandEntry(
      id: 'salt',
      name: 'Salt Bank',
      kind: BrandKind.bank,
      aliases: ['salt', 'salt bank'],
      bgColor: Color(0xFF111827),
      fgColor: Color(0xFF2DD4BF),
      monogram: 'SALT',
    ),
    BrandEntry(
      id: 'garanti',
      name: 'Garanti BBVA',
      kind: BrandKind.bank,
      aliases: ['garanti', 'garanti bbva', 'bbva'],
      bgColor: Color(0xFF15803D),
      fgColor: Colors.white,
      monogram: 'GB',
    ),
    BrandEntry(
      id: 'alphabank',
      name: 'Alpha Bank',
      kind: BrandKind.bank,
      aliases: ['alpha', 'alpha bank', 'alphabank'],
      bgColor: Color(0xFF003B7E),
      fgColor: Colors.white,
      monogram: 'AB',
    ),
    BrandEntry(
      id: 'libra',
      name: 'Libra Internet Bank',
      kind: BrandKind.bank,
      aliases: ['libra', 'libra bank', 'libra internet bank'],
      bgColor: Color(0xFF1E293B),
      fgColor: Colors.white,
      monogram: 'LB',
    ),
    BrandEntry(
      id: 'exim',
      name: 'Exim Banca Românească',
      kind: BrandKind.bank,
      aliases: ['exim', 'eximbank', 'banca romaneasca'],
      bgColor: Color(0xFF005AA9),
      fgColor: Colors.white,
      monogram: 'EXIM',
    ),
    BrandEntry(
      id: 'vista',
      name: 'Vista Bank',
      kind: BrandKind.bank,
      aliases: ['vista', 'vista bank'],
      bgColor: Color(0xFFDB2777),
      fgColor: Colors.white,
      monogram: 'VB',
    ),
    BrandEntry(
      id: 'firstbank',
      name: 'Intesa Sanpaolo / First Bank',
      kind: BrandKind.bank,
      aliases: ['first bank', 'firstbank', 'intesa', 'intesa sanpaolo'],
      bgColor: Color(0xFF15803D),
      fgColor: Colors.white,
      monogram: 'IS',
    ),
    BrandEntry(
      id: 'edenred',
      name: 'Edenred',
      kind: BrandKind.bank,
      aliases: ['edenred', 'ticket restaurant'],
      bgColor: Color(0xFFE30613),
      fgColor: Colors.white,
      monogram: 'ED',
    ),
    BrandEntry(
      id: 'pluxee',
      name: 'Pluxee (Sodexo)',
      kind: BrandKind.bank,
      aliases: ['pluxee', 'sodexo', 'gusto pass'],
      bgColor: Color(0xFF10B981),
      fgColor: Color(0xFF111827),
      monogram: 'PX',
    ),
    BrandEntry(
      id: 'tradeville',
      name: 'TradeVille',
      kind: BrandKind.bank,
      aliases: ['tradeville', 'bvb'],
      bgColor: Color(0xFF0F766E),
      fgColor: Colors.white,
      monogram: 'TV',
      defaultAccountType: AccountType.investment,
    ),

    // --- European / Global Fintechs & Brokers ---
    BrandEntry(
      id: 'n26',
      name: 'N26',
      kind: BrandKind.bank,
      aliases: ['n26'],
      bgColor: Color(0xFF36A18B),
      fgColor: Colors.white,
      monogram: 'N26',
      defaultCurrency: CurrencyCode.eur,
    ),
    BrandEntry(
      id: 'paypal',
      name: 'PayPal',
      kind: BrandKind.bank,
      aliases: ['paypal'],
      bgColor: Color(0xFF003087),
      fgColor: Colors.white,
      monogram: 'PP',
      defaultCurrency: CurrencyCode.eur,
    ),
    BrandEntry(
      id: 'curve',
      name: 'Curve',
      kind: BrandKind.bank,
      aliases: ['curve'],
      bgColor: Color(0xFF1D4ED8),
      fgColor: Colors.white,
      monogram: 'C',
      defaultCurrency: CurrencyCode.eur,
    ),
    BrandEntry(
      id: 'bunq',
      name: 'bunq',
      kind: BrandKind.bank,
      aliases: ['bunq'],
      bgColor: Color(0xFF10B981),
      fgColor: Colors.white,
      monogram: 'bq',
      defaultCurrency: CurrencyCode.eur,
    ),
    BrandEntry(
      id: 'vivid',
      name: 'Vivid Money',
      kind: BrandKind.bank,
      aliases: ['vivid', 'vivid money'],
      bgColor: Color(0xFF7C3AED),
      fgColor: Colors.white,
      monogram: 'V',
      defaultCurrency: CurrencyCode.eur,
    ),
    BrandEntry(
      id: 'lightyear',
      name: 'Lightyear',
      kind: BrandKind.bank,
      aliases: ['lightyear'],
      bgColor: Color(0xFF4F46E5),
      fgColor: Colors.white,
      monogram: 'LY',
      defaultAccountType: AccountType.investment,
      defaultCurrency: CurrencyCode.eur,
    ),
    BrandEntry(
      id: 'ibkr',
      name: 'Interactive Brokers',
      kind: BrandKind.bank,
      aliases: ['interactive brokers', 'ibkr'],
      bgColor: Color(0xFFB91C1C),
      fgColor: Colors.white,
      monogram: 'IB',
      defaultAccountType: AccountType.investment,
      defaultCurrency: CurrencyCode.eur,
    ),
    BrandEntry(
      id: 'trading212',
      name: 'Trading 212',
      kind: BrandKind.bank,
      aliases: ['trading 212', 'trading212', 't212'],
      bgColor: Color(0xFF0284C7),
      fgColor: Colors.white,
      monogram: '212',
      defaultAccountType: AccountType.investment,
      defaultCurrency: CurrencyCode.eur,
    ),
    BrandEntry(
      id: 'xtb',
      name: 'XTB',
      kind: BrandKind.bank,
      aliases: ['xtb'],
      bgColor: Color(0xFFDC2626),
      fgColor: Colors.white,
      monogram: 'XTB',
      defaultAccountType: AccountType.investment,
      defaultCurrency: CurrencyCode.eur,
    ),
    BrandEntry(
      id: 'etoro',
      name: 'eToro',
      kind: BrandKind.bank,
      aliases: ['etoro'],
      bgColor: Color(0xFF16A34A),
      fgColor: Colors.white,
      monogram: 'eT',
      defaultAccountType: AccountType.investment,
      defaultCurrency: CurrencyCode.eur,
    ),
    BrandEntry(
      id: 'binance',
      name: 'Binance',
      kind: BrandKind.bank,
      aliases: ['binance'],
      bgColor: Color(0xFFF3BA2F),
      fgColor: Color(0xFF111827),
      monogram: 'BNB',
      defaultAccountType: AccountType.investment,
      defaultCurrency: CurrencyCode.eur,
    ),
  ];

  static const List<BrandEntry> merchants = [
    // --- Supermarkets & Groceries (HU + RO + Major Europe) ---
    BrandEntry(
      id: 'lidl',
      name: 'Lidl',
      kind: BrandKind.merchant,
      aliases: ['lidl', 'lidl plus'],
      bgColor: Color(0xFF0050AA),
      fgColor: Color(0xFFFFF000),
      monogram: 'LIDL',
      defaultCategoryKey: 'groceries',
      featured: true,
    ),
    BrandEntry(
      id: 'kaufland',
      name: 'Kaufland',
      kind: BrandKind.merchant,
      aliases: ['kaufland'],
      bgColor: Color(0xFFE10915),
      fgColor: Colors.white,
      monogram: 'K',
      defaultCategoryKey: 'groceries',
      featured: true,
    ),
    BrandEntry(
      id: 'carrefour',
      name: 'Carrefour',
      kind: BrandKind.merchant,
      aliases: ['carrefour', 'carrefour market', 'carrefour express'],
      bgColor: Color(0xFF004E9E),
      fgColor: Colors.white,
      monogram: 'CF',
      defaultCategoryKey: 'groceries',
      featured: true,
    ),
    BrandEntry(
      id: 'megaimage',
      name: 'Mega Image',
      kind: BrandKind.merchant,
      aliases: ['mega image', 'megaimage', 'shop&go', 'shop and go'],
      bgColor: Color(0xFFD92B2B),
      fgColor: Colors.white,
      monogram: 'MI',
      defaultCategoryKey: 'groceries',
      featured: true,
    ),
    BrandEntry(
      id: 'aldi',
      name: 'Aldi',
      kind: BrandKind.merchant,
      aliases: ['aldi', 'aldi sud', 'aldi nord'],
      bgColor: Color(0xFF00205B),
      fgColor: Colors.white,
      monogram: 'ALDI',
      defaultCategoryKey: 'groceries',
      featured: true,
    ),
    BrandEntry(
      id: 'spar',
      name: 'Spar',
      kind: BrandKind.merchant,
      aliases: ['spar', 'interspar', 'despar'],
      bgColor: Color(0xFF007A33),
      fgColor: Colors.white,
      monogram: 'SPAR',
      defaultCategoryKey: 'groceries',
      featured: true,
    ),
    BrandEntry(
      id: 'profi',
      name: 'Profi',
      kind: BrandKind.merchant,
      aliases: ['profi', 'profi go', 'profi city'],
      bgColor: Color(0xFFE11D48),
      fgColor: Colors.white,
      monogram: 'PROFI',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'penny',
      name: 'Penny',
      kind: BrandKind.merchant,
      aliases: ['penny', 'penny market'],
      bgColor: Color(0xFFCD1719),
      fgColor: Color(0xFFFFE500),
      monogram: 'PENNY',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'auchan',
      name: 'Auchan',
      kind: BrandKind.merchant,
      aliases: ['auchan', 'myauchan'],
      bgColor: Color(0xFFE0001A),
      fgColor: Colors.white,
      monogram: 'AU',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'tesco',
      name: 'Tesco',
      kind: BrandKind.merchant,
      aliases: ['tesco', 'tesco express'],
      bgColor: Color(0xFF00539F),
      fgColor: Colors.white,
      monogram: 'TESCO',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'selgros',
      name: 'Selgros',
      kind: BrandKind.merchant,
      aliases: ['selgros'],
      bgColor: Color(0xFFD92B2B),
      fgColor: Colors.white,
      monogram: 'SEL',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'metro',
      name: 'Metro',
      kind: BrandKind.merchant,
      aliases: ['metro', 'metro cash'],
      bgColor: Color(0xFF002D72),
      fgColor: Color(0xFFFFE500),
      monogram: 'M',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'prima',
      name: 'Príma / CBA',
      kind: BrandKind.merchant,
      aliases: ['prima', 'cba'],
      bgColor: Color(0xFFB91C1C),
      fgColor: Colors.white,
      monogram: 'CBA',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'kifli',
      name: 'Kifli.hu',
      kind: BrandKind.merchant,
      aliases: ['kifli', 'kifli.hu'],
      bgColor: Color(0xFF65A30D),
      fgColor: Colors.white,
      monogram: 'KIFLI',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'freshful',
      name: 'Freshful',
      kind: BrandKind.merchant,
      aliases: ['freshful', 'freshful by emag'],
      bgColor: Color(0xFFEF4444),
      fgColor: Colors.white,
      monogram: 'FF',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'sezamo',
      name: 'Sezamo',
      kind: BrandKind.merchant,
      aliases: ['sezamo'],
      bgColor: Color(0xFFF97316),
      fgColor: Colors.white,
      monogram: 'SZ',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'billa',
      name: 'Billa',
      kind: BrandKind.merchant,
      aliases: ['billa', 'billa plus'],
      bgColor: Color(0xFFFFD500),
      fgColor: Color(0xFFE30613),
      monogram: 'BILLA',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'rewe',
      name: 'REWE',
      kind: BrandKind.merchant,
      aliases: ['rewe'],
      bgColor: Color(0xFFCC071E),
      fgColor: Colors.white,
      monogram: 'REWE',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'edeka',
      name: 'EDEKA',
      kind: BrandKind.merchant,
      aliases: ['edeka'],
      bgColor: Color(0xFF005AA9),
      fgColor: Color(0xFFFFED00),
      monogram: 'E',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'mercadona',
      name: 'Mercadona',
      kind: BrandKind.merchant,
      aliases: ['mercadona'],
      bgColor: Color(0xFF00843D),
      fgColor: Colors.white,
      monogram: 'MC',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'albertheijn',
      name: 'Albert Heijn',
      kind: BrandKind.merchant,
      aliases: ['albert heijn', 'ah'],
      bgColor: Color(0xFF00A0E2),
      fgColor: Colors.white,
      monogram: 'ah',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'biedronka',
      name: 'Biedronka',
      kind: BrandKind.merchant,
      aliases: ['biedronka'],
      bgColor: Color(0xFFFFE600),
      fgColor: Color(0xFFE30613),
      monogram: 'BD',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'rossmann',
      name: 'Rossmann',
      kind: BrandKind.merchant,
      aliases: ['rossmann'],
      bgColor: Color(0xFFC8102E),
      fgColor: Colors.white,
      monogram: 'R',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'dm',
      name: 'dm',
      kind: BrandKind.merchant,
      aliases: ['dm', 'dm drogerie'],
      bgColor: Color(0xFF1D2475),
      fgColor: Colors.white,
      monogram: 'dm',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'muller',
      name: 'Müller',
      kind: BrandKind.merchant,
      aliases: ['muller', 'mueller'],
      bgColor: Color(0xFFF97316),
      fgColor: Colors.white,
      monogram: 'M',
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'ecofamily',
      name: 'EcoFamily',
      kind: BrandKind.merchant,
      aliases: ['ecofamily', 'eco family'],
      bgColor: Color(0xFF15803D),
      fgColor: Colors.white,
      monogram: 'ECO',
      defaultCategoryKey: 'groceries',
    ),

    // --- Online Stores, Electronics, Home & Fashion (HU + RO + EU) ---
    BrandEntry(
      id: 'emag',
      name: 'eMAG',
      kind: BrandKind.merchant,
      aliases: ['emag', 'emag.ro', 'emag.hu', 'emag genius'],
      bgColor: Color(0xFFEF2809),
      fgColor: Colors.white,
      monogram: 'eMAG',
      defaultCategoryKey: 'entertainment',
      featured: true,
    ),
    BrandEntry(
      id: 'amazon',
      name: 'Amazon',
      kind: BrandKind.merchant,
      aliases: ['amazon', 'amazon.de', 'amazon.com', 'amazon prime'],
      bgColor: Color(0xFF232F3E),
      fgColor: Colors.white,
      monogram: 'a',
      defaultCategoryKey: 'entertainment',
      featured: true,
    ),
    BrandEntry(
      id: 'mediamarkt',
      name: 'MediaMarkt',
      kind: BrandKind.merchant,
      aliases: ['mediamarkt', 'media markt'],
      bgColor: Color(0xFFDF0000),
      fgColor: Colors.white,
      monogram: 'MM',
      defaultCategoryKey: 'entertainment',
      featured: true,
    ),
    BrandEntry(
      id: 'ikea',
      name: 'IKEA',
      kind: BrandKind.merchant,
      aliases: ['ikea'],
      bgColor: Color(0xFF0051BA),
      fgColor: Color(0xFFFFDA1A),
      monogram: 'IKEA',
      defaultCategoryKey: 'housing',
      featured: true,
    ),
    BrandEntry(
      id: 'alza',
      name: 'Alza',
      kind: BrandKind.merchant,
      aliases: ['alza', 'alza.hu'],
      bgColor: Color(0xFF00275B),
      fgColor: Color(0xFF84CC16),
      monogram: 'ALZA',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'altex',
      name: 'Altex',
      kind: BrandKind.merchant,
      aliases: ['altex', 'mediagalaxy', 'media galaxy'],
      bgColor: Color(0xFFB91C1C),
      fgColor: Colors.white,
      monogram: 'ATX',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'flanco',
      name: 'Flanco',
      kind: BrandKind.merchant,
      aliases: ['flanco'],
      bgColor: Color(0xFF0055A5),
      fgColor: Color(0xFFFFE500),
      monogram: 'FL',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'pcgarage',
      name: 'PC Garage',
      kind: BrandKind.merchant,
      aliases: ['pc garage', 'pcgarage'],
      bgColor: Color(0xFFDC2626),
      fgColor: Colors.white,
      monogram: 'PCG',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'dedeman',
      name: 'Dedeman',
      kind: BrandKind.merchant,
      aliases: ['dedeman'],
      bgColor: Color(0xFF004B87),
      fgColor: Color(0xFFF97316),
      monogram: 'DD',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'leroymerlin',
      name: 'Leroy Merlin',
      kind: BrandKind.merchant,
      aliases: ['leroy merlin', 'leroymerlin'],
      bgColor: Color(0xFF78BE20),
      fgColor: Colors.white,
      monogram: 'LM',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'hornbach',
      name: 'Hornbach',
      kind: BrandKind.merchant,
      aliases: ['hornbach'],
      bgColor: Color(0xFFFF6600),
      fgColor: Color(0xFF111827),
      monogram: 'HB',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'bricodepot',
      name: 'Brico Dépôt',
      kind: BrandKind.merchant,
      aliases: ['brico depot', 'bricodepot'],
      bgColor: Color(0xFFB91C1C),
      fgColor: Colors.white,
      monogram: 'BD',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'jysk',
      name: 'JYSK',
      kind: BrandKind.merchant,
      aliases: ['jysk'],
      bgColor: Color(0xFF143C8C),
      fgColor: Colors.white,
      monogram: 'JYSK',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'obi',
      name: 'OBI',
      kind: BrandKind.merchant,
      aliases: ['obi'],
      bgColor: Color(0xFFFF6600),
      fgColor: Colors.white,
      monogram: 'OBI',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'praktiker',
      name: 'Praktiker',
      kind: BrandKind.merchant,
      aliases: ['praktiker'],
      bgColor: Color(0xFF0055A5),
      fgColor: Color(0xFFFFE500),
      monogram: 'PK',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'pepco',
      name: 'Pepco',
      kind: BrandKind.merchant,
      aliases: ['pepco'],
      bgColor: Color(0xFF0055A5),
      fgColor: Colors.white,
      monogram: 'PEP',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'sinsay',
      name: 'Sinsay',
      kind: BrandKind.merchant,
      aliases: ['sinsay'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      monogram: 'SI',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'zalando',
      name: 'Zalando',
      kind: BrandKind.merchant,
      aliases: ['zalando', 'zalando lounge'],
      bgColor: Color(0xFFFF6900),
      fgColor: Colors.white,
      monogram: 'Z',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'aboutyou',
      name: 'About You',
      kind: BrandKind.merchant,
      aliases: ['about you', 'aboutyou'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      monogram: 'AY',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'fashiondays',
      name: 'Fashion Days',
      kind: BrandKind.merchant,
      aliases: ['fashion days', 'fashiondays'],
      bgColor: Color(0xFFF43F5E),
      fgColor: Colors.white,
      monogram: 'FD',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'answear',
      name: 'Answear',
      kind: BrandKind.merchant,
      aliases: ['answear'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      monogram: 'A',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'decathlon',
      name: 'Decathlon',
      kind: BrandKind.merchant,
      aliases: ['decathlon'],
      bgColor: Color(0xFF0082C3),
      fgColor: Colors.white,
      monogram: 'DEC',
      defaultCategoryKey: 'health',
    ),
    BrandEntry(
      id: 'intersport',
      name: 'Intersport',
      kind: BrandKind.merchant,
      aliases: ['intersport'],
      bgColor: Color(0xFF1E3A8A),
      fgColor: Colors.white,
      monogram: 'IS',
      defaultCategoryKey: 'health',
    ),
    BrandEntry(
      id: 'zara',
      name: 'Zara',
      kind: BrandKind.merchant,
      aliases: ['zara', 'zara home'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      monogram: 'ZARA',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'hm',
      name: 'H&M',
      kind: BrandKind.merchant,
      aliases: ['h&m', 'hm'],
      bgColor: Color(0xFFE50010),
      fgColor: Colors.white,
      monogram: 'H&M',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'pullandbear',
      name: 'Pull&Bear',
      kind: BrandKind.merchant,
      aliases: ['pull&bear', 'pull and bear', 'pullandbear'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      monogram: 'P&B',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'bershka',
      name: 'Bershka',
      kind: BrandKind.merchant,
      aliases: ['bershka'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      monogram: 'B',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'reserved',
      name: 'Reserved',
      kind: BrandKind.merchant,
      aliases: ['reserved'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      monogram: 'R',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'nike',
      name: 'Nike',
      kind: BrandKind.merchant,
      aliases: ['nike'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      monogram: 'NIKE',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'adidas',
      name: 'Adidas',
      kind: BrandKind.merchant,
      aliases: ['adidas'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      monogram: 'AD',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'sephora',
      name: 'Sephora',
      kind: BrandKind.merchant,
      aliases: ['sephora'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      monogram: 'SEP',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'notino',
      name: 'Notino',
      kind: BrandKind.merchant,
      aliases: ['notino'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      monogram: 'N',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'douglas',
      name: 'Douglas',
      kind: BrandKind.merchant,
      aliases: ['douglas'],
      bgColor: Color(0xFF0F766E),
      fgColor: Colors.white,
      monogram: 'DO',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'temu',
      name: 'Temu',
      kind: BrandKind.merchant,
      aliases: ['temu'],
      bgColor: Color(0xFFFB7701),
      fgColor: Colors.white,
      monogram: 'TEMU',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'aliexpress',
      name: 'AliExpress',
      kind: BrandKind.merchant,
      aliases: ['aliexpress', 'ali express'],
      bgColor: Color(0xFFFF4747),
      fgColor: Colors.white,
      monogram: 'AE',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'shein',
      name: 'SHEIN',
      kind: BrandKind.merchant,
      aliases: ['shein'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      monogram: 'S',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'ebay',
      name: 'eBay',
      kind: BrandKind.merchant,
      aliases: ['ebay'],
      bgColor: Color(0xFFE53238),
      fgColor: Colors.white,
      monogram: 'eBay',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'vinted',
      name: 'Vinted',
      kind: BrandKind.merchant,
      aliases: ['vinted'],
      bgColor: Color(0xFF007782),
      fgColor: Colors.white,
      monogram: 'V',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'olx',
      name: 'OLX',
      kind: BrandKind.merchant,
      aliases: ['olx'],
      bgColor: Color(0xFF002F34),
      fgColor: Color(0xFF23E5DB),
      monogram: 'OLX',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'carturesti',
      name: 'Cărturești',
      kind: BrandKind.merchant,
      aliases: ['carturesti'],
      bgColor: Color(0xFF65A30D),
      fgColor: Colors.white,
      monogram: 'C',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'libri',
      name: 'Libri',
      kind: BrandKind.merchant,
      aliases: ['libri', 'bookline'],
      bgColor: Color(0xFF1E293B),
      fgColor: Color(0xFFFBBF24),
      monogram: 'L',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'elefant',
      name: 'elefant.ro',
      kind: BrandKind.merchant,
      aliases: ['elefant', 'elefant.ro'],
      bgColor: Color(0xFF84CC16),
      fgColor: Colors.white,
      monogram: 'e',
      defaultCategoryKey: 'entertainment',
    ),

    // --- Food Delivery, Fast Food & Coffee ---
    BrandEntry(
      id: 'wolt',
      name: 'Wolt',
      kind: BrandKind.merchant,
      aliases: ['wolt', 'wolt market', 'tazz'],
      bgColor: Color(0xFF009DE0),
      fgColor: Colors.white,
      monogram: 'Wolt',
      defaultCategoryKey: 'dining',
      featured: true,
    ),
    BrandEntry(
      id: 'glovo',
      name: 'Glovo',
      kind: BrandKind.merchant,
      aliases: ['glovo'],
      bgColor: Color(0xFFFFC244),
      fgColor: Color(0xFF00A082),
      monogram: 'G',
      defaultCategoryKey: 'dining',
      featured: true,
    ),
    BrandEntry(
      id: 'foodora',
      name: 'Foodora',
      kind: BrandKind.merchant,
      aliases: ['foodora', 'netpincer', 'foodpanda'],
      bgColor: Color(0xFFD70F64),
      fgColor: Colors.white,
      monogram: 'f',
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'mcdonalds',
      name: "McDonald's",
      kind: BrandKind.merchant,
      aliases: ['mcdonalds', "mcdonald's", 'meki'],
      bgColor: Color(0xFFDA291C),
      fgColor: Color(0xFFFFC72C),
      monogram: 'M',
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'kfc',
      name: 'KFC',
      kind: BrandKind.merchant,
      aliases: ['kfc'],
      bgColor: Color(0xFFE4002B),
      fgColor: Colors.white,
      monogram: 'KFC',
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'burgerking',
      name: 'Burger King',
      kind: BrandKind.merchant,
      aliases: ['burger king', 'bk'],
      bgColor: Color(0xFFD62300),
      fgColor: Color(0xFFF5EBDC),
      monogram: 'BK',
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'starbucks',
      name: 'Starbucks',
      kind: BrandKind.merchant,
      aliases: ['starbucks'],
      bgColor: Color(0xFF00704A),
      fgColor: Colors.white,
      monogram: 'SB',
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: '5togo',
      name: '5 to go',
      kind: BrandKind.merchant,
      aliases: ['5 to go', '5togo'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      monogram: '5',
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'tedscoffee',
      name: "Ted's Coffee",
      kind: BrandKind.merchant,
      aliases: ["ted's", 'teds', 'teds coffee', "ted's coffee"],
      bgColor: Color(0xFF1F2937),
      fgColor: Colors.white,
      monogram: 'TC',
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'costa',
      name: 'Costa Coffee',
      kind: BrandKind.merchant,
      aliases: ['costa', 'costa coffee'],
      bgColor: Color(0xFF6D1F37),
      fgColor: Colors.white,
      monogram: 'CC',
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'cafefrei',
      name: 'Café Frei',
      kind: BrandKind.merchant,
      aliases: ['cafe frei', 'frei'],
      bgColor: Color(0xFF451A03),
      fgColor: Color(0xFFFDE68A),
      monogram: 'CF',
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'luca',
      name: 'Simigeria Luca',
      kind: BrandKind.merchant,
      aliases: ['luca', 'simigeria luca'],
      bgColor: Color(0xFFF59E0B),
      fgColor: Colors.white,
      monogram: 'LUCA',
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'subway',
      name: 'Subway',
      kind: BrandKind.merchant,
      aliases: ['subway'],
      bgColor: Color(0xFF008C15),
      fgColor: Color(0xFFFFC600),
      monogram: 'SW',
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'dominos',
      name: "Domino's Pizza",
      kind: BrandKind.merchant,
      aliases: ['dominos', "domino's", 'dominos pizza'],
      bgColor: Color(0xFF006491),
      fgColor: Colors.white,
      monogram: 'DP',
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'pizzahut',
      name: 'Pizza Hut',
      kind: BrandKind.merchant,
      aliases: ['pizza hut', 'pizzahut'],
      bgColor: Color(0xFFEE3124),
      fgColor: Colors.white,
      monogram: 'PH',
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'vapiano',
      name: 'Vapiano',
      kind: BrandKind.merchant,
      aliases: ['vapiano'],
      bgColor: Color(0xFFB91C1C),
      fgColor: Colors.white,
      monogram: 'V',
      defaultCategoryKey: 'dining',
    ),

    // --- Fuel, Mobility & Travel ---
    BrandEntry(
      id: 'mol',
      name: 'MOL',
      kind: BrandKind.merchant,
      aliases: ['mol', 'mol move', 'mol limo'],
      bgColor: Color(0xFF00843D),
      fgColor: Colors.white,
      monogram: 'MOL',
      defaultCategoryKey: 'transport',
      featured: true,
    ),
    BrandEntry(
      id: 'omv',
      name: 'OMV',
      kind: BrandKind.merchant,
      aliases: ['omv'],
      bgColor: Color(0xFF005596),
      fgColor: Colors.white,
      monogram: 'OMV',
      defaultCategoryKey: 'transport',
      featured: true,
    ),
    BrandEntry(
      id: 'petrom',
      name: 'Petrom',
      kind: BrandKind.merchant,
      aliases: ['petrom', 'omv petrom'],
      bgColor: Color(0xFFFFD100),
      fgColor: Color(0xFF005596),
      monogram: 'PET',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'rompetrol',
      name: 'Rompetrol',
      kind: BrandKind.merchant,
      aliases: ['rompetrol'],
      bgColor: Color(0xFFF97316),
      fgColor: Colors.white,
      monogram: 'RP',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'lukoil',
      name: 'Lukoil',
      kind: BrandKind.merchant,
      aliases: ['lukoil'],
      bgColor: Color(0xFFE30613),
      fgColor: Colors.white,
      monogram: 'LUK',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'socar',
      name: 'Socar',
      kind: BrandKind.merchant,
      aliases: ['socar'],
      bgColor: Color(0xFF0284C7),
      fgColor: Colors.white,
      monogram: 'SOC',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'shell',
      name: 'Shell',
      kind: BrandKind.merchant,
      aliases: ['shell'],
      bgColor: Color(0xFFFFD500),
      fgColor: Color(0xFFDD1D21),
      monogram: 'SH',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'orlen',
      name: 'Orlen',
      kind: BrandKind.merchant,
      aliases: ['orlen'],
      bgColor: Color(0xFFD52B1E),
      fgColor: Colors.white,
      monogram: 'ORL',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'bolt',
      name: 'Bolt / Bolt Food',
      kind: BrandKind.merchant,
      aliases: ['bolt', 'bolt food'],
      bgColor: Color(0xFF34D186),
      fgColor: Colors.white,
      monogram: 'Bolt',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'uber',
      name: 'Uber',
      kind: BrandKind.merchant,
      aliases: ['uber', 'uber eats'],
      bgColor: Color(0xFF0F172A),
      fgColor: Colors.white,
      monogram: 'Uber',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'bkk',
      name: 'BKK / BudapestGO',
      kind: BrandKind.merchant,
      aliases: ['bkk', 'budapestgo', 'bkv'],
      bgColor: Color(0xFF4B1E78),
      fgColor: Colors.white,
      monogram: 'BKK',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'mav',
      name: 'MÁV',
      kind: BrandKind.merchant,
      aliases: ['mav', 'mav-start', 'volanbusz'],
      bgColor: Color(0xFF004B87),
      fgColor: Color(0xFFFFD100),
      monogram: 'MÁV',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'metrorex',
      name: 'STB / Metrorex',
      kind: BrandKind.merchant,
      aliases: ['stb', 'metrorex', 'infotb', 'ratb'],
      bgColor: Color(0xFF16A34A),
      fgColor: Colors.white,
      monogram: 'STB',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'cfr',
      name: 'CFR Călători',
      kind: BrandKind.merchant,
      aliases: ['cfr', 'cfr calatori'],
      bgColor: Color(0xFF1D4ED8),
      fgColor: Colors.white,
      monogram: 'CFR',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'wizzair',
      name: 'Wizz Air',
      kind: BrandKind.merchant,
      aliases: ['wizz', 'wizz air', 'wizzair'],
      bgColor: Color(0xFFC6007E),
      fgColor: Colors.white,
      monogram: 'WIZZ',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'ryanair',
      name: 'Ryanair',
      kind: BrandKind.merchant,
      aliases: ['ryanair'],
      bgColor: Color(0xFF073590),
      fgColor: Color(0xFFF1C933),
      monogram: 'RYR',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'tarom',
      name: 'TAROM',
      kind: BrandKind.merchant,
      aliases: ['tarom'],
      bgColor: Color(0xFF003B7E),
      fgColor: Colors.white,
      monogram: 'RO',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'lufthansa',
      name: 'Lufthansa',
      kind: BrandKind.merchant,
      aliases: ['lufthansa'],
      bgColor: Color(0xFF05164D),
      fgColor: Color(0xFFFFAD00),
      monogram: 'LH',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'flixbus',
      name: 'FlixBus',
      kind: BrandKind.merchant,
      aliases: ['flixbus', 'flix'],
      bgColor: Color(0xFF73D700),
      fgColor: Colors.white,
      monogram: 'FLIX',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'booking',
      name: 'Booking.com',
      kind: BrandKind.merchant,
      aliases: ['booking', 'booking.com'],
      bgColor: Color(0xFF003580),
      fgColor: Colors.white,
      monogram: 'B.',
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'airbnb',
      name: 'Airbnb',
      kind: BrandKind.merchant,
      aliases: ['airbnb'],
      bgColor: Color(0xFFFF5A5F),
      fgColor: Colors.white,
      monogram: 'AB',
      defaultCategoryKey: 'transport',
    ),

    // --- Utilities & Telecom (HU + RO) ---
    BrandEntry(
      id: 'mvm',
      name: 'MVM Next',
      kind: BrandKind.merchant,
      aliases: ['mvm', 'mvm next', 'elmu', 'emasz', 'fogaz'],
      bgColor: Color(0xFF005596),
      fgColor: Colors.white,
      monogram: 'MVM',
      defaultCategoryKey: 'housing',
      featured: true,
    ),
    BrandEntry(
      id: 'digi',
      name: 'Digi',
      kind: BrandKind.merchant,
      aliases: ['digi', 'rcs rds', 'rcs&rds', 'digi romania'],
      bgColor: Color(0xFF0055A5),
      fgColor: Colors.white,
      monogram: 'DIGI',
      defaultCategoryKey: 'housing',
      featured: true,
    ),
    BrandEntry(
      id: 'telekom',
      name: 'Telekom',
      kind: BrandKind.merchant,
      aliases: ['telekom', 'magyar telekom', 't-mobile'],
      bgColor: Color(0xFFE20074),
      fgColor: Colors.white,
      monogram: 'T',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'yettel',
      name: 'Yettel',
      kind: BrandKind.merchant,
      aliases: ['yettel', 'telenor'],
      bgColor: Color(0xFF002340),
      fgColor: Color(0xFFB4FF00),
      monogram: 'Y',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'one',
      name: 'One (HU)',
      kind: BrandKind.merchant,
      aliases: ['one', 'one hungary'],
      bgColor: Color(0xFF00A88F),
      fgColor: Colors.white,
      monogram: 'ONE',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'orange',
      name: 'Orange',
      kind: BrandKind.merchant,
      aliases: ['orange', 'orange romania', 'yoxo'],
      bgColor: Color(0xFFFF6600),
      fgColor: Colors.white,
      monogram: 'OR',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'vodafone',
      name: 'Vodafone',
      kind: BrandKind.merchant,
      aliases: ['vodafone', 'vodafone romania'],
      bgColor: Color(0xFFE60000),
      fgColor: Colors.white,
      monogram: 'VF',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'vizmuvek',
      name: 'Fővárosi Vízművek',
      kind: BrandKind.merchant,
      aliases: ['vizmuvek', 'fovarosi vizmuvek'],
      bgColor: Color(0xFF0284C7),
      fgColor: Colors.white,
      monogram: 'FV',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'hidroelectrica',
      name: 'Hidroelectrica',
      kind: BrandKind.merchant,
      aliases: ['hidroelectrica', 'ihidro'],
      bgColor: Color(0xFF0055A5),
      fgColor: Colors.white,
      monogram: 'HE',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'ppc',
      name: 'PPC Energy (Enel)',
      kind: BrandKind.merchant,
      aliases: ['ppc', 'ppc energy', 'enel'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      monogram: 'PPC',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'eon',
      name: 'E.ON',
      kind: BrandKind.merchant,
      aliases: ['eon', 'e.on', 'e-on'],
      bgColor: Color(0xFFEA1C0A),
      fgColor: Colors.white,
      monogram: 'E.ON',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'engie',
      name: 'ENGIE',
      kind: BrandKind.merchant,
      aliases: ['engie', 'myengie'],
      bgColor: Color(0xFF00AAFF),
      fgColor: Colors.white,
      monogram: 'ENG',
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'electrica',
      name: 'Electrica Furnizare',
      kind: BrandKind.merchant,
      aliases: ['electrica', 'electrica furnizare', 'myelectrica'],
      bgColor: Color(0xFF0055A5),
      fgColor: Colors.white,
      monogram: 'EF',
      defaultCategoryKey: 'housing',
    ),

    // --- Subscriptions & Digital ---
    BrandEntry(
      id: 'netflix',
      name: 'Netflix',
      kind: BrandKind.merchant,
      aliases: ['netflix', 'netflix standard', 'netflix premium'],
      bgColor: Color(0xFF141414),
      fgColor: Color(0xFFE50914),
      monogram: 'N',
      defaultCategoryKey: 'entertainment',
      featured: true,
    ),
    BrandEntry(
      id: 'spotify',
      name: 'Spotify',
      kind: BrandKind.merchant,
      aliases: ['spotify'],
      bgColor: Color(0xFF1DB954),
      fgColor: Color(0xFF111827),
      monogram: 'SP',
      defaultCategoryKey: 'entertainment',
      featured: true,
    ),
    BrandEntry(
      id: 'youtube',
      name: 'YouTube Premium',
      kind: BrandKind.merchant,
      aliases: ['youtube', 'youtube premium', 'yt'],
      bgColor: Color(0xFFFF0000),
      fgColor: Colors.white,
      monogram: 'YT',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'apple',
      name: 'Apple',
      kind: BrandKind.merchant,
      aliases: ['apple', 'icloud', 'app store', 'apple music', 'apple tv'],
      bgColor: Color(0xFF1F2937),
      fgColor: Colors.white,
      monogram: 'iOS',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'google',
      name: 'Google One',
      kind: BrandKind.merchant,
      aliases: ['google', 'google one', 'google play'],
      bgColor: Color(0xFF2563EB),
      fgColor: Colors.white,
      monogram: 'G',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'disney',
      name: 'Disney+',
      kind: BrandKind.merchant,
      aliases: ['disney', 'disney+'],
      bgColor: Color(0xFF113CCF),
      fgColor: Colors.white,
      monogram: 'D+',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'max',
      name: 'Max (HBO)',
      kind: BrandKind.merchant,
      aliases: ['max', 'hbo', 'hbo max'],
      bgColor: Color(0xFF002BE7),
      fgColor: Colors.white,
      monogram: 'max',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'primevideo',
      name: 'Prime Video',
      kind: BrandKind.merchant,
      aliases: ['prime video', 'primevideo'],
      bgColor: Color(0xFF00A8E1),
      fgColor: Colors.white,
      monogram: 'PV',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'voyo',
      name: 'VOYO',
      kind: BrandKind.merchant,
      aliases: ['voyo', 'protv'],
      bgColor: Color(0xFF0F172A),
      fgColor: Colors.white,
      monogram: 'VOYO',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'chatgpt',
      name: 'ChatGPT / OpenAI',
      kind: BrandKind.merchant,
      aliases: ['chatgpt', 'openai'],
      bgColor: Color(0xFF10A37F),
      fgColor: Colors.white,
      monogram: 'AI',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'claude',
      name: 'Claude',
      kind: BrandKind.merchant,
      aliases: ['claude', 'anthropic'],
      bgColor: Color(0xFFD97757),
      fgColor: Colors.white,
      monogram: 'CL',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'microsoft',
      name: 'Microsoft 365',
      kind: BrandKind.merchant,
      aliases: ['microsoft', 'microsoft 365', 'office'],
      bgColor: Color(0xFF0078D4),
      fgColor: Colors.white,
      monogram: 'MS',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'adobe',
      name: 'Adobe',
      kind: BrandKind.merchant,
      aliases: ['adobe', 'creative cloud'],
      bgColor: Color(0xFFFF0000),
      fgColor: Colors.white,
      monogram: 'Ad',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'github',
      name: 'GitHub',
      kind: BrandKind.merchant,
      aliases: ['github', 'copilot'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      monogram: 'GH',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'steam',
      name: 'Steam',
      kind: BrandKind.merchant,
      aliases: ['steam', 'valve'],
      bgColor: Color(0xFF1B2838),
      fgColor: Colors.white,
      monogram: 'ST',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'playstation',
      name: 'PlayStation',
      kind: BrandKind.merchant,
      aliases: ['playstation', 'psn', 'ps5'],
      bgColor: Color(0xFF003791),
      fgColor: Colors.white,
      monogram: 'PS',
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'xbox',
      name: 'Xbox',
      kind: BrandKind.merchant,
      aliases: ['xbox', 'game pass'],
      bgColor: Color(0xFF107C10),
      fgColor: Colors.white,
      monogram: 'XB',
      defaultCategoryKey: 'entertainment',
    ),

    // --- Pharmacies & Fitness (HU + RO) ---
    BrandEntry(
      id: 'benu',
      name: 'Benu Gyógyszertár',
      kind: BrandKind.merchant,
      aliases: ['benu', 'benu farmacia', 'patika'],
      bgColor: Color(0xFF15803D),
      fgColor: Colors.white,
      monogram: 'BENU',
      defaultCategoryKey: 'health',
    ),
    BrandEntry(
      id: 'catena',
      name: 'Catena',
      kind: BrandKind.merchant,
      aliases: ['catena', 'farmacia catena'],
      bgColor: Color(0xFF16A34A),
      fgColor: Colors.white,
      monogram: 'CAT',
      defaultCategoryKey: 'health',
    ),
    BrandEntry(
      id: 'drmax',
      name: 'Dr.Max / Sensiblu',
      kind: BrandKind.merchant,
      aliases: ['dr.max', 'drmax', 'dr max', 'sensiblu'],
      bgColor: Color(0xFF65A30D),
      fgColor: Colors.white,
      monogram: 'MAX',
      defaultCategoryKey: 'health',
    ),
    BrandEntry(
      id: 'farmaciatei',
      name: 'Farmacia Tei',
      kind: BrandKind.merchant,
      aliases: ['farmacia tei', 'bebe tei', 'tei'],
      bgColor: Color(0xFF65A30D),
      fgColor: Colors.white,
      monogram: 'TEI',
      defaultCategoryKey: 'health',
    ),
    BrandEntry(
      id: 'helpnet',
      name: 'Help Net',
      kind: BrandKind.merchant,
      aliases: ['help net', 'helpnet'],
      bgColor: Color(0xFFF97316),
      fgColor: Colors.white,
      monogram: 'HN',
      defaultCategoryKey: 'health',
    ),
    BrandEntry(
      id: 'pingvin',
      name: 'Pingvin Patika',
      kind: BrandKind.merchant,
      aliases: ['pingvin', 'pingvin patika'],
      bgColor: Color(0xFF0F766E),
      fgColor: Colors.white,
      monogram: 'PP',
      defaultCategoryKey: 'health',
    ),
    BrandEntry(
      id: 'worldclass',
      name: 'World Class',
      kind: BrandKind.merchant,
      aliases: ['world class', 'worldclass'],
      bgColor: Color(0xFFDC2626),
      fgColor: Colors.white,
      monogram: 'WC',
      defaultCategoryKey: 'health',
    ),
    BrandEntry(
      id: 'life1',
      name: 'Life1 Fitness',
      kind: BrandKind.merchant,
      aliases: ['life1', 'gym', 'fitness'],
      bgColor: Color(0xFFDC2626),
      fgColor: Colors.white,
      monogram: 'L1',
      defaultCategoryKey: 'health',
    ),
    BrandEntry(
      id: '7card',
      name: '7card',
      kind: BrandKind.merchant,
      aliases: ['7card', 'esx'],
      bgColor: Color(0xFFE11D48),
      fgColor: Colors.white,
      monogram: '7C',
      defaultCategoryKey: 'health',
    ),
  ];

  static String _norm(String input) {
    return input
        .toLowerCase()
        // Hungarian diacritics
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ö', 'o')
        .replaceAll('ő', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ű', 'u')
        // Romanian diacritics
        .replaceAll('ă', 'a')
        .replaceAll('â', 'a')
        .replaceAll('î', 'i')
        .replaceAll('ș', 's')
        .replaceAll('ş', 's')
        .replaceAll('ț', 't')
        .replaceAll('ţ', 't')
        .trim();
  }

  static BrandEntry? _matchFrom(String? text, List<BrandEntry> list) {
    if (text == null || text.trim().isEmpty) return null;
    final q = _norm(text);
    for (final b in list) {
      if (_norm(b.name) == q) return b;
      for (final a in b.aliases) {
        if (_norm(a) == q) return b;
      }
    }
    BrandEntry? best;
    var bestLen = 0;
    for (final b in list) {
      final candidates = [_norm(b.name), ...b.aliases.map(_norm)];
      for (final c in candidates) {
        if (c.length < 2) continue;
        final pattern =
            RegExp('(^|[^a-z0-9])${RegExp.escape(c)}(\$|[^a-z0-9])');
        if (pattern.hasMatch(q) && c.length > bestLen) {
          best = b;
          bestLen = c.length;
        }
      }
    }
    return best;
  }

  /// Matches an account name (e.g. "Banca Transilvania RON", "OTP Közös", "Revolut EUR", "PMÁP") to a bank brand.
  static BrandEntry? matchBank(String? accountName) =>
      _matchFrom(accountName, banks);

  /// Matches a merchant/subscription name (e.g. "Kaufland", "eMAG", "Lidl", "MVM Next") to a brand.
  static BrandEntry? matchMerchant(String? merchantName) =>
      _matchFrom(merchantName, merchants) ?? _matchFrom(merchantName, banks);

  /// Searches banks or merchants with Hungarian + Romanian diacritic folding.
  static List<BrandEntry> search(BrandKind kind, String query, {int? limit}) {
    final source = kind == BrandKind.bank ? banks : merchants;
    final q = _norm(query);
    if (q.isEmpty) {
      return limit == null ? source : source.take(limit).toList();
    }
    final startsWith = <BrandEntry>[];
    final contains = <BrandEntry>[];
    for (final b in source) {
      final n = _norm(b.name);
      final hitStart =
          n.startsWith(q) || b.aliases.any((a) => _norm(a).startsWith(q));
      if (hitStart) {
        startsWith.add(b);
      } else if (n.contains(q) || b.aliases.any((a) => _norm(a).contains(q))) {
        contains.add(b);
      }
    }
    final results = [...startsWith, ...contains];
    return limit == null ? results : results.take(limit).toList();
  }

  static List<BrandEntry> featured(BrandKind kind) =>
      (kind == BrandKind.bank ? banks : merchants)
          .where((b) => b.featured)
          .toList();

  /// Resolves the best matching household category ID for a merchant's default category key.
  static String? resolveCategoryId(BrandEntry brand, List<Category> categories) {
    final key = brand.defaultCategoryKey;
    if (key == null) return null;
    for (final c in categories) {
      final ic = _norm(c.icon);
      final en = _norm(c.nameEn);
      if (key == 'groceries' &&
          (ic.contains('shop') || ic.contains('groc') || en.contains('groc'))) {
        return c.id;
      }
      if (key == 'housing' &&
          (ic.contains('home') ||
              ic.contains('hous') ||
              en.contains('hous') ||
              en.contains('util'))) {
        return c.id;
      }
      if (key == 'dining' &&
          (ic.contains('rest') ||
              ic.contains('din') ||
              en.contains('din') ||
              en.contains('coffee'))) {
        return c.id;
      }
      if (key == 'transport' &&
          (ic.contains('car') ||
              ic.contains('trans') ||
              en.contains('trans'))) {
        return c.id;
      }
      if (key == 'health' &&
          (ic.contains('fav') ||
              ic.contains('health') ||
              ic.contains('med') ||
              en.contains('health'))) {
        return c.id;
      }
      if (key == 'entertainment' &&
          (ic.contains('celeb') ||
              ic.contains('ent') ||
              ic.contains('mov') ||
              en.contains('ent') ||
              en.contains('gift'))) {
        return c.id;
      }
    }
    return null;
  }
}

/// Renders a brand's real official logo asset inside a crisp circular badge,
/// falling back cleanly to a branded monogram while decoding or if missing.
class BrandLogoBadge extends StatelessWidget {
  const BrandLogoBadge({
    super.key,
    required this.brand,
    this.size = 40,
  });

  final BrandEntry brand;
  final double size;

  Widget _monogramFallback() {
    final fontSize = switch (brand.monogram.length) {
      1 => size * 0.46,
      2 => size * 0.35,
      3 => size * 0.28,
      4 => size * 0.23,
      _ => size * 0.20,
    };
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: brand.bgColor,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        brand.monogram,
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          color: brand.fgColor,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: brand.monogram.length >= 4 ? -0.5 : -0.2,
          height: 1,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.06),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        brand.logoAsset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        frameBuilder: (_, child, frame, wasSync) =>
            wasSync || frame != null ? child : _monogramFallback(),
        errorBuilder: (_, __, ___) => _monogramFallback(),
      ),
    );
  }
}

/// Renders a bespoke generated 3D icon inside a softly tinted circular container,
/// with an automatic fallback to a Material icon if the asset is unavailable.
class Custom3DIconBadge extends StatelessWidget {
  const Custom3DIconBadge({
    super.key,
    required this.assetPath,
    required this.tintColor,
    required this.fallbackIcon,
    this.size = 40,
  });

  final String assetPath;
  final Color tintColor;
  final IconData fallbackIcon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tintColor.withValues(alpha: 0.12),
        shape: BoxShape.circle,
        border: Border.all(
          color: tintColor.withValues(alpha: 0.16),
          width: 1,
        ),
      ),
      padding: EdgeInsets.all(size * 0.13),
      child: Image.asset(
        assetPath,
        fit: BoxFit.contain,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        frameBuilder: (_, child, frame, wasSync) => wasSync || frame != null
            ? child
            : Icon(fallbackIcon, size: size * 0.5, color: tintColor),
        errorBuilder: (_, __, ___) =>
            Icon(fallbackIcon, size: size * 0.5, color: tintColor),
      ),
    );
  }
}

/// Horizontal quick-pick strip of featured banks or merchants plus an "All" modal picker.
class BrandQuickPicker extends StatelessWidget {
  const BrandQuickPicker({
    super.key,
    required this.kind,
    required this.selectedName,
    required this.onSelected,
  });

  final BrandKind kind;
  final String selectedName;
  final ValueChanged<BrandEntry> onSelected;

  static Future<BrandEntry?> showSearchModal(
    BuildContext context, {
    required BrandKind kind,
  }) async {
    final l10n = AppLocalizations.of(context);
    return showModalBottomSheet<BrandEntry>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _BrandSearchSheet(kind: kind, l10n: l10n),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final items = BrandCatalog.featured(kind);
    final active = kind == BrandKind.bank
        ? BrandCatalog.matchBank(selectedName)
        : BrandCatalog.matchMerchant(selectedName);

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == items.length) {
            return ActionChip(
              avatar:
                  Icon(Icons.search_rounded, size: 17, color: scheme.primary),
              label: Text(
                kind == BrandKind.bank
                    ? l10n.t('All banks (${BrandCatalog.banks.length})',
                        'Összes bank (${BrandCatalog.banks.length})')
                    : l10n.t('All places (${BrandCatalog.merchants.length})',
                        'Összes hely (${BrandCatalog.merchants.length})'),
              ),
              onPressed: () async {
                final picked = await showSearchModal(context, kind: kind);
                if (picked != null) onSelected(picked);
              },
            );
          }
          final brand = items[index];
          final isSelected = active?.id == brand.id;
          return ChoiceChip(
            showCheckmark: false,
            avatar: BrandLogoBadge(brand: brand, size: 22),
            label: Text(brand.name),
            selected: isSelected,
            onSelected: (_) => onSelected(brand),
          );
        },
      ),
    );
  }
}

class _BrandSearchSheet extends StatefulWidget {
  const _BrandSearchSheet({required this.kind, required this.l10n});
  final BrandKind kind;
  final AppLocalizations l10n;

  @override
  State<_BrandSearchSheet> createState() => _BrandSearchSheetState();
}

class _BrandSearchSheetState extends State<_BrandSearchSheet> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final results = BrandCatalog.search(widget.kind, _searchCtrl.text);
    final l10n = widget.l10n;
    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollCtrl) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 4, 20, MediaQuery.viewInsetsOf(context).bottom + 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.kind == BrandKind.bank
                        ? l10n.t('Choose bank or provider',
                            'Bank vagy szolgáltató választása')
                        : l10n.t(
                            'Choose merchant or place', 'Hely vagy kereskedő'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  tooltip: l10n.t('Close', 'Bezárás'),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _searchCtrl,
              autofocus: false,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                hintText: widget.kind == BrandKind.bank
                    ? l10n.t('Search OTP, BT, ING, BCR, Revolut, Wise...',
                        'Keresés: OTP, BT, ING, BCR, Revolut, Wise...')
                    : l10n.t('Search Lidl, Kaufland, eMAG, Amazon, Wolt...',
                        'Keresés: Lidl, Kaufland, eMAG, Amazon, Wolt...'),
                suffixIcon: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.clear, size: 18),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: results.isEmpty
                  ? Center(
                      child: Text(
                        l10n.t('No matching brand found.',
                            'Nincs találat a keresésre.'),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    )
                  : ListView.separated(
                      controller: scrollCtrl,
                      itemCount: results.length,
                      separatorBuilder: (_, __) => const Divider(indent: 58),
                      itemBuilder: (context, index) {
                        final brand = results[index];
                        return ListTile(
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 4),
                          leading: BrandLogoBadge(brand: brand, size: 40),
                          title: Text(
                            brand.name,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded,
                              size: 18),
                          onTap: () => Navigator.pop(context, brand),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
