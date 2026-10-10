import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../core/progress_sync.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import 'name_dialog.dart';
import '../missions/mission_providers.dart';
import '../quests/photo_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final profile = ref.watch(profileProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            AppEmptyState(
                message: l10n.commonOffline,
                retryLabel: l10n.commonRetry,
                onRetry: () => ref.invalidate(profileProvider)),
            const _AchievementsCard(),
            if (!kUseStubApi) const _ProgressSyncCard(),
          ],
        ),
        data: (data) => ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            GradientHeader(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppGradients.gilded,
                      boxShadow: AppShadows.card,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.surface,
                      ),
                      child: VasilyAvatar(skin: data.equippedSkin, size: 64),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          data.displayName.isEmpty
                              ? l10n.profileNamePrompt
                              : data.displayName,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(color: AppColors.card),
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.profileEditName,
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => askForDisplayName(context, ref,
                            initial: data.displayName),
                      ),
                    ],
                  ),
                  Text(
                    l10n.profileCompanion,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: AppColors.goldLight),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: StatTile(
                      icon: Icons.star_rounded,
                      value: '${data.xp}',
                      label: l10n.commonXp,
                      color: AppColors.palaceGold,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: StatTile(
                      icon: Icons.monetization_on_outlined,
                      value: '${data.coins}',
                      label: l10n.commonCoins,
                      color: AppColors.palaceGold,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: StatTile(
                      icon: Icons.meeting_room_outlined,
                      value: '${data.hallsVisited}',
                      label: l10n.profileHallsVisited,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: () => context.push('/shop'),
              icon: const Icon(Icons.checkroom),
              label: Text(l10n.shopTitle),
            ),
            const SizedBox(height: AppSpacing.md),
            const _LanguageCard(),
            const SizedBox(height: AppSpacing.md),
            const _AchievementsCard(),
            if (!kUseStubApi) const _ProgressSyncCard(),
            if (!kUseStubApi) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: () => ref.read(signOutProvider)(),
                icon: const Icon(Icons.logout),
                label: Text(l10n.authSignOut),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AchievementsCard extends ConsumerWidget {
  const _AchievementsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final trophies = ref.watch(missionTrophiesProvider);
    final missions = ref.watch(missionsProvider);
    final visited = ref.watch(profileProvider).valueOrNull?.hallsVisited ?? 0;
    final photos = ref.watch(photoScoresProvider);
    return AppCard(
        child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.profileAchievements,
            style: Theme.of(context).textTheme.titleLarge),
        ListTile(
          leading: Icon(visited > 0 ? Icons.emoji_events : Icons.lock_outline,
              color: visited > 0 ? AppColors.palaceGold : AppColors.muted),
          title: Text(l10n.profileFirstVisit),
          subtitle: Text(visited > 0
              ? l10n.profileAchievementUnlocked
              : l10n.profileFirstVisitHint),
        ),
        ListTile(
          leading: Icon(
              photos.isNotEmpty ? Icons.camera_alt : Icons.lock_outline,
              color:
                  photos.isNotEmpty ? AppColors.palaceGold : AppColors.muted),
          title: Text(l10n.profilePhotoAchievement),
          subtitle: Text(photos.isNotEmpty
              ? l10n.profilePhotoCount(photos.length)
              : l10n.profilePhotoAchievementHint),
        ),
        trophies.when(
          loading: () => const LinearProgressIndicator(),
          error: (_, __) => Text(l10n.profileAchievementsError),
          data: (unlocked) => Column(children: [
            for (final mission in missions)
              ListTile(
                leading: Icon(
                    unlocked.contains(mission.id)
                        ? Icons.emoji_events
                        : Icons.lock_outline,
                    color: unlocked.contains(mission.id)
                        ? AppColors.palaceGold
                        : AppColors.muted),
                title: Text(mission.trophy),
                subtitle: Text(unlocked.contains(mission.id)
                    ? l10n.profileAchievementUnlocked
                    : mission.title),
              ),
          ]),
        ),
      ],
    ));
  }
}

class _LanguageCard extends ConsumerWidget {
  const _LanguageCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final locale = ref.watch(localeProvider);
    return AppCard(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(l10n.profileLanguage),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'ru', label: Text(l10n.profileLanguageRu)),
              ButtonSegment(value: 'en', label: Text(l10n.profileLanguageEn)),
            ],
            selected: {locale},
            showSelectedIcon: false,
            onSelectionChanged: (selection) =>
                ref.read(setLocaleProvider)(selection.first),
          ),
        ],
      ),
    );
  }
}

class _ProgressSyncCard extends ConsumerWidget {
  const _ProgressSyncCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final status = ref.watch(progressSyncProvider);
    ref.watch(progressRevisionProvider);
    final pending = ref.watch(progressJournalProvider).pending.isNotEmpty;
    return AppCard(
        child: Column(children: [
      Text(switch (status) {
        ProgressSyncStatus.synced when !pending => l10n.progressSynced,
        ProgressSyncStatus.offline => l10n.progressOffline,
        ProgressSyncStatus.rejected => l10n.progressRejected,
        _ => l10n.progressSyncHint,
      }),
      FilledButton.icon(
          icon: const Icon(Icons.sync),
          label: Text(l10n.progressSync),
          onPressed: status == ProgressSyncStatus.syncing
              ? null
              : () async {
                  await ref.read(syncOutboxProvider)();
                  await ref.read(progressSyncProvider.notifier).sync();
                  ref.invalidate(profileProvider);
                }),
      if (status == ProgressSyncStatus.syncing) const LinearProgressIndicator(),
    ]));
  }
}
