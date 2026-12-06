import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/auth/backend_session.dart';
import 'core/db/app_database.dart';
import 'core/l10n/generated/app_localizations.dart';
import 'core/domain/views.dart';
import 'features/accounts/presentation/account_details_screen.dart';
import 'features/accounts/presentation/accounts_screen.dart';
import 'features/activity/presentation/activity_screen.dart';
import 'features/auth/presentation/auth_screen.dart';
import 'features/budgets/presentation/budgets_screen.dart';
import 'features/categories/presentation/categories_screen.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/export/presentation/export_screen.dart';
import 'features/goals/presentation/goals_screen.dart';
import 'features/history/presentation/history_screen.dart';
import 'features/recurring/presentation/recurring_screen.dart';
import 'features/savings/presentation/savings_screen.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'features/settle_up/presentation/settle_up_screen.dart';
import 'features/stats/presentation/stats_screen.dart';
import 'features/transactions/presentation/transactions_screen.dart';
import 'theme.dart';

class AppNavHistory {
  final List<String> _stack = ['/'];
  bool _restoring = false;

  bool get canGoBack => _stack.length > 1;

  void record(String uri) {
    if (_restoring || uri.isEmpty) return;
    if (_stack.isNotEmpty && _stack.last == uri) return;
    _stack.add(uri);
    if (_stack.length > 50) _stack.removeAt(0);
  }

  String? popPrevious(String currentUri) {
    if (_stack.length <= 1) return null;
    if (_stack.last == currentUri) {
      _stack.removeLast();
    }
    if (_stack.isEmpty) return null;
    return _stack.last;
  }

  void runRestoring(VoidCallback action) {
    _restoring = true;
    try {
      action();
    } finally {
      _restoring = false;
    }
  }
}

final navHistoryProvider = Provider<AppNavHistory>((ref) {
  return AppNavHistory();
});

final appRouterProvider = Provider<GoRouter>((ref) {
  final history = ref.read(navHistoryProvider);
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(
          location: state.uri.path,
          navigationShell: navigationShell,
          child: navigationShell,
        ),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/',
                builder: (context, state) => const DashboardScreen()),
            GoRoute(
                path: '/budgets',
                builder: (context, state) => const BudgetsScreen()),
            GoRoute(
                path: '/goals',
                builder: (context, state) => GoalsScreen(
                    initialScope:
                        state.uri.queryParameters['scope'] ?? 'shared')),
            GoRoute(
                path: '/savings',
                builder: (context, state) => const SavingsScreen()),
            GoRoute(
                path: '/recurring',
                builder: (context, state) => const RecurringScreen()),
            GoRoute(
                path: '/history',
                builder: (context, state) => const HistoryScreen()),
            GoRoute(
                path: '/categories',
                builder: (context, state) => const CategoriesScreen()),
            GoRoute(
                path: '/activity',
                builder: (context, state) => const ActivityScreen()),
            GoRoute(
                path: '/export',
                builder: (context, state) => const ExportScreen()),
            GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen()),
            GoRoute(
                path: '/auth', builder: (context, state) => const AuthScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/transactions',
                builder: (context, state) => TransactionsScreen(
                    filterRequest: state.uri.queryParameters['request'],
                    startDate: DateTime.tryParse(
                        state.uri.queryParameters['from'] ?? ''),
                    endDate: DateTime.tryParse(
                        state.uri.queryParameters['to'] ?? ''),
                    view: ExpenseView.values
                        .where(
                            (v) => v.name == state.uri.queryParameters['view'])
                        .firstOrNull)),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/accounts',
                builder: (context, state) => const AccountsScreen()),
            GoRoute(
                path: '/accounts/:id',
                builder: (context, state) => AccountDetailsScreen(
                    accountId: state.pathParameters['id']!)),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/stats',
                builder: (context, state) => const StatsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/settle-up',
                builder: (context, state) => const SettleUpScreen()),
          ]),
        ],
      ),
    ],
  );
  void onRouteChange() {
    final uri = router.routerDelegate.currentConfiguration.uri.toString();
    if (uri.isNotEmpty) history.record(uri);
  }

  router.routerDelegate.addListener(onRouteChange);
  ref.onDispose(() {
    router.routerDelegate.removeListener(onRouteChange);
    router.dispose();
  });
  return router;
});

