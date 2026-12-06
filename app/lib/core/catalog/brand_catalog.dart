import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../db/tables/tables.dart';
import '../l10n/generated/app_localizations.dart';
import '../money/currency.dart';

enum BrandKind { bank, merchant }

enum BrandMarkStyle {
  wordmark,
  ring,
  splitBar,
  doubleDot,
  chevron,
  play,
  waves,
  arch,
  oval,
  star,
  bolt,
  ribbon,
}

/// Official bank or merchant catalog entry with offline brand styling and logo mark.
class BrandEntry {
  const BrandEntry({
    required this.id,
    required this.name,
    required this.kind,
    required this.aliases,
    required this.bgColor,
    required this.fgColor,
    required this.monogram,
    this.accentColor,
    this.markStyle = BrandMarkStyle.wordmark,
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
  final Color? accentColor;
  final String monogram;
  final BrandMarkStyle markStyle;
  final String? defaultCategoryKey;
  final AccountType defaultAccountType;
  final CurrencyCode? defaultCurrency;
  final bool featured;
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
      'transport' || 'directions_car' || 'car' || 'fuel' => '$_dir/transport.png',
      'health' || 'favorite' || 'medical' || 'local_hospital' => '$_dir/health.png',
      'entertainment' || 'celebration' || 'movie' || 'fun' || 'gift' || 'card_giftcard' =>
        '$_dir/entertainment.png',
      'salary' || 'work' || 'payments' || 'income' => '$_dir/salary.png',
      'savings' || 'piggy' || 'deposit' => '$_dir/savings.png',
      'investment' || 'trending_up' || 'stocks' => '$_dir/investment.png',
      'shopping' || 'shopping_bag' => '$_dir/shopping.png',
      'subscriptions' || 'autorenew' || 'streaming' => '$_dir/subscriptions.png',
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

/// Comprehensive offline catalog of Hungarian, European, and global banks & merchants.
class BrandCatalog {
  BrandCatalog._();

  static const List<BrandEntry> banks = [
    // Hungarian Retail & Treasury
    BrandEntry(
      id: 'otp',
      name: 'OTP Bank',
      kind: BrandKind.bank,
      aliases: ['otp', 'otp bank', 'otpbank', 'simple'],
      bgColor: Color(0xFF52AE30),
      fgColor: Colors.white,
      accentColor: Color(0xFFB7E89E),
      monogram: 'OTP',
      markStyle: BrandMarkStyle.ring,
      defaultCurrency: CurrencyCode.huf,
      featured: true,
    ),
    BrandEntry(
      id: 'revolut',
      name: 'Revolut',
      kind: BrandKind.bank,
      aliases: ['revolut', 'rev'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      accentColor: Color(0xFF38BDF8),
      monogram: 'R',
      markStyle: BrandMarkStyle.wordmark,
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
      accentColor: Color(0xFF163300),
      monogram: 'W',
      markStyle: BrandMarkStyle.chevron,
      defaultCurrency: CurrencyCode.eur,
      featured: true,
    ),
    BrandEntry(
      id: 'kh',
      name: 'K&H Bank',
      kind: BrandKind.bank,
      aliases: ['k&h', 'kh', 'k and h', 'kh bank', 'k&h bank'],
      bgColor: Color(0xFF003B7E),
      fgColor: Colors.white,
      accentColor: Color(0xFF38BDF8),
      monogram: 'K&H',
      markStyle: BrandMarkStyle.splitBar,
      defaultCurrency: CurrencyCode.huf,
      featured: true,
    ),
    BrandEntry(
      id: 'erste',
      name: 'Erste Bank',
      kind: BrandKind.bank,
      aliases: ['erste', 'erste bank', 'george'],
      bgColor: Color(0xFF005AA9),
      fgColor: Colors.white,
      accentColor: Color(0xFFE30613),
      monogram: 'E',
      markStyle: BrandMarkStyle.splitBar,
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
      accentColor: Color(0xFF60A5FA),
      monogram: 'MBH',
      markStyle: BrandMarkStyle.wordmark,
      defaultCurrency: CurrencyCode.huf,
      featured: true,
    ),
    BrandEntry(
      id: 'raiffeisen',
      name: 'Raiffeisen Bank',
      kind: BrandKind.bank,
      aliases: ['raiffeisen', 'raiffeisen bank', 'rafi'],
      bgColor: Color(0xFFFFE600),
      fgColor: Color(0xFF111827),
      accentColor: Color(0xFF111827),
      monogram: 'RB',
      markStyle: BrandMarkStyle.ribbon,
      defaultCurrency: CurrencyCode.huf,
      featured: true,
    ),
    BrandEntry(
      id: 'mak',
      name: 'Magyar Államkincstár',
      kind: BrandKind.bank,
      aliases: [
        'mak',
        'mák',
        'allamkincstar',
        'államkincstár',
        'webkincstar',
        'pmap',
        'pmáp',
        'dkj',
        'fixmap',
        'bmap',
        'allampapir',
      ],
      bgColor: Color(0xFF14532D),
      fgColor: Colors.white,
      accentColor: Color(0xFFF59E0B),
      monogram: 'MÁK',
      markStyle: BrandMarkStyle.ring,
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
      accentColor: Colors.white,
      monogram: 'UC',
      markStyle: BrandMarkStyle.ring,
      defaultCurrency: CurrencyCode.huf,
    ),
    BrandEntry(
      id: 'cib',
      name: 'CIB Bank',
      kind: BrandKind.bank,
      aliases: ['cib', 'cib bank', 'intesa'],
      bgColor: Color(0xFFD92B2B),
      fgColor: Colors.white,
      accentColor: Color(0xFFF97316),
      monogram: 'CIB',
      markStyle: BrandMarkStyle.splitBar,
      defaultCurrency: CurrencyCode.huf,
    ),
    BrandEntry(
      id: 'granit',
      name: 'Gránit Bank',
      kind: BrandKind.bank,
      aliases: ['granit', 'gránit', 'granit bank', 'gránit bank'],
      bgColor: Color(0xFF1E293B),
      fgColor: Color(0xFFFBBF24),
      accentColor: Color(0xFFFBBF24),
      monogram: 'GB',
      markStyle: BrandMarkStyle.ring,
      defaultCurrency: CurrencyCode.huf,
    ),
    BrandEntry(
      id: 'magnet',
      name: 'MagNet Bank',
      kind: BrandKind.bank,
      aliases: ['magnet', 'magnet bank'],
      bgColor: Color(0xFF9333EA),
      fgColor: Colors.white,
      accentColor: Color(0xFFE879F9),
      monogram: 'MN',
      markStyle: BrandMarkStyle.wordmark,
      defaultCurrency: CurrencyCode.huf,
    ),
    BrandEntry(
      id: 'szep',
      name: 'SZÉP Kártya',
      kind: BrandKind.bank,
      aliases: ['szep', 'szép', 'szep kartya', 'szép kártya'],
      bgColor: Color(0xFF0D9488),
      fgColor: Colors.white,
      accentColor: Color(0xFF99F6E4),
      monogram: 'SZÉP',
      markStyle: BrandMarkStyle.oval,
      defaultCurrency: CurrencyCode.huf,
    ),
    // Digital & International Banks
    BrandEntry(
      id: 'n26',
      name: 'N26',
      kind: BrandKind.bank,
      aliases: ['n26'],
      bgColor: Color(0xFF36A18B),
      fgColor: Colors.white,
      accentColor: Color(0xFFA7F3D0),
      monogram: 'N26',
      markStyle: BrandMarkStyle.wordmark,
      defaultCurrency: CurrencyCode.eur,
    ),
    BrandEntry(
      id: 'paypal',
      name: 'PayPal',
      kind: BrandKind.bank,
      aliases: ['paypal'],
      bgColor: Color(0xFF003087),
      fgColor: Colors.white,
      accentColor: Color(0xFF0079C1),
      monogram: 'PP',
      markStyle: BrandMarkStyle.doubleDot,
      defaultCurrency: CurrencyCode.eur,
    ),
    BrandEntry(
      id: 'curve',
      name: 'Curve',
      kind: BrandKind.bank,
      aliases: ['curve'],
      bgColor: Color(0xFF1D4ED8),
      fgColor: Colors.white,
      accentColor: Color(0xFFF43F5E),
      monogram: 'C',
      markStyle: BrandMarkStyle.ring,
      defaultCurrency: CurrencyCode.eur,
    ),
    BrandEntry(
      id: 'binx',
      name: 'BinX',
      kind: BrandKind.bank,
      aliases: ['binx'],
      bgColor: Color(0xFF0F172A),
      fgColor: Color(0xFF38BDF8),
      accentColor: Color(0xFF38BDF8),
      monogram: 'BX',
      markStyle: BrandMarkStyle.wordmark,
      defaultCurrency: CurrencyCode.huf,
    ),
    BrandEntry(
      id: 'bunq',
      name: 'bunq',
      kind: BrandKind.bank,
      aliases: ['bunq'],
      bgColor: Color(0xFF10B981),
      fgColor: Colors.white,
      accentColor: Color(0xFF3B82F6),
      monogram: 'bq',
      markStyle: BrandMarkStyle.splitBar,
      defaultCurrency: CurrencyCode.eur,
    ),
    // Brokers & Investment Platforms
    BrandEntry(
      id: 'lightyear',
      name: 'Lightyear',
      kind: BrandKind.bank,
      aliases: ['lightyear'],
      bgColor: Color(0xFF4F46E5),
      fgColor: Colors.white,
      accentColor: Color(0xFFA5B4FC),
      monogram: 'LY',
      markStyle: BrandMarkStyle.chevron,
      defaultAccountType: AccountType.investment,
      defaultCurrency: CurrencyCode.eur,
    ),
    BrandEntry(
      id: 'ibkr',
      name: 'Interactive Brokers',
      kind: BrandKind.bank,
      aliases: ['interactive brokers', 'ibkr', 'ib'],
      bgColor: Color(0xFFB91C1C),
      fgColor: Colors.white,
      accentColor: Color(0xFFFCA5A5),
      monogram: 'IB',
      markStyle: BrandMarkStyle.splitBar,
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
      accentColor: Color(0xFF7DD3FC),
      monogram: '212',
      markStyle: BrandMarkStyle.wordmark,
      defaultAccountType: AccountType.investment,
      defaultCurrency: CurrencyCode.eur,
    ),
    BrandEntry(
      id: 'kbc',
      name: 'K&H Értékpapír (KBC)',
      kind: BrandKind.bank,
      aliases: ['kbc', 'kbc equitas', 'kh ertekpapir', 'k&h értékpapír'],
      bgColor: Color(0xFF0369A1),
      fgColor: Colors.white,
      accentColor: Color(0xFF38BDF8),
      monogram: 'KBC',
      markStyle: BrandMarkStyle.wordmark,
      defaultAccountType: AccountType.investment,
      defaultCurrency: CurrencyCode.huf,
    ),
    BrandEntry(
      id: 'erstebroker',
      name: 'Erste Broker',
      kind: BrandKind.bank,
      aliases: ['erste broker', 'erstebroker', 'netbroker'],
      bgColor: Color(0xFF1E3A8A),
      fgColor: Colors.white,
      accentColor: Color(0xFFEF4444),
      monogram: 'EB',
      markStyle: BrandMarkStyle.splitBar,
      defaultAccountType: AccountType.investment,
      defaultCurrency: CurrencyCode.huf,
    ),
  ];

  static const List<BrandEntry> merchants = [
    // Groceries & Drugstores
    BrandEntry(
      id: 'lidl',
      name: 'Lidl',
      kind: BrandKind.merchant,
      aliases: ['lidl'],
      bgColor: Color(0xFF0050AA),
      fgColor: Color(0xFFFFF000),
      accentColor: Color(0xFFE60A14),
      monogram: 'LIDL',
      markStyle: BrandMarkStyle.ring,
      defaultCategoryKey: 'groceries',
      featured: true,
    ),
    BrandEntry(
      id: 'aldi',
      name: 'Aldi',
      kind: BrandKind.merchant,
      aliases: ['aldi'],
      bgColor: Color(0xFF00205B),
      fgColor: Colors.white,
      accentColor: Color(0xFFF37021),
      monogram: 'ALDI',
      markStyle: BrandMarkStyle.splitBar,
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
      accentColor: Color(0xFFE30613),
      monogram: 'SPAR',
      markStyle: BrandMarkStyle.ring,
      defaultCategoryKey: 'groceries',
      featured: true,
    ),
    BrandEntry(
      id: 'tesco',
      name: 'Tesco',
      kind: BrandKind.merchant,
      aliases: ['tesco', 'tesco express'],
      bgColor: Color(0xFF00539F),
      fgColor: Colors.white,
      accentColor: Color(0xFFEE1C2E),
      monogram: 'TESCO',
      markStyle: BrandMarkStyle.splitBar,
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'auchan',
      name: 'Auchan',
      kind: BrandKind.merchant,
      aliases: ['auchan'],
      bgColor: Color(0xFFE0001A),
      fgColor: Colors.white,
      accentColor: Color(0xFF16A34A),
      monogram: 'AU',
      markStyle: BrandMarkStyle.ring,
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'penny',
      name: 'Penny',
      kind: BrandKind.merchant,
      aliases: ['penny', 'penny market'],
      bgColor: Color(0xFFCD1719),
      fgColor: Color(0xFFFFE500),
      accentColor: Color(0xFFFFE500),
      monogram: 'PENNY',
      markStyle: BrandMarkStyle.oval,
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'prima',
      name: 'Príma / CBA',
      kind: BrandKind.merchant,
      aliases: ['prima', 'príma', 'cba'],
      bgColor: Color(0xFFB91C1C),
      fgColor: Colors.white,
      accentColor: Color(0xFFFDE047),
      monogram: 'CBA',
      markStyle: BrandMarkStyle.wordmark,
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'kifli',
      name: 'Kifli.hu',
      kind: BrandKind.merchant,
      aliases: ['kifli', 'kifli.hu'],
      bgColor: Color(0xFF65A30D),
      fgColor: Colors.white,
      accentColor: Color(0xFFD9F99D),
      monogram: 'KIFLI',
      markStyle: BrandMarkStyle.oval,
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'rossmann',
      name: 'Rossmann',
      kind: BrandKind.merchant,
      aliases: ['rossmann'],
      bgColor: Color(0xFFC8102E),
      fgColor: Colors.white,
      accentColor: Colors.white,
      monogram: 'R',
      markStyle: BrandMarkStyle.ring,
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'dm',
      name: 'dm',
      kind: BrandKind.merchant,
      aliases: ['dm', 'dm drogerie'],
      bgColor: Color(0xFF1D2475),
      fgColor: Colors.white,
      accentColor: Color(0xFFE30613),
      monogram: 'dm',
      markStyle: BrandMarkStyle.splitBar,
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'muller',
      name: 'Müller',
      kind: BrandKind.merchant,
      aliases: ['muller', 'müller'],
      bgColor: Color(0xFFF97316),
      fgColor: Colors.white,
      accentColor: Color(0xFFFDE68A),
      monogram: 'M',
      markStyle: BrandMarkStyle.star,
      defaultCategoryKey: 'groceries',
    ),
    BrandEntry(
      id: 'ecofamily',
      name: 'EcoFamily',
      kind: BrandKind.merchant,
      aliases: ['ecofamily', 'eco family'],
      bgColor: Color(0xFF15803D),
      fgColor: Colors.white,
      accentColor: Color(0xFF86EFAC),
      monogram: 'ECO',
      markStyle: BrandMarkStyle.wordmark,
      defaultCategoryKey: 'groceries',
    ),

    // Dining, Coffee & Delivery
    BrandEntry(
      id: 'wolt',
      name: 'Wolt',
      kind: BrandKind.merchant,
      aliases: ['wolt', 'wolt market'],
      bgColor: Color(0xFF009DE0),
      fgColor: Colors.white,
      accentColor: Color(0xFFBAE6FD),
      monogram: 'Wolt',
      markStyle: BrandMarkStyle.wordmark,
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
      accentColor: Color(0xFFFBCFE8),
      monogram: 'f',
      markStyle: BrandMarkStyle.oval,
      defaultCategoryKey: 'dining',
      featured: true,
    ),
    BrandEntry(
      id: 'mcdonalds',
      name: "McDonald's",
      kind: BrandKind.merchant,
      aliases: ['mcdonalds', "mcdonald's", 'meki', 'mc'],
      bgColor: Color(0xFFDA291C),
      fgColor: Color(0xFFFFC72C),
      accentColor: Color(0xFFFFC72C),
      monogram: 'M',
      markStyle: BrandMarkStyle.arch,
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'burgerking',
      name: 'Burger King',
      kind: BrandKind.merchant,
      aliases: ['burger king', 'bk'],
      bgColor: Color(0xFFD62300),
      fgColor: Color(0xFFF5EBDC),
      accentColor: Color(0xFFFF8732),
      monogram: 'BK',
      markStyle: BrandMarkStyle.oval,
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'kfc',
      name: 'KFC',
      kind: BrandKind.merchant,
      aliases: ['kfc'],
      bgColor: Color(0xFFE4002B),
      fgColor: Colors.white,
      accentColor: Color(0xFF111827),
      monogram: 'KFC',
      markStyle: BrandMarkStyle.splitBar,
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'starbucks',
      name: 'Starbucks',
      kind: BrandKind.merchant,
      aliases: ['starbucks'],
      bgColor: Color(0xFF00704A),
      fgColor: Colors.white,
      accentColor: Color(0xFFA7F3D0),
      monogram: 'SB',
      markStyle: BrandMarkStyle.ring,
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'costa',
      name: 'Costa Coffee',
      kind: BrandKind.merchant,
      aliases: ['costa', 'costa coffee'],
      bgColor: Color(0xFF6D1F37),
      fgColor: Colors.white,
      accentColor: Color(0xFFFDA4AF),
      monogram: 'CC',
      markStyle: BrandMarkStyle.ring,
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'cafefrei',
      name: 'Café Frei',
      kind: BrandKind.merchant,
      aliases: ['cafe frei', 'café frei', 'frei'],
      bgColor: Color(0xFF451A03),
      fgColor: Color(0xFFFDE68A),
      accentColor: Color(0xFFD97706),
      monogram: 'CF',
      markStyle: BrandMarkStyle.ring,
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'vapiano',
      name: 'Vapiano',
      kind: BrandKind.merchant,
      aliases: ['vapiano'],
      bgColor: Color(0xFFB91C1C),
      fgColor: Colors.white,
      accentColor: Color(0xFFFCA5A5),
      monogram: 'V',
      markStyle: BrandMarkStyle.wordmark,
      defaultCategoryKey: 'dining',
    ),
    BrandEntry(
      id: 'pizzahut',
      name: 'Pizza Hut',
      kind: BrandKind.merchant,
      aliases: ['pizza hut', 'pizzahut'],
      bgColor: Color(0xFFEE3124),
      fgColor: Colors.white,
      accentColor: Color(0xFF111827),
      monogram: 'PH',
      markStyle: BrandMarkStyle.oval,
      defaultCategoryKey: 'dining',
    ),

    // Utilities, Telecom & Transit
    BrandEntry(
      id: 'mvm',
      name: 'MVM Next',
      kind: BrandKind.merchant,
      aliases: ['mvm', 'mvm next', 'elmu', 'émász', 'főgáz'],
      bgColor: Color(0xFF005596),
      fgColor: Colors.white,
      accentColor: Color(0xFF84CC16),
      monogram: 'MVM',
      markStyle: BrandMarkStyle.bolt,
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
      accentColor: Colors.white,
      monogram: 'T',
      markStyle: BrandMarkStyle.wordmark,
      defaultCategoryKey: 'housing',
      featured: true,
    ),
    BrandEntry(
      id: 'yettel',
      name: 'Yettel',
      kind: BrandKind.merchant,
      aliases: ['yettel', 'telenor'],
      bgColor: Color(0xFF002340),
      fgColor: Color(0xFFB4FF00),
      accentColor: Color(0xFFB4FF00),
      monogram: 'Y',
      markStyle: BrandMarkStyle.wordmark,
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'one',
      name: 'One (Vodafone)',
      kind: BrandKind.merchant,
      aliases: ['one', 'vodafone', 'digi'],
      bgColor: Color(0xFF00A88F),
      fgColor: Colors.white,
      accentColor: Color(0xFF99F6E4),
      monogram: 'ONE',
      markStyle: BrandMarkStyle.ring,
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'vizmuvek',
      name: 'Fővárosi Vízművek',
      kind: BrandKind.merchant,
      aliases: ['vizmuvek', 'vízművek', 'fővárosi vízművek', 'water'],
      bgColor: Color(0xFF0284C7),
      fgColor: Colors.white,
      accentColor: Color(0xFFBAE6FD),
      monogram: 'FV',
      markStyle: BrandMarkStyle.waves,
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'bkk',
      name: 'BKK / BudapestGO',
      kind: BrandKind.merchant,
      aliases: ['bkk', 'budapestgo', 'bkv'],
      bgColor: Color(0xFF4B1E78),
      fgColor: Colors.white,
      accentColor: Color(0xFFC084FC),
      monogram: 'BKK',
      markStyle: BrandMarkStyle.ring,
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'mav',
      name: 'MÁV',
      kind: BrandKind.merchant,
      aliases: ['mav', 'máv', 'mav-start', 'volanbusz', 'volánbusz'],
      bgColor: Color(0xFF004B87),
      fgColor: Color(0xFFFFD100),
      accentColor: Color(0xFFFFD100),
      monogram: 'MÁV',
      markStyle: BrandMarkStyle.splitBar,
      defaultCategoryKey: 'transport',
    ),

    // Fuel, Rides & Travel
    BrandEntry(
      id: 'mol',
      name: 'MOL',
      kind: BrandKind.merchant,
      aliases: ['mol', 'mol move', 'mol limo'],
      bgColor: Color(0xFF00843D),
      fgColor: Colors.white,
      accentColor: Color(0xFFE30613),
      monogram: 'MOL',
      markStyle: BrandMarkStyle.splitBar,
      defaultCategoryKey: 'transport',
      featured: true,
    ),
    BrandEntry(
      id: 'shell',
      name: 'Shell',
      kind: BrandKind.merchant,
      aliases: ['shell'],
      bgColor: Color(0xFFFFD500),
      fgColor: Color(0xFFDD1D21),
      accentColor: Color(0xFFDD1D21),
      monogram: 'SH',
      markStyle: BrandMarkStyle.ring,
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'omv',
      name: 'OMV',
      kind: BrandKind.merchant,
      aliases: ['omv'],
      bgColor: Color(0xFF005596),
      fgColor: Colors.white,
      accentColor: Color(0xFF22C55E),
      monogram: 'OMV',
      markStyle: BrandMarkStyle.splitBar,
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'orlen',
      name: 'Orlen',
      kind: BrandKind.merchant,
      aliases: ['orlen'],
      bgColor: Color(0xFFD52B1E),
      fgColor: Colors.white,
      accentColor: Colors.white,
      monogram: 'ORL',
      markStyle: BrandMarkStyle.wordmark,
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'bolt',
      name: 'Bolt',
      kind: BrandKind.merchant,
      aliases: ['bolt', 'bolt food'],
      bgColor: Color(0xFF34D186),
      fgColor: Colors.white,
      accentColor: Color(0xFF064E3B),
      monogram: 'Bolt',
      markStyle: BrandMarkStyle.wordmark,
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'uber',
      name: 'Uber',
      kind: BrandKind.merchant,
      aliases: ['uber'],
      bgColor: Color(0xFF0F172A),
      fgColor: Colors.white,
      accentColor: Color(0xFF94A3B8),
      monogram: 'Uber',
      markStyle: BrandMarkStyle.wordmark,
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'wizzair',
      name: 'Wizz Air',
      kind: BrandKind.merchant,
      aliases: ['wizz', 'wizz air', 'wizzair'],
      bgColor: Color(0xFFC6007E),
      fgColor: Colors.white,
      accentColor: Color(0xFF1D4ED8),
      monogram: 'WIZZ',
      markStyle: BrandMarkStyle.splitBar,
      defaultCategoryKey: 'transport',
    ),
    BrandEntry(
      id: 'ryanair',
      name: 'Ryanair',
      kind: BrandKind.merchant,
      aliases: ['ryanair'],
      bgColor: Color(0xFF073590),
      fgColor: Color(0xFFF1C933),
      accentColor: Color(0xFFF1C933),
      monogram: 'RYR',
      markStyle: BrandMarkStyle.ring,
      defaultCategoryKey: 'transport',
    ),

    // Shopping & Home
    BrandEntry(
      id: 'ikea',
      name: 'IKEA',
      kind: BrandKind.merchant,
      aliases: ['ikea'],
      bgColor: Color(0xFF0051BA),
      fgColor: Color(0xFFFFDA1A),
      accentColor: Color(0xFFFFDA1A),
      monogram: 'IKEA',
      markStyle: BrandMarkStyle.oval,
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
      accentColor: Color(0xFF84CC16),
      monogram: 'ALZA',
      markStyle: BrandMarkStyle.splitBar,
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'emag',
      name: 'eMAG',
      kind: BrandKind.merchant,
      aliases: ['emag', 'emag.hu'],
      bgColor: Color(0xFFEF2809),
      fgColor: Colors.white,
      accentColor: Color(0xFF005EB8),
      monogram: 'eMAG',
      markStyle: BrandMarkStyle.splitBar,
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'mediamarkt',
      name: 'MediaMarkt',
      kind: BrandKind.merchant,
      aliases: ['mediamarkt', 'media markt'],
      bgColor: Color(0xFFDF0000),
      fgColor: Colors.white,
      accentColor: Color(0xFF111827),
      monogram: 'MM',
      markStyle: BrandMarkStyle.ring,
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'decathlon',
      name: 'Decathlon',
      kind: BrandKind.merchant,
      aliases: ['decathlon'],
      bgColor: Color(0xFF0082C3),
      fgColor: Colors.white,
      accentColor: Color(0xFFBAE6FD),
      monogram: 'DEC',
      markStyle: BrandMarkStyle.wordmark,
      defaultCategoryKey: 'health',
    ),
    BrandEntry(
      id: 'zara',
      name: 'Zara',
      kind: BrandKind.merchant,
      aliases: ['zara'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      accentColor: Color(0xFFE5E7EB),
      monogram: 'ZARA',
      markStyle: BrandMarkStyle.wordmark,
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'hm',
      name: 'H&M',
      kind: BrandKind.merchant,
      aliases: ['h&m', 'hm'],
      bgColor: Color(0xFFE50010),
      fgColor: Colors.white,
      accentColor: Colors.white,
      monogram: 'H&M',
      markStyle: BrandMarkStyle.wordmark,
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'nike',
      name: 'Nike',
      kind: BrandKind.merchant,
      aliases: ['nike'],
      bgColor: Color(0xFF111827),
      fgColor: Colors.white,
      accentColor: Color(0xFFF97316),
      monogram: 'NIKE',
      markStyle: BrandMarkStyle.chevron,
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'amazon',
      name: 'Amazon',
      kind: BrandKind.merchant,
      aliases: ['amazon', 'amazon.de', 'amazon prime'],
      bgColor: Color(0xFF232F3E),
      fgColor: Colors.white,
      accentColor: Color(0xFFFF9900),
      monogram: 'a',
      markStyle: BrandMarkStyle.arch,
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'temu',
      name: 'Temu',
      kind: BrandKind.merchant,
      aliases: ['temu', 'aliexpress', 'shein'],
      bgColor: Color(0xFFFB7701),
      fgColor: Colors.white,
      accentColor: Color(0xFFFDE68A),
      monogram: 'TEMU',
      markStyle: BrandMarkStyle.wordmark,
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'obi',
      name: 'OBI',
      kind: BrandKind.merchant,
      aliases: ['obi', 'praktiker', 'bauhaus'],
      bgColor: Color(0xFFFF6600),
      fgColor: Colors.white,
      accentColor: Color(0xFF111827),
      monogram: 'OBI',
      markStyle: BrandMarkStyle.wordmark,
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'jysk',
      name: 'JYSK',
      kind: BrandKind.merchant,
      aliases: ['jysk'],
      bgColor: Color(0xFF143C8C),
      fgColor: Colors.white,
      accentColor: Color(0xFF93C5FD),
      monogram: 'JYSK',
      markStyle: BrandMarkStyle.wordmark,
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'pepco',
      name: 'Pepco',
      kind: BrandKind.merchant,
      aliases: ['pepco'],
      bgColor: Color(0xFF0055A5),
      fgColor: Colors.white,
      accentColor: Color(0xFFE30613),
      monogram: 'PEP',
      markStyle: BrandMarkStyle.splitBar,
      defaultCategoryKey: 'housing',
    ),
    BrandEntry(
      id: 'libri',
      name: 'Libri',
      kind: BrandKind.merchant,
      aliases: ['libri', 'bookline'],
      bgColor: Color(0xFF1E3A8A),
      fgColor: Color(0xFFFBBF24),
      accentColor: Color(0xFFFBBF24),
      monogram: 'LIB',
      markStyle: BrandMarkStyle.ribbon,
      defaultCategoryKey: 'entertainment',
    ),

    // Subscriptions & Digital
    BrandEntry(
      id: 'netflix',
      name: 'Netflix',
      kind: BrandKind.merchant,
      aliases: ['netflix', 'netflix standard', 'netflix premium'],
      bgColor: Color(0xFF141414),
      fgColor: Color(0xFFE50914),
      accentColor: Color(0xFFE50914),
      monogram: 'N',
      markStyle: BrandMarkStyle.ribbon,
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
      accentColor: Color(0xFF111827),
      monogram: 'SP',
      markStyle: BrandMarkStyle.waves,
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
      accentColor: Colors.white,
      monogram: 'YT',
      markStyle: BrandMarkStyle.play,
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'apple',
      name: 'Apple',
      kind: BrandKind.merchant,
      aliases: ['apple', 'icloud', 'app store', 'apple music', 'apple tv'],
      bgColor: Color(0xFF1F2937),
      fgColor: Colors.white,
      accentColor: Color(0xFF9CA3AF),
      monogram: 'iOS',
      markStyle: BrandMarkStyle.ring,
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'google',
      name: 'Google One',
      kind: BrandKind.merchant,
      aliases: ['google', 'google one', 'google play'],
      bgColor: Color(0xFF2563EB),
      fgColor: Colors.white,
      accentColor: Color(0xFFFACC15),
      monogram: 'G',
      markStyle: BrandMarkStyle.ring,
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'disney',
      name: 'Disney+',
      kind: BrandKind.merchant,
      aliases: ['disney', 'disney+'],
      bgColor: Color(0xFF113CCF),
      fgColor: Colors.white,
      accentColor: Color(0xFF38BDF8),
      monogram: 'D+',
      markStyle: BrandMarkStyle.arch,
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'max',
      name: 'Max (HBO)',
      kind: BrandKind.merchant,
      aliases: ['max', 'hbo', 'hbo max'],
      bgColor: Color(0xFF002BE7),
      fgColor: Colors.white,
      accentColor: Color(0xFF93C5FD),
      monogram: 'max',
      markStyle: BrandMarkStyle.wordmark,
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'chatgpt',
      name: 'ChatGPT / OpenAI',
      kind: BrandKind.merchant,
      aliases: ['chatgpt', 'openai'],
      bgColor: Color(0xFF10A37F),
      fgColor: Colors.white,
      accentColor: Color(0xFFA7F3D0),
      monogram: 'AI',
      markStyle: BrandMarkStyle.ring,
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'claude',
      name: 'Claude',
      kind: BrandKind.merchant,
      aliases: ['claude', 'anthropic'],
      bgColor: Color(0xFFD97757),
      fgColor: Colors.white,
      accentColor: Color(0xFFFED7AA),
      monogram: 'CL',
      markStyle: BrandMarkStyle.star,
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'microsoft',
      name: 'Microsoft 365',
      kind: BrandKind.merchant,
      aliases: ['microsoft', 'microsoft 365', 'xbox', 'office'],
      bgColor: Color(0xFF0078D4),
      fgColor: Colors.white,
      accentColor: Color(0xFF10B981),
      monogram: 'MS',
      markStyle: BrandMarkStyle.doubleDot,
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'steam',
      name: 'Steam',
      kind: BrandKind.merchant,
      aliases: ['steam', 'valve'],
      bgColor: Color(0xFF1B2838),
      fgColor: Colors.white,
      accentColor: Color(0xFF66C0F4),
      monogram: 'ST',
      markStyle: BrandMarkStyle.ring,
      defaultCategoryKey: 'entertainment',
    ),
    BrandEntry(
      id: 'playstation',
      name: 'PlayStation',
      kind: BrandKind.merchant,
      aliases: ['playstation', 'psn', 'ps5'],
      bgColor: Color(0xFF003791),
      fgColor: Colors.white,
      accentColor: Color(0xFF60A5FA),
      monogram: 'PS',
      markStyle: BrandMarkStyle.wordmark,
      defaultCategoryKey: 'entertainment',
    ),

    // Health & Fitness
    BrandEntry(
      id: 'benu',
      name: 'Benu Gyógyszertár',
      kind: BrandKind.merchant,
      aliases: ['benu', 'gyogyszertar', 'gyógyszertár', 'patika'],
      bgColor: Color(0xFF15803D),
      fgColor: Colors.white,
      accentColor: Color(0xFFFACC15),
      monogram: 'BENU',
      markStyle: BrandMarkStyle.splitBar,
      defaultCategoryKey: 'health',
    ),
    BrandEntry(
      id: 'pingvin',
      name: 'Pingvin Patika',
      kind: BrandKind.merchant,
      aliases: ['pingvin', 'pingvin patika'],
      bgColor: Color(0xFF0F766E),
      fgColor: Colors.white,
      accentColor: Color(0xFF99F6E4),
      monogram: 'PP',
      markStyle: BrandMarkStyle.oval,
      defaultCategoryKey: 'health',
    ),
    BrandEntry(
      id: 'life1',
      name: 'Life1 Fitness',
      kind: BrandKind.merchant,
      aliases: ['life1', 'gym', 'fitness', 'john reed', 'scitec'],
      bgColor: Color(0xFFDC2626),
      fgColor: Colors.white,
      accentColor: Color(0xFFFCA5A5),
      monogram: 'L1',
      markStyle: BrandMarkStyle.bolt,
      defaultCategoryKey: 'health',
    ),
  ];

  static String _norm(String input) {
    return input
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ö', 'o')
        .replaceAll('ő', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ű', 'u')
        .trim();
  }

  static BrandEntry? _matchFrom(String? text, List<BrandEntry> list) {
    if (text == null || text.trim().isEmpty) return null;
    final q = _norm(text);
    // Exact name or alias match first
    for (final b in list) {
      if (_norm(b.name) == q) return b;
      for (final a in b.aliases) {
        if (_norm(a) == q) return b;
      }
    }
    // Word-boundary / contains match (longest alias wins to avoid 'one' matching 'money')
    BrandEntry? best;
    var bestLen = 0;
    for (final b in list) {
      final candidates = [_norm(b.name), ...b.aliases.map(_norm)];
      for (final c in candidates) {
        if (c.length < 2) continue;
        final pattern = RegExp('(^|[^a-z0-9])${RegExp.escape(c)}(\$|[^a-z0-9])');
        if (pattern.hasMatch(q) && c.length > bestLen) {
          best = b;
          bestLen = c.length;
        }
      }
    }
    return best;
  }

  /// Matches an account name (e.g. "Revolut EUR", "OTP Közös", "PMÁP / Savings") to a bank brand.
  static BrandEntry? matchBank(String? accountName) =>
      _matchFrom(accountName, banks);

  /// Matches a merchant/subscription name (e.g. "Lidl", "MVM Next", "Netflix Standard") to a brand.
  static BrandEntry? matchMerchant(String? merchantName) =>
      _matchFrom(merchantName, merchants) ?? _matchFrom(merchantName, banks);

  /// Searches banks or merchants with diacritic-insensitive matching.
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

/// Crisp, official-style brand logo badge for banks and merchants.
class BrandLogoBadge extends StatelessWidget {
  const BrandLogoBadge({
    super.key,
    required this.brand,
    this.size = 40,
  });

  final BrandEntry brand;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fontSize = switch (brand.monogram.length) {
      1 => size * 0.48,
      2 => size * 0.36,
      3 => size * 0.29,
      4 => size * 0.24,
      _ => size * 0.21,
    };

    Widget centerContent() {
      switch (brand.markStyle) {
        case BrandMarkStyle.play:
          return Icon(Icons.play_arrow_rounded,
              color: brand.fgColor, size: size * 0.56);
        case BrandMarkStyle.waves:
          return CustomPaint(
            size: Size.square(size * 0.56),
            painter: _WavesPainter(color: brand.fgColor),
          );
        case BrandMarkStyle.chevron:
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                brand.monogram,
                style: TextStyle(
                  color: brand.fgColor,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                  height: 1,
                ),
              ),
            ],
          );
        default:
          return Text(
            brand.monogram,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              color: brand.fgColor,
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: brand.monogram.length >= 4 ? -0.6 : -0.2,
              height: 1,
            ),
          );
      }
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: brand.bgColor,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: brand.bgColor.withValues(alpha: 0.24),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (brand.markStyle == BrandMarkStyle.ring &&
                brand.accentColor != null)
              Container(
                margin: EdgeInsets.all(size * 0.08),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: brand.accentColor!.withValues(alpha: 0.85),
                    width: math.max(1.5, size * 0.055),
                  ),
                ),
              ),
            if (brand.markStyle == BrandMarkStyle.splitBar &&
                brand.accentColor != null)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: size * 0.22,
                child: ColoredBox(color: brand.accentColor!),
              ),
            if (brand.markStyle == BrandMarkStyle.oval &&
                brand.accentColor != null)
              Container(
                width: size * 0.84,
                height: size * 0.56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(size),
                  border: Border.all(
                    color: brand.accentColor!.withValues(alpha: 0.85),
                    width: math.max(1.4, size * 0.045),
                  ),
                ),
              ),
            if (brand.markStyle == BrandMarkStyle.arch &&
                brand.accentColor != null)
              Positioned(
                bottom: size * 0.14,
                child: Container(
                  width: size * 0.46,
                  height: math.max(2.0, size * 0.065),
                  decoration: BoxDecoration(
                    color: brand.accentColor,
                    borderRadius: BorderRadius.circular(size),
                  ),
                ),
              ),
            if (brand.markStyle == BrandMarkStyle.bolt &&
                brand.accentColor != null)
              Positioned(
                top: size * 0.09,
                right: size * 0.15,
                child: Container(
                  width: size * 0.16,
                  height: size * 0.16,
                  decoration: BoxDecoration(
                    color: brand.accentColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            if (brand.markStyle == BrandMarkStyle.doubleDot &&
                brand.accentColor != null)
              Positioned(
                top: size * 0.1,
                right: size * 0.12,
                child: Container(
                  width: size * 0.22,
                  height: size * 0.22,
                  decoration: BoxDecoration(
                    color: brand.accentColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            if (brand.markStyle == BrandMarkStyle.ribbon &&
                brand.accentColor != null)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: size * 0.16,
                child: ColoredBox(
                  color: brand.accentColor!.withValues(alpha: 0.28),
                ),
              ),
            Padding(
              padding: EdgeInsets.only(
                bottom: brand.markStyle == BrandMarkStyle.splitBar
                    ? size * 0.1
                    : 0,
              ),
              child: centerContent(),
            ),
          ],
        ),
      ),
    );
  }
}

class _WavesPainter extends CustomPainter {
  const _WavesPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = size.width * 0.12;

    for (var i = 0; i < 3; i++) {
      final y = size.height * (0.3 + i * 0.22);
      final inset = size.width * (0.08 + i * 0.06);
      final path = Path()
        ..moveTo(inset, y + size.height * 0.05)
        ..quadraticBezierTo(
          size.width * 0.48,
          y - size.height * 0.12,
          size.width - inset,
          y + size.height * 0.08,
        );
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WavesPainter oldDelegate) =>
      oldDelegate.color != color;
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
              avatar: Icon(Icons.search_rounded, size: 17, color: scheme.primary),
              label: Text(
                kind == BrandKind.bank
                    ? l10n.t('All banks', 'Összes bank')
                    : l10n.t('All places', 'Összes hely'),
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
                    ? l10n.t('Search OTP, Revolut, Wise, Erste...',
                        'Keresés: OTP, Revolut, Wise, Erste...')
                    : l10n.t('Search Lidl, Wolt, Netflix, MOL...',
                        'Keresés: Lidl, Wolt, Netflix, MOL...'),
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
