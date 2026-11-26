import '../../design/game_symbols.dart';
import '../../design/companion_interaction.dart';
import '../expeditions/notebook.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../core/models.dart';
import '../../core/progress_sync.dart';
import '../../design/tokens.dart';
import '../../design/theme_switch.dart';
import '../../design/widgets.dart';
import '../../design/story_widgets.dart';
import '../../l10n/app_localizations.dart';
import 'name_dialog.dart';
import 'account_actions.dart';
import 'optional_activities.dart';
import '../expeditions/game_controller.dart';
import '../expeditions/game_widgets.dart';
import '../expeditions/activity_calendar.dart';
import '../missions/mission_providers.dart';
import '../quests/photo_controller.dart';
import '../story/application/story_progress.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    ref.watch(storyRestSyncProvider);
    ref.watch(adventureProfileSyncProvider);
    final profile = ref.watch(profileProvider);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpacing.xs,
        leadingWidth: 48,
        title: Text(l10n.profileTitle),
        actionsPadding: const EdgeInsets.only(right: AppSpacing.sm),
        actions: const [AppThemeSwitch()],
        leading: BackButton(onPressed: () => context.go('/rest')),
      ),
      body: Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: StoryLayout.maxWidth),
              child: profile.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => ListView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    AppEmptyState(
                        message: l10n.commonOffline,
                        retryLabel: l10n.commonRetry,
                        onRetry: () => ref.invalidate(profileProvider)),
                    AppCard(
                        child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.auto_stories_outlined),
                            title: Text(l10n.notebookTitle),
                            subtitle: Text(
                                '${ref.watch(notebookEntriesProvider).length} / ${ref.watch(adventureCatalogueProvider).discoveries.length}'),
                            onTap: () => context.go('/notebook'))),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                        child: ListTile(
                            leading: const Icon(Icons.home_outlined),
                            title: Text(l10n.roomTitle),
                            subtitle: Text(l10n.roomLink),
                            onTap: () => context.go('/room'))),
                    const SizedBox(height: AppSpacing.md),
                    const AdventureGamePanel(useProfile: true),
                    const ActivityCalendar(),
                    const SizedBox(height: AppSpacing.md),
                    const _AchievementsCard(),
                    const AppCard(child: OptionalActivities()),
                    if (!kUseStubApi) const _ProgressSyncCard(),
                  ],
                ),
                data: (data) => _ProfileDashboard(data: data),
              ))),
    );
  }
}

class _ProfileDashboard extends ConsumerWidget {
  const _ProfileDashboard({required this.data});
  final Profile data;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final details =
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppCard(
          child: ListTile(
              leading: const Icon(Icons.assignment_outlined),
              title: Text(l10n.orgTitle),
              subtitle: Text(l10n.orgProfileLink),
              onTap: () => context.go('/organizer'))),
      const SizedBox(height: AppSpacing.md),
      AppCard(
          child: ListTile(
              leading: const Icon(Icons.auto_stories_outlined),
              title: Text(l10n.notebookTitle),
              subtitle: Text(
                  '${ref.watch(notebookEntriesProvider).length} / ${ref.watch(adventureCatalogueProvider).discoveries.length}'),
              onTap: () => context.go('/notebook'))),
      const SizedBox(height: AppSpacing.md),
      AppCard(
          child: ListTile(
              leading: const Icon(Icons.home_outlined),
              title: Text(l10n.roomTitle),
              subtitle: Text(l10n.roomLink),
              onTap: () => context.go('/room'))),
      const SizedBox(height: AppSpacing.md),
      const ActivityCalendar(),
      const SizedBox(height: AppSpacing.md),
      const _AchievementsCard(),
      const SizedBox(height: AppSpacing.md),
      const _LanguageCard(),
      const SyncIssuesCard(),
      const SizedBox(height: AppSpacing.md),
      const AppCard(child: OptionalActivities()),
      if (!kUseStubApi && ref.watch(sessionProvider) != null)
        const _ProgressSyncCard(),
      if (!kUseStubApi && ref.watch(sessionProvider) == null) ...[
        const SizedBox(height: AppSpacing.md),
        Text(l10n.storyGuestInfo),
        TextButton(
            onPressed: () => context.push('/login'),
            child: Text(l10n.authSignIn)),
      ],
      if (!kUseStubApi && ref.watch(sessionProvider) != null)
        const AccountActions(),
    ]);
    return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: constraints.maxWidth >= StoryLayout.breakpoint
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                          SizedBox(
                              width: 420, child: _CompanionProfile(data: data)),
                          const SizedBox(width: AppSpacing.xl),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                const AdventureGamePanel(useProfile: true),
                                const SizedBox(height: AppSpacing.md),
                                details,
                              ]))
                        ])
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                          const AdventureGamePanel(useProfile: true),
                          const SizedBox(height: AppSpacing.lg),
                          _CompanionProfile(data: data),
                          const SizedBox(height: AppSpacing.lg),
                          details
                        ]),
            ));
  }
}