final GlobalKey<ScaffoldState> appShellScaffoldKey = GlobalKey<ScaffoldState>();

class AppShell extends ConsumerWidget {
  final String location;
  final Widget child;
  final StatefulNavigationShell? navigationShell;

  const AppShell(
      {super.key,
      required this.location,
      required this.child,
      this.navigationShell});

  static const _tabs = [
    '/',
    '/transactions',
    '/accounts',
    '/stats',
    '/settle-up'
  ];

  int _selectedIndex() {
    if (location.startsWith('/accounts')) return 2;
    final idx = _tabs.indexOf(location);
    return idx >= 0 ? idx : 0;
  }

  static void goBackOrHome(BuildContext context) {
    final scaffold = appShellScaffoldKey.currentState;
    if (scaffold?.isDrawerOpen == true) {
      scaffold!.closeDrawer();
      return;
    }
    final history = ProviderScope.containerOf(context, listen: false)
        .read(navHistoryProvider);
    final router = GoRouter.of(context);
    final currentUri =
        router.routerDelegate.currentConfiguration.uri.toString();
    final previous = history.popPrevious(currentUri);
    if (previous != null) {
      history.runRestoring(() => router.go(previous));
      return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      router.go('/');
    }
  }

  static void openDrawer(BuildContext context) {
    final state = appShellScaffoldKey.currentState ?? Scaffold.maybeOf(context);
    state?.openDrawer();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(dbTickProvider);
    final db = ref.watch(appDatabaseProvider);
    final meId = ref.watch(currentUserIdProvider);
    final isProd = ref.watch(productionModeProvider);
    final profile = db.findProfile(meId);
    final householdName = db.household?.name;
    final l10n = AppLocalizations.of(context);
    final duo = context.duo;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final selectedIdx = _selectedIndex();
    final isTabRoute =
        _tabs.contains(location) || location.startsWith('/accounts');

    final items =
        <({String path, IconData icon, IconData activeIcon, String label})>[
      (
        path: '/',
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard_rounded,
        label: l10n.t('Home', 'Kezdő'),
      ),
      (
        path: '/transactions',
        icon: Icons.receipt_long_outlined,
        activeIcon: Icons.receipt_long_rounded,
        label: l10n.t('Entries', 'Tételek'),
      ),
      (
        path: '/accounts',
        icon: Icons.account_balance_wallet_outlined,
        activeIcon: Icons.account_balance_wallet_rounded,
        label: l10n.accounts,
      ),
      (
        path: '/stats',
        icon: Icons.show_chart_rounded,
        activeIcon: Icons.show_chart_rounded,
        label: l10n.t('Statistics', 'Elemzés'),
      ),
      (
        path: '/settle-up',
        icon: Icons.handshake_outlined,
        activeIcon: Icons.handshake_rounded,
        label: l10n.t('Settle', 'Rendezés'),
      ),
    ];

    Widget sectionHeader(String title) => Padding(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 6),
          child: Text(
            title.toUpperCase(),
            style: text.labelSmall?.copyWith(
              color: duo.muted,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
            ),
          ),
        );

    final navHistory = ref.watch(navHistoryProvider);
    final canExitApp =
        !navHistory.canGoBack && !context.canPop() && location == '/';

