import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../design/game_symbols.dart';
import '../../l10n/app_localizations.dart';
import 'game_controller.dart';
import 'game_model.dart';

class ActivityCalendar extends ConsumerWidget {
  const ActivityCalendar({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogue = ref.watch(adventureCatalogueProvider);
    if (catalogue.activeDayMilestones.isEmpty) return const SizedBox.shrink();
    final status = ref.watch(activityCalendarProvider);
    final l10n = AppL10n.of(context);
    final daily = catalogue.reward('daily');
    return AppCard(
        key: const ValueKey('active-calendar'),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l10n.activeCalendarTitle,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.activeCalendarHint),
          const SizedBox(height: AppSpacing.md),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final day in status.week)
              Expanded(child: _Day(day: day, status: status)),
          ]),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.expDaily, style: Theme.of(context).textTheme.titleMedium),
          Text(status.todayConfirmed
              ? l10n.activeTodayDone
              : status.todayPending
                  ? l10n.expPending
                  : l10n.activeTodayTask),
          GameReward(
              xp: daily['xp']!,
              coins: daily['coins']!,
              xpLabel: l10n.commonXp,
              coinsLabel: l10n.commonCoins),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.activeDayCount(status.days.length)),
          for (final milestone in catalogue.activeDayMilestones)
            _Milestone(
                days: milestone['days']! as int,
                xp: milestone['xp']! as int,
                coins: milestone['coins']! as int,
                status: status),
          Text(l10n.activeNoReset,
              style: Theme.of(context).textTheme.bodySmall),
        ]));
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.day, required this.status});
  final DateTime day;
  final ActivityCalendarStatus status;
  @override
  Widget build(BuildContext context) {
    final key = status.dayKey(day);
    final done = status.confirmedDays.contains(key);
    final pending = status.pendingDays.contains(key) && !done;
    final l10n = AppL10n.of(context);
    final colors = Theme.of(context).colorScheme;
    return Semantics(
        label:
            '${MaterialLocalizations.of(context).formatShortDate(day)}: ${done ? l10n.activeTodayDone : pending ? l10n.expPending : l10n.activeDayEmpty}',
        child: Container(
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
                color: done ? colors.primaryContainer : colors.surface,
                border: Border.all(
                    color: status.dayKey(status.today) == key
                        ? colors.primary
                        : colors.outlineVariant)),
            child: Column(children: [
              Text(
                  MaterialLocalizations.of(context)
                      .narrowWeekdays[day.weekday % 7],
                  style: Theme.of(context).textTheme.bodySmall),
              Text('${day.day}', style: Theme.of(context).textTheme.bodySmall),
              Icon(
                  done
                      ? Icons.check
                      : pending
                          ? Icons.hourglass_empty
                          : Icons.remove,
                  color: done ? colors.primary : colors.outline),
            ])));
  }
}

class _Milestone extends StatelessWidget {
  const _Milestone(
      {required this.days,
      required this.xp,
      required this.coins,
      required this.status});
  final int days, xp, coins;
  final ActivityCalendarStatus status;
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final awarded = status.rewardedDays.contains(days);
    return Padding(
        key: ValueKey('active-milestone-$days'),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l10n.activeDayMilestone(days),
              style: Theme.of(context).textTheme.titleMedium),
          Text(awarded
              ? l10n.activeRewardReceived
              : status.pendingMilestone(days)
                  ? l10n.expPending
                  : l10n.activeDaysRemaining(
                      math.max(0, days - status.days.length))),
          LinearProgressIndicator(
              value: math.min(1, status.days.length / days)),
          GameReward(
              xp: xp,
              coins: coins,
              xpLabel: l10n.commonXp,
              coinsLabel: l10n.commonCoins),
        ]));
  }
}