class _CompanionProfile extends ConsumerWidget {
  const _CompanionProfile({required this.data});
  final Profile data;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    return Material(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
            side: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant, width: 2)),
        child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Expanded(
                        child: Text(
                            data.displayName.isEmpty
                                ? l10n.profileNamePrompt
                                : data.displayName,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                    color:
                                        Theme.of(context).colorScheme.onSurface,
                                    fontWeight: FontWeight.w800))),
                    IconButton(
                        tooltip: l10n.profileEditName,
                        color: Theme.of(context).colorScheme.primary,
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => askForDisplayName(context, ref,
                            initial: data.displayName)),
                  ]),
                  const SizedBox(height: AppSpacing.sm),
                  InteractiveVasily(
                      size: MediaQuery.sizeOf(context).width < 600
                          ? 192
                          : StoryLayout.compactArtHeight,
                      skin: data.equippedSkin,
                      label: l10n.pixelVasily,
                      hint: l10n.pixelVasilyPetHint,
                      reactions: [
                        l10n.pixelVasilyWave,
                        l10n.pixelVasilyPurr,
                        l10n.pixelVasilyWink,
                      ]),
                  if (data.equippedSkin != 'vasily.default')
                    Text(
                        '${l10n.vasilyOutfit}: ${ref.watch(adventureCatalogueProvider).text(ref.watch(adventureCatalogueProvider).items.where((item) => item['slug'] == data.equippedSkin).firstOrNull?['name'], ref.watch(localeProvider))}',
                        textAlign: TextAlign.center),
                  const SizedBox(height: AppSpacing.sm),
                  Text(l10n.profileCompanion,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary)),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton.icon(
                      onPressed: () => context.push('/shop'),
                      style: FilledButton.styleFrom(
                          backgroundColor:
                              Theme.of(context).colorScheme.primary,
                          foregroundColor:
                              Theme.of(context).colorScheme.onPrimary),
                      icon: const Icon(Icons.checkroom_rounded),
                      label: Text(l10n.shopTitle)),
                  const SizedBox(height: AppSpacing.lg),
                  Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        _PassportStat(
                            icon: Icons.meeting_room_rounded,
                            value: data.hallsVisited,
                            label: l10n.profileHallsVisited),
                      ]),
                ])));
  }
}

class _PassportStat extends StatelessWidget {
  const _PassportStat(
      {required this.icon, required this.value, required this.label});
  final IconData icon;
  final int value;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.all(AppSpacing.sm + 4),
      decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: AppRadius.button),
      child: DefaultTextStyle.merge(
          style: Theme.of(context).textTheme.labelLarge,
          child: GameStat(icon: icon, amount: '$value', label: label)));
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
    final badges = ref.watch(adventureStatusProvider).badges.length;
    final earned = badges +
        (visited > 0 ? 1 : 0) +
        (photos.isNotEmpty ? 1 : 0) +
        (trophies.valueOrNull?.length ?? 0);
    final total = badgeLabels(l10n).length + 2 + missions.length;
    return AppCard(
        child: ExpansionTile(
      key: const ValueKey('profile-achievement-details'),
      tilePadding: EdgeInsets.zero,
      subtitle: Text('$earned / $total'),
      title: Text(l10n.profileAchievements,
          style: Theme.of(context).textTheme.titleLarge),
      children: [
        const GameBadgesContent(),
        ListTile(
          leading: visited > 0
              ? const GameIcon(Icons.emoji_events_rounded)
              : const Icon(Icons.lock_outline, color: AppColors.muted),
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
                leading: unlocked.contains(mission.id)
                    ? const GameIcon(Icons.emoji_events_rounded)
                    : const Icon(Icons.lock_outline, color: AppColors.muted),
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
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(l10n.profileLanguage,
          style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: AppSpacing.sm),
      Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
        for (final language in ['ru', 'en'])
          ChoiceChip(
              label: Text(language == 'ru'
                  ? l10n.profileLanguageRu
                  : l10n.profileLanguageEn),
              selected: locale == language,
              showCheckmark: false,
              onSelected: (_) => ref.read(setLocaleProvider)(language)),
      ]),
    ]));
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