    return PopScope(
      canPop: canExitApp,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        goBackOrHome(context);
      },
      child: Scaffold(
        key: appShellScaffoldKey,
        extendBody: false,
        drawer: Drawer(
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: duo.well,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(children: [
                    UserAvatar(
                      avatarType: profile?.avatarType ?? 'initials',
                      avatarUrl: profile?.avatarUrl,
                      name: profile?.displayName ?? l10n.appName,
                      size: 42,
                      color: parseHexColor(profile?.color, scheme.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            householdName?.isNotEmpty == true
                                ? householdName!
                                : l10n.appName,
                            style: text.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isProd
                                ? (profile?.displayName ?? l10n.appName)
                                : l10n.t('Demo • local data',
                                    'Demó • helyi adatok'),
                            style: text.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ]),
                ),
                sectionHeader(l10n.t('Overview', 'Áttekintés')),
                _navTile(
                    context, '/', Icons.dashboard_outlined, l10n.dashboard),
                _navTile(context, '/transactions', Icons.receipt_long_outlined,
                    l10n.transactions),
                _navTile(context, '/accounts',
                    Icons.account_balance_wallet_outlined, l10n.accounts),
                _navTile(context, '/settle-up', Icons.handshake_outlined,
                    l10n.settleUp),
                sectionHeader(l10n.t('Planning', 'Tervezés')),
                _navTile(
                    context, '/budgets', Icons.pie_chart_outline, l10n.budgets),
                _navTile(
                    context, '/stats', Icons.show_chart_rounded, l10n.stats),
                _navTile(context, '/history', Icons.calendar_month_outlined,
                    l10n.history),
                _navTile(context, '/goals', Icons.flag_outlined, l10n.goals),
                _navTile(context, '/savings', Icons.trending_up_outlined,
                    l10n.savings),
                _navTile(context, '/recurring', Icons.autorenew_outlined,
                    l10n.recurring),
                sectionHeader(l10n.t('Household & App', 'Háztartás és app')),
                _navTile(context, '/categories', Icons.category_outlined,
                    l10n.t('Categories', 'Kategóriák')),
                _navTile(context, '/activity',
                    Icons.notifications_none_outlined, l10n.activity),
                _navTile(context, '/export', Icons.download_outlined,
                    l10n.exportBackup),
                _navTile(context, '/auth', Icons.people_outline,
                    l10n.t('Household & Profile', 'Háztartás és profil')),
                _navTile(context, '/settings', Icons.settings_outlined,
                    l10n.settings),
              ],
            ),
          ),
        ),
        body: child,
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border(
              top: BorderSide(color: duo.hairline, width: 1),
            ),
          ),
          child: SafeArea(
            top: false,
            child: LayoutBuilder(builder: (context, constraints) {
              final large = MediaQuery.textScalerOf(context).scale(12) >= 16;
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (var i = 0; i < items.length; i++)
                    SizedBox(
                      width: large ? 112 : constraints.maxWidth / items.length,
                      child: Semantics(
                        selected: isTabRoute && i == selectedIdx,
                        child: TextButton(
                          onPressed: () => navigationShell?.goBranch(i),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                vertical: 8, horizontal: 2),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedContainer(
                                duration: MediaQuery.disableAnimationsOf(context)
                                    ? Duration.zero
                                    : Motion.page,
                                curve: Motion.easeOut,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isTabRoute && i == selectedIdx
                                      ? scheme.primary.withValues(alpha: 0.12)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: AnimatedScale(
                                  scale: isTabRoute && i == selectedIdx
                                      ? 1.06
                                      : 1.0,
                                  duration:
                                      MediaQuery.disableAnimationsOf(context)
                                          ? Duration.zero
                                          : Motion.page,
                                  curve: Motion.easeOut,
                                  child: Icon(
                                    isTabRoute && i == selectedIdx
                                        ? items[i].activeIcon
                                        : items[i].icon,
                                    size: 22,
                                    color: isTabRoute && i == selectedIdx
                                        ? scheme.primary
                                        : duo.muted,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                items[i].label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: isTabRoute && i == selectedIdx
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isTabRoute && i == selectedIdx
                                      ? scheme.primary
                                      : duo.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ]),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _navTile(
      BuildContext context, String path, IconData icon, String label) {
    final selected = location == path;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: ListTile(
        dense: true,
        visualDensity: VisualDensity.compact,
        leading: Icon(icon,
            size: 21, color: selected ? scheme.primary : context.duo.muted),
        title: Text(
          label,
          style: TextStyle(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.primary : scheme.onSurface,
          ),
        ),
        selected: selected,
        onTap: () {
          Navigator.of(context).pop();
          if (location == path) return;
          context.go(path);
        },
      ),
    );
  }
}
