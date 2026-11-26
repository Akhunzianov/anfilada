import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models.dart';
import '../../core/outbox.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../quests/quest_providers.dart';
import '../quests/photo_controller.dart';
import 'check_in_flow.dart';

/// A course: the hall list with progress, and the check-in entry point.
///
/// This screen is reachable while the user is inside the museum, so it must render from
/// the local copy and must never block on the network. See docs/adr/0002-offline-first.md.
class CourseScreen extends ConsumerWidget {
  const CourseScreen({required this.slug, super.key});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final course = ref.watch(courseViewProvider(slug));

    return Scaffold(
      appBar: AppBar(
        title: Text(course.valueOrNull?.title ?? l10n.commonLoading),
        actions: [
          const _XpChip(),
          IconButton(
            tooltip: l10n.mapOpen,
            icon: const Icon(Icons.map_outlined),
            onPressed: () => context.push('/map'),
          ),
          if (kUseStubApi) const _DemoNetworkSwitch(),
        ],
      ),
      body: course.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => AppEmptyState(
          message: l10n.commonOffline,
          retryLabel: l10n.commonRetry,
          onRetry: () => ref.invalidate(courseProvider(slug)),
        ),
        data: (data) => ListView.builder(
          padding: const EdgeInsets.all(AppSpacing.md),
          itemCount: data.halls.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return Column(children: [
                _CourseHeader(course: data),
                _CourseProgress(course: data)
              ]);
            }
            return _HallTile(
              hall: data.halls[i - 1],
              isLast: i == data.halls.length,
            );
          },
        ),
      ),
    );
  }
}

class _XpChip extends ConsumerWidget {
  const _XpChip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).valueOrNull;
    if (profile == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: CurrencyChip(
        icon: Icons.star_rounded,
        amount: profile.xp,
        label: AppL10n.of(context).commonXp,
      ),
    );
  }
}

/// Demo-only: the stub never touches the network, so turning off the laptop's wifi
/// would prove nothing. This makes the stub refuse to sync instead.
class _DemoNetworkSwitch extends ConsumerWidget {
  const _DemoNetworkSwitch();

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    final l10n = AppL10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final goingOffline = !ref.read(demoOfflineProvider);
    final result = await ref.read(setDemoOfflineProvider)(goingOffline);
    if (goingOffline) return;
    _showSyncResult(messenger, l10n, result);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final offline = ref.watch(demoOfflineProvider);
    return IconButton(
      tooltip: offline ? l10n.visitRestoreSignal : l10n.visitSimulateNoSignal,
      icon: Icon(offline ? Icons.wifi_off : Icons.wifi),
      color: offline ? AppColors.danger : null,
      onPressed: () => _toggle(context, ref),
    );
  }
}

void _showSyncResult(
  ScaffoldMessengerState messenger,
  AppL10n l10n,
  FlushResult result,
) {
  if (result.rejected.isNotEmpty) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(l10n.visitSyncRejected(result.rejected.length)),
      ));
  } else if (result.accepted > 0) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(l10n.visitSynced(result.accepted)),
      ));
  }
}

class _CourseHeader extends StatelessWidget {
  const _CourseHeader({required this.course});

