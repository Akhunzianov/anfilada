import '../../design/game_symbols.dart';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../design/tokens.dart';
import '../../core/providers.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../pixel_trial/pixel_art.dart';
import 'game_controller.dart';

class AdventureGamePanel extends ConsumerWidget {
  const AdventureGamePanel(
      {this.compact = false, this.useProfile = false, super.key});
  final bool compact, useProfile;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogue = ref.watch(adventureCatalogueProvider);
    if (catalogue.tasks.isEmpty) return const SizedBox();
    final game = ref.watch(adventureGameProvider);
    final status = ref.watch(adventureStatusProvider);
    final l10n = AppL10n.of(context);
    final profile = useProfile ? ref.watch(profileProvider).valueOrNull : null;
    final xp = profile?.xp ?? game.xp;
    final coins = profile?.coins ?? game.coins;
    final level = xp ~/ 100 + 1;
    final unlocks = catalogue.items
        .where((item) => (item['level'] as int? ?? 1) > level)
        .toList()
      ..sort((a, b) => (a['level']! as int).compareTo(b['level']! as int));
    final locale = ref.watch(localeProvider);
    return AppCard(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(spacing: AppSpacing.md, runSpacing: AppSpacing.sm, children: [
        Text('${l10n.expLevel} $level',
            style: Theme.of(context).textTheme.titleMedium),
        GameStat(icon: Icons.star_rounded, amount: '$xp', label: l10n.commonXp),
        GameStat(
            icon: Icons.monetization_on_rounded,
            amount: '$coins',
            label: l10n.commonCoins),
        GameStat(
            key: const ValueKey('streak-counter'),
            icon: Icons.local_fire_department_rounded,
            amount: '${status.streak}',
            label: l10n.expStreak),
      ]),
      const SizedBox(height: AppSpacing.sm),
      LinearProgressIndicator(value: xp % 100 / 100),
      if (useProfile && (kUseStubApi || ref.watch(sessionProvider) == null))
        Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(l10n.expGuestProgress,
                style: Theme.of(context).textTheme.bodySmall)),
      if (game.pending.isNotEmpty)
        Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(l10n.expPending)),
      if (game.failed)
        TextButton.icon(
            onPressed: game.syncing
                ? null
                : () => ref.read(adventureGameProvider.notifier).sync(),
            icon: const Icon(Icons.sync),
            label: Text(l10n.expSyncRetry)),
      if (!compact) ...[
        const SizedBox(height: AppSpacing.md),
        const _GoalProgress(key: ValueKey('daily-goal-summary'), kind: 'daily'),
        const SizedBox(height: AppSpacing.sm),
        ExpansionTile(
            key: const ValueKey('reward-progress-details'),
            tilePadding: EdgeInsets.zero,
            childrenPadding: EdgeInsets.zero,
            title: Text(l10n.expProgressDetails),
            children: [
              Text(l10n.expXpPurpose),
              if (unlocks.isNotEmpty)
                Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Text(
                        '${l10n.expNextUnlock}: ${catalogue.text(unlocks.first['name'], locale)} · ${l10n.expLevel} ${unlocks.first['level']}',
                        style: Theme.of(context).textTheme.bodySmall)),
              const SizedBox(height: AppSpacing.md),
              Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(l10n.expChallenges,
                      style: Theme.of(context).textTheme.titleMedium)),
              for (final kind
                  in catalogue.goals.keys.where((kind) => kind != 'daily'))
                Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                    child: _GoalProgress(kind: kind, showReward: true)),
              Text(l10n.expNoPressure,
                  style: Theme.of(context).textTheme.bodySmall),
            ]),
      ],
    ]));
  }
}

class _GoalProgress extends ConsumerWidget {
  const _GoalProgress({required this.kind, this.showReward = false, super.key});
  final String kind;
  final bool showReward;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final catalogue = ref.watch(adventureCatalogueProvider);
    final status = ref.watch(adventureStatusProvider);
    final goal = catalogue.goals[kind]!;
    final progress = math.min(status.progress(kind), goal);
    final label = switch (kind) {
      'weekly' => l10n.expWeekly,
      'monthly' => l10n.expMonthly,
      'active-days' => l10n.activeMilestonesTitle,
      _ => l10n.expDaily,
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            Text(label, style: Theme.of(context).textTheme.titleSmall),
            Text('$progress / $goal'),
          ]),
      const SizedBox(height: AppSpacing.sm),
      LinearProgressIndicator(
          value: progress / goal, semanticsLabel: '$label: $progress / $goal'),
      if (showReward) ...[
        const SizedBox(height: AppSpacing.sm),
        GameReward(
            xp: catalogue.reward(kind)['xp']!,
            coins: catalogue.reward(kind)['coins']!,
            xpLabel: l10n.commonXp,
            coinsLabel: l10n.commonCoins),
      ],
    ]);
  }
}

