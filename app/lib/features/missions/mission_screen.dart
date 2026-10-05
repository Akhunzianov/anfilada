import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import 'mission_models.dart';
import 'mission_memory.dart';
import 'mission_providers.dart';
import 'mission_tasks.dart';

IconData missionSymbol(String symbol) => switch (symbol) {
      'glove' => Icons.back_hand_outlined,
      'glasses' => Icons.visibility_outlined,
      'moon' => Icons.nightlight_round,
      'paw' => Icons.pets,
      'star' => Icons.star_outline,
      _ => Icons.music_note,
    };

class MissionEntry extends StatelessWidget {
  const MissionEntry({super.key});
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return GradientHeader(
        onTap: () => context.push('/missions'),
        child: Row(children: [
          const Icon(Icons.travel_explore,
              color: AppColors.goldLight, size: AppSpacing.xl),
          const SizedBox(width: AppSpacing.md),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(l10n.activityMissions,
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(color: AppColors.card)),
                const SizedBox(height: AppSpacing.sm),
                Text(l10n.activityMissionTeaser),
              ])),
          const Icon(Icons.arrow_forward, color: AppColors.goldLight),
        ]));
  }
}

class MissionsScreen extends ConsumerWidget {
  const MissionsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final missions = ref.watch(missionsProvider);
    return Scaffold(
        appBar: AppBar(
            leading: BackButton(onPressed: () => context.go('/home')),
            title: Text(l10n.activityMissions)),
        body: MissionPage(children: [
          const GradientHeader(
              child: Row(children: [
            VasilyAvatar(skin: 'vasily.default', size: AppSpacing.xl * 2),
            SizedBox(width: AppSpacing.md),
            Icon(Icons.travel_explore,
                size: AppSpacing.xl * 2, color: AppColors.goldLight)
          ])),
          Text(l10n.activityMissionFiction,
              style: Theme.of(context).textTheme.bodySmall),
          if (missions.isEmpty) AppEmptyState(message: l10n.questsEmpty),
          for (final mission in missions) _MissionCard(mission: mission),
          Text(l10n.activityMissionAlbum,
              style: Theme.of(context).textTheme.titleLarge),
          for (final mission in missions) _AlbumPage(mission: mission),
        ]));
  }
}

class _MissionCard extends ConsumerWidget {
  const _MissionCard({required this.mission});
  final Mission mission;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final progress = ref.watch(missionProgressProvider(mission.id));
    return AppCard(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(mission.title, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: AppSpacing.md),
      Text(mission.intro),
      const SizedBox(height: AppSpacing.md),
      progress.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => AppEmptyState(
              message: l10n.activityMissionLoadFailed,
              retryLabel: l10n.commonRetry,
              onRetry: () =>
                  ref.invalidate(missionProgressProvider(mission.id))),
          data: (p) =>
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(l10n.activityMissionProgress(
                    p.completed ? 3 : p.step + (p.found ? 1 : 0))),
                const SizedBox(height: AppSpacing.sm),
                FilledButton.icon(
                    onPressed: () => context.push(p.completed
                        ? '/mission/${mission.id}/album'
                        : '/mission/${mission.id}'),
                    icon: Icon(p.completed ? Icons.auto_stories : Icons.search),
                    label: Text(p.completed
                        ? l10n.activityMissionAlbum
                        : p.step > 0 || p.found
                            ? l10n.activityMissionResume
                            : l10n.activityMissionStart)),
                if (p.completed)
                  MissionReplayButton(
                      id: mission.id,
                      onRestart: () {
                        if (context.mounted) {
                          context.go('/mission/${mission.id}');
                        }
                      }),
              ])),
    ]));
  }
}

class _AlbumPage extends ConsumerWidget {
  const _AlbumPage({required this.mission});
  final Mission mission;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final unlocked = ref
            .watch(missionProgressProvider(mission.id))
            .valueOrNull
            ?.trophyUnlocked ??
        false;
    return AppCard(
        onTap: unlocked
            ? () => context.push('/mission/${mission.id}/album')
            : null,
        child: Row(children: [
          Icon(unlocked ? Icons.workspace_premium : Icons.lock_outline,
              color: unlocked ? AppColors.palaceGold : AppColors.muted,
              size: AppSpacing.xl * 2),
          const SizedBox(width: AppSpacing.md),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(mission.trophy,
                    style: Theme.of(context).textTheme.titleMedium),
                Text(unlocked ? mission.title : l10n.activityMissionLocked)
              ])),
        ]));
  }
}

