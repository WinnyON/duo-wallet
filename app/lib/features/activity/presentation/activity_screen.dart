import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/db/app_database.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/money/money.dart';
import '../../../theme.dart';
import '../../../router.dart';

class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});

  IconData _iconForEvent(String eventType) => switch (eventType) {
        'expense_added' => Icons.receipt_long_outlined,
        'settlement_proposed' => Icons.send_outlined,
        'settlement_confirmed' => Icons.check_circle_outline_rounded,
        'goal_milestone' => Icons.flag_outlined,
        'contribution_added' => Icons.account_balance_outlined,
        _ => Icons.notifications_none_outlined,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(dbTickProvider);
    final db = ref.watch(appDatabaseProvider);
    final hideAmounts = ref.watch(hideAmountsProvider);
    final l10n = AppLocalizations.of(context);
    final localeStr = l10n.locale.languageCode;

    final sharedEventTypes = {
      'expense_added',
      'settlement_proposed',
      'settlement_confirmed',
      'goal_milestone',
      'contribution_added',
    };
    final activities = db.activities
        .where((a) => sharedEventTypes.contains(a.eventType))
        .toList();

    final duo = context.duo;
    return Scaffold(
      appBar: AppBar(
          leading: IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: const Icon(Icons.arrow_back),
              onPressed: () => AppShell.goBackOrHome(context)),
          title: Text(l10n.activity)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          DuoCard(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                DuoIconBox(Icons.lock_outline, color: duo.info, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.t(
                      'Only shared events appear here (Together expenses, settlements, shared goals, and common-account contributions). Private actions never generate activity entries.',
                      'Itt csak a közös események jelennek meg (Közös kiadások, elszámolások, közös célok és befizetések). A privát műveletek nem kerülnek a hírfolyamba.',
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          if (activities.isEmpty)
            DuoCard(
              padding: const EdgeInsets.all(24),
              margin: EdgeInsets.zero,
              child: Text(
                l10n.t(
                  'No shared activity yet.',
                  'Még nincs közös aktivitás.',
                ),
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: duo.muted),
              ),
            )
          else
            DuoCard(
              padding: EdgeInsets.zero,
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < activities.length; i++) ...[
                    if (i > 0) const Divider(indent: 68),
                    DuoMoneyRow(
                      leading: MerchantAvatar(
                        name: activities[i].eventType,
                        icon: _iconForEvent(activities[i].eventType),
                        customColor:
                            activities[i].eventType == 'settlement_confirmed'
                                ? duo.positive
                                : duo.info,
                        size: 40,
                      ),
                      title: activityDisplaySummary(activities[i],
                          locale: localeStr, hideAmounts: hideAmounts),
                      subtitle: Text(DateFormat.yMMMd(localeStr)
                          .add_Hm()
                          .format(activities[i].createdAt)),
                      amount: activities[i].amountMinor != null
                          ? Money(activities[i].amountMinor!,
                                  activities[i].currency)
                              .format(
                                  locale: localeStr, hideAmounts: hideAmounts)
                          : null,
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