Map<String, String> badgeLabels(AppL10n l10n) => {
      'first': l10n.expBadgeFirst,
      'explorer': l10n.expBadgeExplorer,
      'rival': l10n.expBadgeRival,
      'curator': l10n.expBadgeCurator,
      'collector': l10n.expBadgeCollector,
      'regular': l10n.expBadgeRegular
    };

class GameBadgesContent extends ConsumerWidget {
  const GameBadgesContent({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(adventureStatusProvider);
    final l10n = AppL10n.of(context);
    final labels = badgeLabels(l10n);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l10n.expBadges, style: Theme.of(context).textTheme.titleMedium),
      for (final entry in labels.entries)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: status.badges.contains(entry.key)
              ? const GameIcon(Icons.emoji_events_rounded)
              : Icon(Icons.lock_outline,
                  color: Theme.of(context).colorScheme.outline),
          title: Text(entry.value),
          trailing: status.badges.contains(entry.key)
              ? const Icon(Icons.check, color: AppColors.palaceGreen)
              : null,
        ),
    ]);
  }
}

class AdventureRewardNotice extends ConsumerWidget {
  const AdventureRewardNotice({required this.taskId, super.key});
  final String taskId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final game = ref.watch(adventureGameProvider);
    final receipt = ref.read(adventureGameProvider.notifier).lastReceipt;
    final reward = receipt?.taskId == taskId
        ? {'xp': receipt!.xp, 'coins': receipt.coins}
        : {'xp': 0, 'coins': 0};
    return AppCard(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        PixelVasily(
            size: 64,
            motion: receipt?.taskId == taskId &&
                    (receipt!.collections.isNotEmpty ||
                        ref
                                .read(adventureCatalogueProvider)
                                .task(taskId)?['kind'] ==
                            'deduction')
                ? VasilyMotion.presenting
                : VasilyMotion.celebration,
            skin: ref.watch(cachedVasilySkinProvider),
            loop: false),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
            child: Text(
                reward['xp'] == 0 && reward['coins'] == 0
                    ? l10n.expReplay
                    : l10n.expReward,
                style: Theme.of(context).textTheme.titleMedium)),
      ]),
      const SizedBox(height: AppSpacing.sm),
      GameReward(
          key: const ValueKey('task-reward'),
          xp: reward['xp']!,
          coins: reward['coins']!,
          xpLabel: l10n.commonXp,
          coinsLabel: l10n.commonCoins),
      if (receipt?.taskId == taskId &&
          (receipt!.discoveries.isNotEmpty ||
              receipt.collections.isNotEmpty ||
              receipt.badges.isNotEmpty ||
              receipt.challenges.isNotEmpty))
        ExpansionTile(
            key: const ValueKey('task-reward-details'),
            tilePadding: EdgeInsets.zero,
            title: Text(l10n.expRewardDetails),
            children: [
              for (final id in receipt.discoveries)
                Text(
                    '${l10n.notebookNewEntry}: ${ref.read(adventureCatalogueProvider).text(ref.read(adventureCatalogueProvider).discoveries.firstWhere((item) => item['id'] == id)['title'], ref.watch(localeProvider))}',
                    style: Theme.of(context).textTheme.bodySmall),
              for (final id in receipt.collections)
                Text(
                    '${l10n.notebookCollectionComplete}: ${ref.read(adventureCatalogueProvider).text(ref.read(adventureCatalogueProvider).collections.firstWhere((item) => item['id'] == id)['title'], ref.watch(localeProvider))}',
                    style: Theme.of(context).textTheme.bodySmall),
              for (final badge in receipt.badges)
                Row(children: [
                  const GameIcon(Icons.emoji_events_rounded),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                      child: Text(badgeLabels(l10n)[badge]!,
                          style: Theme.of(context).textTheme.bodySmall))
                ]),
              for (final challenge in receipt.challenges)
                Text(
                    '✓ ${switch (challenge) {
                      'weekly' => l10n.expWeekly,
                      'monthly' => l10n.expMonthly,
                      'active-days' => l10n.activeMilestonesTitle,
                      _ => l10n.expDaily
                    }} · ${l10n.expChallenges}',
                    style: Theme.of(context).textTheme.bodySmall),
            ]),
      if (game.pending.any((event) => event['task_id'] == taskId))
        Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(l10n.expPending,
                style: Theme.of(context).textTheme.bodySmall)),
    ]));
  }
}