class MissionScreen extends ConsumerWidget {
  const MissionScreen({required this.id, this.showAlbum = false, super.key});
  final String id;
  final bool showAlbum;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final matches = ref.watch(missionsProvider).where((m) => m.id == id);
    if (matches.isEmpty) {
      return Scaffold(
          appBar: AppBar(), body: AppEmptyState(message: l10n.questsEmpty));
    }
    final mission = matches.first;
    final progress = ref.watch(missionProgressProvider(id));
    return Scaffold(
        appBar: AppBar(
            leading: BackButton(onPressed: () => context.go('/missions')),
            title: Text(mission.title)),
        body: progress.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => AppEmptyState(
              message: l10n.activityMissionLoadFailed,
              retryLabel: l10n.commonRetry,
              onRetry: () => ref.invalidate(missionProgressProvider(id))),
          data: (p) => showAlbum && !p.trophyUnlocked
              ? AppEmptyState(message: l10n.activityMissionLocked)
              : p.completed || showAlbum
                  ? _MissionEnding(
                      mission: mission,
                      onRestart: () {
                        if (context.mounted) context.go('/mission/$id');
                      })
                  : p.step >= mission.steps.length
                      ? MissionLock(mission: mission)
                      : _MissionStage(
                          key: ValueKey(
                              '${ref.watch(missionOwnerProvider)}-$id-${p.step}'),
                          mission: mission,
                          progress: p),
        ));
  }
}

class _MissionStage extends ConsumerStatefulWidget {
  const _MissionStage(
      {required this.mission, required this.progress, super.key});
  final Mission mission;
  final MissionProgress progress;
  @override
  ConsumerState<_MissionStage> createState() => _MissionStageState();
}

class _MissionStageState extends ConsumerState<_MissionStage> {
  bool hint = false;
  bool museum = false;
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final mission = widget.mission;
    final p = widget.progress;
    final step = mission.steps[p.step];
    final controller = ref.read(missionProgressProvider(mission.id).notifier);
    return MissionPage(children: [
      MissionNotebook(mission: mission, count: p.step + (p.found ? 1 : 0)),
      Text(l10n.activityMissionStep(p.step + 1),
          style: Theme.of(context).textTheme.labelLarge),
      Text(step.title, style: Theme.of(context).textTheme.headlineMedium),
      Text(l10n.activityMissionFiction,
          style: Theme.of(context).textTheme.bodySmall),
      SegmentedButton<bool>(segments: [
        ButtonSegment(
            value: false,
            icon: const Icon(Icons.home_outlined),
            label: Text(l10n.activityMissionHome)),
        ButtonSegment(
            value: true,
            icon: const Icon(Icons.museum_outlined),
            label: Text(l10n.activityMissionMuseum))
      ], selected: {
        museum
      }, onSelectionChanged: (v) => setState(() => museum = v.first)),
      Text(
          museum
              ? l10n.activityMissionMuseumHelp
              : l10n.activityMissionHomeHelp,
          style: Theme.of(context).textTheme.bodySmall),
      if (museum && step.hall != null) ...[
        Text(l10n.questsHallSection(step.hall!.number, step.hall!.title),
            style: Theme.of(context).textTheme.titleMedium),
        if (!step.hall!.verified)
          Text(l10n.commonUnverifiedContent,
              style: Theme.of(context).textTheme.bodySmall),
      ],
      GradientHeader(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const VasilyAvatar(
            skin: 'vasily.default', size: AppSpacing.xl + AppSpacing.md),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: Text(p.found ? step.discovery : step.prompt))
      ])),
      if (ref.watch(missionWriteErrorProvider(mission.id)))
        Text(l10n.activityMissionSaveFailed,
            style: const TextStyle(color: AppColors.danger))
      else
        const SizedBox.shrink(),
      if (p.found) ...[
        if (!(step.hall?.verified ?? false))
          Text(l10n.commonUnverifiedContent,
              style: Theme.of(context).textTheme.bodySmall),
        Row(children: [
          const Icon(Icons.check_circle, color: AppColors.success),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(l10n.activityMissionFound))
        ]),
        PictureBanner(
            picture: step.quest.picture!,
            height: AppSpacing.xl * 8,
            borderRadius: AppRadius.all),
        FilledButton(
            onPressed: controller.next,
            child: Text(p.step == 2
                ? l10n.activityMissionLock
                : l10n.activityMissionNext)),
      ] else ...[
        switch (step.kind) {
          MissionKind.spot =>
            MissionSpot(step: step, onSolved: controller.discover),
          MissionKind.restore =>
            MissionRestore(step: step, onSolved: controller.discover),
          MissionKind.observe =>
            MissionObserve(step: step, onSolved: controller.discover),
          MissionKind.memory =>
            MissionMemory(step: step, onSolved: controller.discover),
        },
        TextButton.icon(
            onPressed: () => setState(() => hint = !hint),
            icon: const Icon(Icons.lightbulb_outline),
            label: Text(l10n.activityMissionHint)),
        if (hint) AppCard(child: Text(step.hint)),
      ],
    ]);
  }
}