  final Course course;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (course.hasUnverifiedContent) ...[
            UnverifiedContentBanner(message: l10n.commonUnverifiedContent),
            const SizedBox(height: AppSpacing.md),
          ],
          GradientHeader(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.summary,
                  style: text.bodyMedium?.copyWith(color: AppColors.card),
                ),
                const SizedBox(height: AppSpacing.md),
                AppProgressBar(value: course.progress),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.visitHallsVisited(
                      course.visitedCount, course.halls.length),
                  style: text.labelLarge?.copyWith(color: AppColors.goldLight),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HallTile extends ConsumerWidget {
  const _HallTile({required this.hall, required this.isLast});

  final Hall hall;
  final bool isLast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingHallSlugsProvider).contains(hall.slug);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RouteMarker(hall: hall, pending: pending, isLast: isLast),
          const SizedBox(width: AppSpacing.md - 4),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (hall.pictures.isNotEmpty)
                      PictureGallery(pictures: hall.pictures, height: 170),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: _HallDetails(hall: hall, pending: pending),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HallDetails extends ConsumerWidget {
  const _HallDetails({required this.hall, required this.pending});

  final Hall hall;
  final bool pending;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(hall.title, style: text.titleMedium),
        const SizedBox(height: AppSpacing.xs),
        Text(
          hall.blurb,
          style: text.bodySmall?.copyWith(color: AppColors.muted),
        ),
        if (pending) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              const Icon(Icons.cloud_upload_outlined,
                  color: AppColors.muted, size: 16),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  l10n.visitPendingSync,
                  style: text.bodySmall?.copyWith(color: AppColors.muted),
                ),
              ),
            ],
          ),
        ],
        _HallQuestsButton(hall: hall),
        if (!hall.visited) ...[
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              FilledButton(
                onPressed: () =>
                    checkInWithFeedback(context, ref, hall, VisitMode.physical),
                child: Text(l10n.visitCheckIn),
              ),
              OutlinedButton(
                onPressed: () =>
                    checkInWithFeedback(context, ref, hall, VisitMode.virtual),
                child: Text(l10n.visitCheckInVirtual),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// The hall's medallion on the route: its museum number, or a check once visited,
/// joined to the next hall by a line.
class _RouteMarker extends StatelessWidget {
  const _RouteMarker({
    required this.hall,
    required this.pending,
    required this.isLast,
  });

  final Hall hall;
  final bool pending;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final done = hall.visited && !pending;
    return SizedBox(
      width: 44,
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: AppRadius.button,
              color: done ? AppColors.palaceGreen : AppColors.palaceGold,
              border: Border.all(color: AppColors.card, width: 3),
              boxShadow: AppShadows.card,
            ),
            alignment: Alignment.center,
            child: done
                ? const Icon(Icons.check, color: AppColors.card, size: 20)
                : Text(
                    hall.number,
                    style: Theme.of(context)
                        .textTheme
                        .labelMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
          ),
          if (!isLast)
            Expanded(
              child: Container(
                width: 2,
                margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                color: done
                    ? AppColors.palaceGreen
                    : AppColors.palaceGold.withValues(alpha: 0.4),
              ),
            ),
        ],
      ),
    );
  }
}

/// "Quests in this hall: 1/2", shown when the hall has any.
class _HallQuestsButton extends ConsumerWidget {
  const _HallQuestsButton({required this.hall});

  final Hall hall;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final content = ref.watch(bundledContentProvider);
    final solved = ref.watch(solvedQuestIdsProvider);
    String? courseSlug;
    var total = 0;
    var done = 0;
    for (final slug in content.courseSlugs) {
      for (final quest in ref.watch(questsProvider(slug))) {
        if (quest.hallSlug != hall.slug) continue;
        courseSlug = slug;
        total++;
        if (solved.contains(quest.id)) done++;
      }
    }
    if (courseSlug == null) return const SizedBox.shrink();
    final slug = courseSlug;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: TextButton.icon(
        onPressed: () => context.push('/course/$slug/quests?hall=${hall.slug}'),
        icon: const Icon(Icons.travel_explore),
        label: Text(l10n.questsForHall(done, total)),
      ),
    );
  }
}

class _CourseProgress extends ConsumerWidget {
  const _CourseProgress({required this.course});
  final Course course;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final quests = ref.watch(questsProvider(course.slug));
    final solved = ref.watch(solvedQuestIdsProvider);
    final targets = ref.watch(photoTargetsProvider(course.slug));
    final photos = ref.watch(photoScoresProvider);
    final questCount = quests.where((q) => solved.contains(q.id)).length;
    final photoCount =
        targets.where((t) => photos.containsKey(t.picture.asset)).length;
    final total = course.halls.length + quests.length + targets.length;
    final done = course.visitedCount + questCount + photoCount;
    final next = quests.where((q) => !solved.contains(q.id)).firstOrNull;
    final complete = total > 0 && done == total;
    return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
        child: AppCard(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              Text(l10n.courseProgressTitle,
                  style: Theme.of(context).textTheme.titleLarge),
              AppProgressBar(value: total == 0 ? 0 : done / total),
              Text(l10n.courseProgressCount(
                  done, total, total == 0 ? 0 : (100 * done / total).round())),
              Text(l10n.visitHallsVisited(
                  course.visitedCount, course.halls.length)),
              Text(l10n.questsProgress(questCount, quests.length)),
              Text(l10n.coursePhotoProgress(photoCount, targets.length)),
              Text(complete
                  ? l10n.courseComplete
                  : l10n.courseRemaining(total - done)),
              if (next != null) Text(next.prompt),
              FilledButton.icon(
                  icon: const Icon(Icons.play_arrow),
                  label:
                      Text(complete ? l10n.reviewTitle : l10n.courseContinue),
                  onPressed: () => context.push(next != null
                      ? '/quest/${next.id}'
                      : photoCount < targets.length
                          ? '/course/${course.slug}/photos'
                          : complete
                              ? '/review'
                              : '/map')),
            ])));
  }
}
