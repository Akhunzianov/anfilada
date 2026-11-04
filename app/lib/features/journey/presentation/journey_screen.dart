import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/providers.dart';
import '../../../design/tokens.dart';
import '../../../design/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../profile/name_dialog.dart';
import '../../studio/application/studio_controller.dart';
import '../application/journey_providers.dart';
import '../domain/journey.dart';

/// The guided mode: Vasily names the one next thing to do, and the path below shows
/// how far the user has come. Everything else lives under Explore.
class JourneyScreen extends ConsumerWidget {
  const JourneyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final steps = ref.watch(journeyProvider);
    final current =
        steps.where((step) => step.status == JourneyStepStatus.current);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.lg, AppSpacing.md, AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ProgressHeader(steps: steps),
              const SizedBox(height: AppSpacing.lg),
              if (current.isEmpty)
                VasilySays(
                  skin: 'vasily.crown',
                  title: l10n.journeyFinishedTitle,
                  message: l10n.journeyFinished,
                )
              else
                _NextStep(step: current.first),
              for (final chapter in JourneyChapter.values) ...[
                const SizedBox(height: AppSpacing.xl),
                _ChapterBanner(
                  chapter: chapter,
                  steps: [
                    for (final step in steps)
                      if (step.chapter == chapter) step,
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                for (final (index, step) in steps.indexed)
                  if (step.chapter == chapter)
                    _PathNode(step: step, offset: _snakeOffset(index)),
              ],
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.journeyExploreHint,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens what a step asks for. Steps that leave no trace of their own are counted as
/// done once started here.
Future<void> startJourneyStep(
    BuildContext context, WidgetRef ref, JourneyStepId id) async {
  if (id == JourneyStepId.meet) {
    await askForDisplayName(context, ref);
    return;
  }
  final route = journeyRoute(id, ref.read(journeyCourseProvider));
  if (route == null) return;
  if (id == JourneyStepId.intro || id == JourneyStepId.duel) {
    await ref.read(journeyOpenedProvider.notifier).markOpened(id);
  }
  if (!context.mounted) return;
  await context.push(route);
  // The studio gallery is read once and cached; a new artwork should tick its step.
  ref.invalidate(studioGalleryProvider);
}

class _ProgressHeader extends ConsumerWidget {
  const _ProgressHeader({required this.steps});

  final List<JourneyStep> steps;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final name = ref.watch(profileProvider).valueOrNull?.displayName ?? '';
    final done =
        steps.where((step) => step.status == JourneyStepStatus.done).length;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name.isEmpty ? l10n.journeyTitle : l10n.journeyHello(name),
              style: text.headlineSmall?.copyWith(fontSize: 28)),
          const SizedBox(height: AppSpacing.md - 4),
          Row(
            children: [
              Expanded(child: AppProgressBar(value: done / steps.length)),
              const SizedBox(width: AppSpacing.sm + 4),
              Text(l10n.journeyProgress(done, steps.length),
                  style: text.labelMedium?.copyWith(
                      color: AppColors.muted, fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}

class _NextStep extends ConsumerWidget {
  const _NextStep({required this.step});

  final JourneyStep step;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final skin = ref.watch(profileProvider).valueOrNull?.equippedSkin ??
        'vasily.default';
    return VasilySays(
      skin: skin,
      title: _stepTitle(l10n, step.id),
      message: _stepLine(l10n, step.id),
      actionLabel: step.id == JourneyStepId.meet
          ? l10n.homeIntroduceYourself
          : l10n.journeyGo,
      onAction: () => startJourneyStep(context, ref, step.id),
    );
  }
}

/// How far left or right the node at [index] sits, so the path winds down the screen
/// instead of running as a list.
double _snakeOffset(int index) {
  const offsets = [0.0, 0.45, 0.7, 0.45, 0.0, -0.45, -0.7, -0.45];
  return offsets[index % offsets.length];
}

Color _chapterColor(JourneyChapter chapter) => switch (chapter) {
      JourneyChapter.acquaintance => AppColors.palaceGreen,
      JourneyChapter.firstFinds => AppColors.lapis,
      JourneyChapter.connoisseur => AppColors.amethyst,
    };

class _ChapterBanner extends StatelessWidget {
  const _ChapterBanner({required this.chapter, required this.steps});

  final JourneyChapter chapter;
  final List<JourneyStep> steps;

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final color = _chapterColor(chapter);
    final done =
        steps.where((step) => step.status == JourneyStepStatus.done).length;
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg - 4, vertical: AppSpacing.md),
      decoration: BoxDecoration(
        gradient: AppGradients.accent(color),
        borderRadius: AppRadius.all,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _chapterTitle(l10n, chapter),
              style: text.titleMedium?.copyWith(
                color: AppColors.card,
                fontSize: 17,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + 2, vertical: AppSpacing.xs),
            decoration: BoxDecoration(
              color: AppColors.card.withValues(alpha: 0.2),
              borderRadius: AppRadius.pill,
            ),
            child: Text(
              '$done/${steps.length}',
              style: text.labelMedium?.copyWith(
                color: AppColors.card,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One step on the path: a round button with the step's name under it.
class _PathNode extends ConsumerWidget {
  const _PathNode({required this.step, required this.offset});

  final JourneyStep step;

  /// -1.0 is the left edge, 1.0 the right.
  final double offset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final locked = step.status == JourneyStepStatus.locked;
    final current = step.status == JourneyStepStatus.current;
    final status = switch (step.status) {
      JourneyStepStatus.done => l10n.journeyStepDone,
      JourneyStepStatus.current => l10n.journeyNextStep,
      JourneyStepStatus.locked => l10n.journeyStepLocked,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Align(
        alignment: Alignment(offset, 0),
        child: SizedBox(
          width: 150,
          child: Semantics(
            hint: status,
            child: Column(
              children: [
                _NodeButton(
                  step: step,
                  onTap: locked
                      ? null
                      : () => startJourneyStep(context, ref, step.id),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _stepTitle(l10n, step.id),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: text.labelLarge?.copyWith(
                    color: locked ? AppColors.muted : AppColors.ink,
                    fontWeight: current ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NodeButton extends StatelessWidget {
  const _NodeButton({required this.step, required this.onTap});

  final JourneyStep step;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final current = step.status == JourneyStepStatus.current;
    final size = current ? 76.0 : 64.0;
    // The hard shadow straight below is the "pressable coin" look of game maps.
    final (gradient, edge, foreground, icon) = switch (step.status) {
      JourneyStepStatus.done => (
          AppGradients.accent(_chapterColor(step.chapter)),
          AppColors.palaceGreenDark,
          AppColors.card,
          Icons.check_rounded,
        ),
      JourneyStepStatus.current => (
          AppGradients.gilded,
          AppColors.palaceGold,
          AppColors.ink,
          _stepIcon(step.id),
        ),
      JourneyStepStatus.locked => (
          const LinearGradient(
              colors: [AppColors.surfaceDeep, AppColors.surfaceDeep]),
          AppColors.border,
          AppColors.muted,
          Icons.lock_outline_rounded,
        ),
    };
    final coin = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: gradient,
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 5))],
      ),
      child: Material(
        type: MaterialType.transparency,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Icon(icon, color: foreground, size: size * 0.42),
        ),
      ),
    );
    if (!current) return coin;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs + 2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.palaceGold.withValues(alpha: 0.35),
          width: 3,
        ),
      ),
      child: coin,
    );
  }
}

String _chapterTitle(AppL10n l10n, JourneyChapter chapter) => switch (chapter) {
      JourneyChapter.acquaintance => l10n.journeyChapterAcquaintance,
      JourneyChapter.firstFinds => l10n.journeyChapterFirstFinds,
      JourneyChapter.connoisseur => l10n.journeyChapterConnoisseur,
    };

IconData _stepIcon(JourneyStepId id) => switch (id) {
      JourneyStepId.meet => Icons.waving_hand_outlined,
      JourneyStepId.intro => Icons.menu_book_outlined,
      JourneyStepId.firstHall => Icons.door_front_door_outlined,
      JourneyStepId.firstQuest => Icons.search,
      JourneyStepId.review => Icons.style_outlined,
      JourneyStepId.mission => Icons.travel_explore,
      JourneyStepId.duel => Icons.sports_kabaddi_outlined,
      JourneyStepId.threeHalls => Icons.museum_outlined,
      JourneyStepId.photo => Icons.photo_camera_outlined,
      JourneyStepId.copy => Icons.brush_outlined,
      JourneyStepId.panorama => Icons.panorama_outlined,
      JourneyStepId.studio => Icons.palette_outlined,
      JourneyStepId.wholeCourse => Icons.emoji_events_outlined,
    };

String _stepTitle(AppL10n l10n, JourneyStepId id) => switch (id) {
      JourneyStepId.meet => l10n.journeyMeetTitle,
      JourneyStepId.intro => l10n.journeyIntroTitle,
      JourneyStepId.firstHall => l10n.journeyFirstHallTitle,
      JourneyStepId.firstQuest => l10n.journeyFirstQuestTitle,
      JourneyStepId.review => l10n.journeyReviewTitle,
      JourneyStepId.mission => l10n.journeyMissionTitle,
      JourneyStepId.duel => l10n.journeyDuelTitle,
      JourneyStepId.threeHalls => l10n.journeyThreeHallsTitle,
      JourneyStepId.photo => l10n.journeyPhotoTitle,
      JourneyStepId.copy => l10n.journeyCopyTitle,
      JourneyStepId.panorama => l10n.journeyPanoramaTitle,
      JourneyStepId.studio => l10n.journeyStudioTitle,
      JourneyStepId.wholeCourse => l10n.journeyWholeCourseTitle,
    };

String _stepLine(AppL10n l10n, JourneyStepId id) => switch (id) {
      JourneyStepId.meet => l10n.journeyMeetLine,
      JourneyStepId.intro => l10n.journeyIntroLine,
      JourneyStepId.firstHall => l10n.journeyFirstHallLine,
      JourneyStepId.firstQuest => l10n.journeyFirstQuestLine,
      JourneyStepId.review => l10n.journeyReviewLine,
      JourneyStepId.mission => l10n.journeyMissionLine,
      JourneyStepId.duel => l10n.journeyDuelLine,
      JourneyStepId.threeHalls => l10n.journeyThreeHallsLine,
      JourneyStepId.photo => l10n.journeyPhotoLine,
      JourneyStepId.copy => l10n.journeyCopyLine,
      JourneyStepId.panorama => l10n.journeyPanoramaLine,
      JourneyStepId.studio => l10n.journeyStudioLine,
      JourneyStepId.wholeCourse => l10n.journeyWholeCourseLine,
    };