class MissionPage extends StatelessWidget {
  const MissionPage({required this.children, super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child:
              ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [
            for (final child in children) ...[
              child,
              const SizedBox(height: AppSpacing.md)
            ]
          ])));
}

class MissionNotebook extends StatelessWidget {
  const MissionNotebook(
      {required this.mission, required this.count, super.key});
  final Mission mission;
  final int count;
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return AppCard(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l10n.activityMissionNotebook,
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: AppSpacing.sm),
      Row(children: [
        for (final (i, step) in mission.steps.indexed)
          Expanded(
              child: Column(children: [
            Icon(i < count ? missionSymbol(step.symbol) : Icons.lock_outline,
                color: i < count ? AppColors.palaceGold : AppColors.muted),
            Text(i < count ? step.label : '${i + 1}',
                textAlign: TextAlign.center)
          ]))
      ]),
      const SizedBox(height: AppSpacing.sm),
      LinearProgressIndicator(value: count / mission.steps.length),
    ]));
  }
}

class _MissionEnding extends StatelessWidget {
  const _MissionEnding({required this.mission, required this.onRestart});
  final Mission mission;
  final VoidCallback onRestart;
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return MissionPage(children: [
      GradientHeader(
          child: Column(children: [
        const Icon(Icons.workspace_premium,
            color: AppColors.goldLight, size: AppSpacing.xl * 3),
        const SizedBox(height: AppSpacing.md),
        Text(mission.trophy,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(color: AppColors.card)),
        const SizedBox(height: AppSpacing.md),
        Text(mission.ending)
      ])),
      MissionNotebook(mission: mission, count: 3),
      MissionReplayButton(id: mission.id, onRestart: onRestart),
      if (mission.steps.any((step) => !(step.hall?.verified ?? false)))
        Text(l10n.commonUnverifiedContent,
            style: Theme.of(context).textTheme.bodySmall),
      for (final step in mission.steps)
        PictureBanner(
            picture: step.quest.picture!,
            height: AppSpacing.xl * 6,
            borderRadius: AppRadius.all),
      FilledButton.icon(
          onPressed: () => context.go('/missions'),
          icon: const Icon(Icons.auto_stories),
          label: Text(l10n.activityMissionAlbum)),
    ]);
  }
}

class MissionReplayButton extends ConsumerWidget {
  const MissionReplayButton(
      {required this.id, required this.onRestart, super.key});
  final String id;
  final VoidCallback onRestart;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final progress = ref.watch(missionProgressProvider(id));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      OutlinedButton.icon(
          onPressed: progress.isLoading
              ? null
              : () async {
                  if (await ref
                      .read(missionProgressProvider(id).notifier)
                      .restart()) {
                    onRestart();
                  }
                },
          icon: const Icon(Icons.replay),
          label: Text(l10n.activityMissionReplay)),
      Text(l10n.activityMissionReplayHelp,
          style: Theme.of(context).textTheme.bodySmall),
      if (ref.watch(missionWriteErrorProvider(id)))
        Text(l10n.activityMissionSaveFailed,
            style: const TextStyle(color: AppColors.danger)),
    ]);
  }
}
