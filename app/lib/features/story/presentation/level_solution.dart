import '../../expeditions/friend_challenge.dart';
import '../../expeditions/vasily_fact.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers.dart';
import '../../../design/story_widgets.dart';
import '../../../design/tokens.dart';
import '../../../design/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../missions/mission_models.dart';
import '../../missions/mission_providers.dart';
import '../../pixel_trial/pixel_art.dart';
import '../application/story_progress.dart';
import '../domain/story.dart';
import 'story_tasks.dart';
import '../../expeditions/expedition_solution.dart';

class LevelSolutionScreen extends ConsumerWidget {
  const LevelSolutionScreen(
      {required this.location, required this.number, super.key});
  final StoryLocation location;
  final int number;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final adventure = ref.watch(storyAdventureProvider(location));
    final checkpoint = ref.watch(storyProgressProvider(location));
    void back() => context.go('/adventures/${location.name}');
    return StoryFrame(
        leading: Text(l10n.pixelReviewSolution,
            style: Theme.of(context).textTheme.titleLarge),
        trailing: IconButton(
            tooltip: l10n.pixelBackToMap,
            icon: const Icon(Icons.close),
            onPressed: back),
        child: adventure.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Text(l10n.storyMissing),
            data: (story) {
              final levels = story.levels(checkpoint);
              final level = number > 0 && number <= levels.length
                  ? levels[number - 1]
                  : null;
              if (level == null || level.status != StoryLevelStatus.done) {
                return Column(children: [
                  Text(l10n.storyLevelLocked),
                  TextButton(onPressed: back, child: Text(l10n.pixelBackToMap))
                ]);
              }
              final step = level.step;
              final content = ref.watch(bundledContentProvider);
              final locale = ref.watch(localeProvider);
              final quest = step.questId == null
                  ? null
                  : content.quest(step.questId!, locale);
              MissionStep? found;
              for (final item in ref.watch(missionsProvider)) {
                if (item.id == step.missionId &&
                    step.missionStep != null &&
                    step.missionStep! < item.steps.length) {
                  found = item.steps[step.missionStep!];
                }
              }
              final mission = found;
              final picture = quest?.picture ??
                  mission?.quest.picture ??
                  (step.interaction?.pictureQuestId == null
                      ? null
                      : content
                          .quest(step.interaction!.pictureQuestId!, locale)
                          ?.picture);
              return Center(
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(
                          maxWidth: StoryLayout.readingWidth),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (step.taskId != null)
                              VasilyFact(taskId: step.taskId!),
                            if (story.location == StoryLocation.home &&
                                step.taskId != null)
                              CopyChallengeButton(taskId: step.taskId!),
                            Text(l10n.storyLevelNumber(number),
                                style: Theme.of(context).textTheme.labelLarge),
                            Text(step.title,
                                style:
                                    Theme.of(context).textTheme.headlineMedium),
                            const SizedBox(height: AppSpacing.md),
                            Text(l10n.pixelReviewNotice,
                                style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: AppSpacing.md),
                            if (picture != null) ...[
                              if (step.kind == StoryTaskKind.spot &&
                                  mission?.target != null)
                                AspectRatio(
                                    aspectRatio: mission!.imageRatio,
                                    child: LayoutBuilder(
                                        builder: (context, constraints) {
                                      final target = mission.target!;
                                      return Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            Image.asset(picture.asset,
                                                fit: BoxFit.fill),
                                            Positioned(
                                                left: target.left *
                                                    constraints.maxWidth,
                                                top: target.top *
                                                    constraints.maxHeight,
                                                width: (target.right -
                                                        target.left) *
                                                    constraints.maxWidth,
                                                height: (target.bottom -
                                                        target.top) *
                                                    constraints.maxHeight,
                                                child: Container(
                                                    decoration: BoxDecoration(
                                                        border: Border.all(
                                                            color: PixelPalette
                                                                .gold,
                                                            width: 4),
                                                        color: PixelPalette.gold
                                                            .withValues(
                                                                alpha: .2)))),
                                          ]);
                                    }))
                              else
                                PictureBanner(
                                    picture: picture,
                                    height: 280,
                                    borderRadius: BorderRadius.zero),
                              const SizedBox(height: AppSpacing.md),
                            ],
                            Text(l10n.commonUnverifiedContent,
                                style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: AppSpacing.md),
                            if (quest != null)
                              StoryPaper(
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                    Text(quest.prompt,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium),
                                    const SizedBox(height: AppSpacing.md),
                                    Text(quest.options[quest.answerIndex],
                                        key: const ValueKey('solution-answer'),
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall),
                                    const SizedBox(height: AppSpacing.md),
                                    Text(quest.story),
                                  ])),
                            if (mission != null) ...[
                              Text(mission.discovery,
                                  style: Theme.of(context).textTheme.bodyLarge),
                              if (step.kind == StoryTaskKind.memory &&
                                  picture != null)
                                for (final (i, fragment)
                                    in mission.fragments.indexed)
                                  Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: AppSpacing.sm),
                                      child: Row(children: [
                                        Text('${i + 1}'),
                                        const SizedBox(width: AppSpacing.md),
                                        for (var duplicate = 0;
                                            duplicate < 2;
                                            duplicate++)
                                          Padding(
                                              padding: const EdgeInsets.only(
                                                  right: AppSpacing.sm),
                                              child: SizedBox(
                                                  width: 80,
                                                  height: 80,
                                                  child: ClipRect(child:
                                                      LayoutBuilder(builder:
                                                          (context,
                                                              constraints) {
                                                    final width =
                                                        constraints.maxWidth /
                                                            (fragment.right -
                                                                fragment.left);
                                                    final height =
                                                        constraints.maxHeight /
                                                            (fragment.bottom -
                                                                fragment.top);
                                                    return OverflowBox(
                                                        alignment:
                                                            Alignment.topLeft,
                                                        minWidth: width,
                                                        maxWidth: width,
                                                        minHeight: height,
                                                        maxHeight: height,
                                                        child: Transform.translate(
                                                            offset: Offset(
                                                                -fragment.left *
                                                                    width,
                                                                -fragment.top *
                                                                    height),
                                                            child: Image.asset(
                                                                picture.asset,
                                                                width: width,
                                                                height: height,
                                                                fit: BoxFit
                                                                    .fill)));
                                                  })))),
                                      ])),
                            ],
                            if (step.kind == StoryTaskKind.lock)
                              for (final (i, task) in story.steps
                                  .where((s) => s.questId != null)
                                  .indexed)
                                if (content.quest(task.questId!, locale)
                                    case final item?)
                                  ListTile(
                                      leading: Text('${i + 1}'),
                                      title: Text(
                                          item.picture?.caption ?? item.prompt),
                                      subtitle:
                                          Text(item.options[item.answerIndex])),
                            if (step.kind == StoryTaskKind.sketch &&
                                checkpoint.ink.isNotEmpty)
                              StoryDrawingPreview(lines: checkpoint.ink),
                            if (step.interaction case final interaction?)
                              if (step.kind != StoryTaskKind.mosaic)
                                for (final (index, value)
                                    in interaction.solution.indexed)
                                  ListTile(
                                      leading: Text('${index + 1}'),
                                      title: Text(interaction.labels[value])),
                            if (step.taskId != null)
                              ExpeditionSolution(taskId: step.taskId!),
                            if (step.discovery.isNotEmpty) Text(step.discovery),
                            const SizedBox(height: AppSpacing.lg),
                            StoryPrimary(
                                label: l10n.pixelBackToMap, onPressed: back),
                          ])));
            }));
  }
}
