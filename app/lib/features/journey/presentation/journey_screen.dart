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
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ProgressHeader(steps: steps),
              const SizedBox(height: AppSpacing.md),
              if (current.isEmpty)
                VasilySays(
                  skin: 'vasily.crown',
                  title: l10n.journeyFinishedTitle,
                  message: l10n.journeyFinished,
                )
              else
                _NextStep(step: current.first),
              for (final chapter in JourneyChapter.values) ...[
                const SizedBox(height: AppSpacing.lg),
                SectionTitle(title: _chapterTitle(l10n, chapter)),
                for (final step in steps)
                  if (step.chapter == chapter) _StepTile(step: step),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name.isEmpty ? l10n.journeyTitle : l10n.journeyHello(name),
            style: text.headlineSmall),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(child: AppProgressBar(value: done / steps.length)),
            const SizedBox(width: AppSpacing.sm),
            Text(l10n.journeyProgress(done, steps.length),
                style: text.labelMedium?.copyWith(color: AppColors.muted)),
          ],
        ),
      ],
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

class _StepTile extends ConsumerWidget {
  const _StepTile({required this.step});

  final JourneyStep step;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final locked = step.status == JourneyStepStatus.locked;
    final current = step.status == JourneyStepStatus.current;
    final subtitle = switch (step.status) {
      JourneyStepStatus.done => l10n.journeyStepDone,
      JourneyStepStatus.current => l10n.journeyNextStep,
      JourneyStepStatus.locked => l10n.journeyStepLocked,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Opacity(
        opacity: locked ? 0.55 : 1,
        child: AppCard(
          onTap: locked ? null : () => startJourneyStep(context, ref, step.id),
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md, vertical: AppSpacing.sm + 4),
          child: Row(
            children: [
              _StepMarker(step: step),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_stepTitle(l10n, step.id),
                        style: text.titleMedium?.copyWith(fontSize: 16)),
                    Text(subtitle,
                        style: text.bodySmall?.copyWith(
                            color: current
                                ? AppColors.palaceGold
                                : AppColors.muted,
                            fontWeight:
                                current ? FontWeight.w700 : FontWeight.w400)),
                  ],
                ),
              ),
              if (!locked)
                const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepMarker extends StatelessWidget {
  const _StepMarker({required this.step});

  final JourneyStep step;

  @override
  Widget build(BuildContext context) {
    final (background, foreground, icon) = switch (step.status) {
      JourneyStepStatus.done => (
          AppColors.palaceGreen,
          AppColors.card,
          Icons.check
        ),
      JourneyStepStatus.current => (
          AppColors.palaceGold,
          AppColors.ink,
          _stepIcon(step.id)
        ),
      JourneyStepStatus.locked => (
          AppColors.surfaceDeep,
          AppColors.muted,
          Icons.lock_outline
        ),
    };
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Icon(icon, color: foreground, size: AppSpacing.lg),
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
