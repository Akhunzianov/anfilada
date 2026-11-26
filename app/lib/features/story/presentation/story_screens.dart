import '../../expeditions/case_narrative.dart';
import '../../../core/narration/narration_button.dart';
import '../../expeditions/friend_challenge.dart';
import '../../expeditions/epilogue.dart';
import '../../expeditions/vasily_fact.dart';
import '../../expeditions/task_feedback.dart';
import '../../expeditions/expedition_plan.dart';
import '../../expeditions/postcards.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers.dart';
import '../../../design/tokens.dart';
import '../../../design/story_widgets.dart';
import '../../../design/companion_interaction.dart';
import '../../../design/widgets.dart';
import '../../../design/vasily_dialogue.dart';
import '../../../l10n/app_localizations.dart';
import '../application/story_progress.dart';
import '../domain/story.dart';
import 'story_tasks.dart';
import 'story_entry.dart';
import '../../expeditions/game_controller.dart';
import '../../expeditions/game_widgets.dart';
import '../../expeditions/expedition_solution.dart';
import '../../expeditions/casebook.dart';

class StoryPlayerScreen extends ConsumerStatefulWidget {
  const StoryPlayerScreen({required this.location, super.key});
  final StoryLocation location;
  @override
  ConsumerState<StoryPlayerScreen> createState() => _StoryPlayerScreenState();
}

class _StoryPlayerScreenState extends ConsumerState<StoryPlayerScreen> {
  bool busy = false, failed = false;
  Future<bool> save(StoryCheckpoint value) async {
    if (busy) return false;
    setState(() {
      busy = true;
      failed = false;
    });
    var success = false;
    try {
      final previous = ref.read(storyProgressProvider(widget.location));
      final story =
          ref.read(storyAdventureProvider(widget.location)).valueOrNull;
      if (value.solved &&
          !previous.solved &&
          story != null &&
          !story.practice &&
          previous.step < story.steps.length) {
        final step = story.steps[previous.step];
        if (step.taskId != null) {
          await ref.read(adventureGameProvider.notifier).record(
              step.taskId!,
              ref
                          .read(adventureCatalogueProvider)
                          .task(step.taskId!)?['kind'] ==
                      'legacy'
                  ? [1]
                  : value.puzzle);
        } else {
          await ref.read(recordStoryQuestProvider)(step);
        }
      }
      success = await ref
          .read(storyProgressProvider(widget.location).notifier)
          .write(value);
      if (success &&
          story != null &&
          story.location == StoryLocation.museum &&
          value.step >= story.steps.length) {
        await ref.read(visitMemoryProvider.notifier).remember(story);
      }
    } catch (_) {
      success = false;
    }
    if (mounted) {
      setState(() {
        busy = false;
        failed = !success;
      });
    }

    return success;
  }

  Future<void> backToAdventure() async {
    if (busy) return;
    if (failed) {
      final l10n = AppL10n.of(context);
      final leave = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
                  title: Text(l10n.pixelBackToMap),
                  content: Text(l10n.storyLeaveUnsaved),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(l10n.storyStay)),
                    TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(l10n.pixelBackToMap)),
                  ]));
      if (!mounted || leave != true) return;
    }
    ref.read(lastStoryLocationProvider.notifier).state = widget.location;
    context.go('/adventures/${widget.location.name}');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final adventure = ref.watch(storyAdventureProvider(widget.location));
    final checkpoint = ref.watch(storyProgressProvider(widget.location));
    final loadedStory = adventure.valueOrNull;
    final completedStep = loadedStory != null &&
            checkpoint.solved &&
            checkpoint.step < loadedStory.steps.length
        ? loadedStory.steps[checkpoint.step]
        : null;
    return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop && !busy) backToAdventure();
        },
        child: StoryFrame(
            scrollKey: ValueKey(
                'story-scroll-${widget.location.name}-${loadedStory?.id}-${checkpoint.step}'),
            bottom: completedStep == null
                ? null
                : Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: StoryPrimary(
                      label: completedStep.kind == StoryTaskKind.ending ||
                              completedStep.kind == StoryTaskKind.introduction
                          ? completedStep.action
                          : l10n.storyNext,
                      onPressed: busy ? null : () => save(checkpoint.advance()),
                    )),
            leading: Row(children: [
              IconButton(
                key: const ValueKey('story-back'),
                tooltip: l10n.pixelBackToMap,
                onPressed: busy ? null : backToAdventure,
                icon: const Icon(Icons.arrow_back),
              ),
              Expanded(
                  child: Text(
                      widget.location == StoryLocation.museum
                          ? l10n.storyMuseum
                          : l10n.storyHome,
                      style: Theme.of(context).textTheme.labelLarge)),
            ]),
            child: adventure.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => Column(children: [
                      Text(l10n.storyMissing),
                      TextButton(
                          onPressed: () => context.go('/where'),
                          child: Text(l10n.storyChange))
                    ]),
                data: (story) {
                  if (checkpoint.step >= story.steps.length) {
                    return _Finished(story: story);
                  }
                  final step = story.steps[checkpoint.step];
                  final quest = step.questId == null
                      ? null
                      : ref
                          .watch(bundledContentProvider)
                          .quest(step.questId!, ref.watch(localeProvider));
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _StoryNarrator(
                            story: story, step: step, checkpoint: checkpoint),
                        const SizedBox(height: AppSpacing.lg),
                        StoryPaper(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                              if (checkpoint.solved) ...[
                                if (step.taskId != null) ...[
                                  TaskDebrief(
                                      taskId: step.taskId!,
                                      showReaction: story.caseId == null ||
                                          step.kind == StoryTaskKind.deduction),
                                  if (!story.practice)
                                    AdventureRewardNotice(taskId: step.taskId!)
                                  else
                                    Text(l10n.epilogueNoRewards),
                                  if (step.kind == StoryTaskKind.curate)
                                    ExpeditionSolution(taskId: step.taskId!),
                                  const SizedBox(height: AppSpacing.md),
                                ],
                                const Icon(Icons.auto_awesome_rounded,
                                    color: AppColors.palaceGold,
                                    size: AppSpacing.xl),
                                const SizedBox(height: AppSpacing.md),
                                if (quest?.picture != null) ...[
                                  PictureBanner(
                                      picture: quest!.picture!,
                                      height: StoryLayout.compactArtHeight,
                                      borderRadius: AppRadius.button),
                                  const SizedBox(height: AppSpacing.md),
                                ],
                                Text(quest?.story ?? step.discovery,
                                    style:
                                        Theme.of(context).textTheme.bodyLarge),
                                if (step.taskId != null)
                                  VasilyFact(
                                      key: ValueKey('fact-${step.taskId}'),
                                      taskId: step.taskId!),
                                if (story.location == StoryLocation.home &&
                                    !story.practice &&
                                    step.taskId != null)
                                  CopyChallengeButton(taskId: step.taskId!),
                              ] else ...[
                                if (step.kind == StoryTaskKind.introduction ||
                                    step.kind == StoryTaskKind.ending) ...[
                                  if (story.caseId != null &&
                                      step.kind == StoryTaskKind.ending)
                                    CaseFinale(
                                        story: story, checkpoint: checkpoint)
                                  else
                                    Center(
                                        child: StoryVasily(
                                            size: StoryLayout.mobileHero,
                                            skin: ref.watch(
                                                cachedVasilySkinProvider))),
                                  const SizedBox(height: AppSpacing.lg),
                                ],
                                StoryActivity(
                                    key: ValueKey(
                                        '${story.location.name}-${step.id}'),
                                    story: story,
                                    step: step,
                                    checkpoint: checkpoint,
                                    busy: busy,
                                    save: (value) {
                                      // A narration's button reads the beat and advances in one gesture.
                                      if (step.kind ==
                                              StoryTaskKind.introduction ||
                                          step.kind == StoryTaskKind.ending) {
                                        return save(value.advance());
                                      }
                                      return save(value);
                                    }),
                              ],
                              if (failed) ...[
                                const SizedBox(height: AppSpacing.md),
                                Semantics(
                                    liveRegion: true,
                                    child: Text(l10n.storySaveError,
                                        style: const TextStyle(
                                            color: AppColors.danger))),
                              ],
                            ])),
                        const SizedBox(height: AppSpacing.md),
                        if (story.caseId != null &&
                            step.kind != StoryTaskKind.ending)
                          CaseConnection(story: story, checkpoint: checkpoint),
                        if (story.caseId != null &&
                            step.kind != StoryTaskKind.ending)
                          CaseCluePanel(story: story, checkpoint: checkpoint),
                      ]);
                })));
  }
}

class _StoryNarrator extends ConsumerWidget {
  const _StoryNarrator(
      {required this.story, required this.step, required this.checkpoint});
  final StoryAdventure story;
  final StoryStep step;
  final StoryCheckpoint checkpoint;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final finale = story.caseId != null && step.kind == StoryTaskKind.ending;
    final narration = finale ? l10n.caseRevealInvitation : step.text;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
            child: Text(step.title,
                style: Theme.of(context).textTheme.headlineMedium)),
        IconButton(
            tooltip: l10n.pixelAskVasily,
            icon: const Icon(Icons.info_outline),
            onPressed: () => showVasilyDialogue(context,
                id: 'help',
                title: l10n.pixelVasily,
                message: narration,
                primary: l10n.storyContinue,
                skin: ref.read(cachedVasilySkinProvider))),
      ]),
      const SizedBox(height: AppSpacing.sm),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
            child:
                Text(narration, style: Theme.of(context).textTheme.bodyLarge)),
        NarrationButton(key: ValueKey('narrate-${step.id}'), text: narration)
      ]),
      const SizedBox(height: AppSpacing.sm),
      if (!finale && step.room != null && step.room!.isNotEmpty)
        StoryBadge(
            label: l10n.storyRoom(step.room!),
            icon: Icons.location_on_outlined),
      Row(children: [
        const Icon(Icons.info_outline_rounded,
            size: 14, color: AppColors.muted),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
            child: Text(l10n.commonUnverifiedContent,
                style: Theme.of(context).textTheme.bodySmall)),
      ]),
      if (story.location == StoryLocation.museum &&
          !checkpoint.solved &&
          step.taskId == null &&
          step.kind != StoryTaskKind.ending) ...[
        const SizedBox(height: AppSpacing.sm),
        Wrap(
            spacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StoryBadge(
                  label: l10n.storyRoom(story.startingHall ?? '—'),
                  icon: Icons.location_on_outlined),
              TextButton(
                  onPressed: () => showDialog<void>(
                      context: context,
                      builder: (context) => AlertDialog(
                              title: Text(l10n.storyHallHelp),
                              content: Text(l10n
                                  .storyRoomHelp(story.startingHall ?? '—')),
                              actions: [
                                TextButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      context.go('/where');
                                    },
                                    child: Text(l10n.storyChange)),
                                TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: Text(l10n.storyContinue))
                              ])),
                  child: Text(l10n.storyHallHelp)),
            ]),
      ],
    ]);
  }
}

class _Finished extends ConsumerWidget {
  const _Finished({required this.story});
  final StoryAdventure story;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final content = ref.watch(bundledContentProvider);
    final locale = ref.watch(localeProvider);
    if (story.location == StoryLocation.museum &&
        ref.watch(expeditionsEnabledProvider)) {
      return MuseumVisitFinale(story: story);
    }
    return StoryColumns(
        introduction:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(story.steps.last.title,
              style: Theme.of(context).textTheme.displaySmall),
          const SizedBox(height: AppSpacing.md),
          Text(story.steps.last.text,
              style: Theme.of(context).textTheme.bodyLarge),
          StoryVasily(
              size: StoryLayout.heroSize,
              celebrating: true,
              skin: ref.watch(cachedVasilySkinProvider)),
        ]),
        activity: StoryPaper(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              if (story.caseId != null)
                CaseCluePanel(
                    story: story,
                    checkpoint:
                        ref.watch(storyProgressProvider(story.location)),
                    expanded: true),
              Text(l10n.storyCabinet,
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.md),
              for (final s in story.steps)
                if (s.questId != null)
                  if (content.quest(s.questId!, locale) case final quest?)
                    ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: quest.picture == null
                            ? const Icon(Icons.check_circle_outline)
                            : Image.asset(quest.picture!.asset,
                                width: 48, height: 48, fit: BoxFit.cover),
                        title: Text(quest.picture?.caption ?? quest.prompt),
                        subtitle: Text(quest.story)),
              const SizedBox(height: AppSpacing.md),
              Text(l10n.storySaved,
                  style: Theme.of(context).textTheme.bodySmall),
              if (ref
                  .watch(storyProgressProvider(story.location))
                  .ink
                  .isNotEmpty)
                StoryDrawingPreview(
                    lines:
                        ref.watch(storyProgressProvider(story.location)).ink),
              const SizedBox(height: AppSpacing.lg),
              StoryPrimary(
                  label: l10n.navProfile,
                  onPressed: () => context.go('/profile')),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                  onPressed: () => context.go('/where'),
                  child: Text(l10n.storyChange)),
            ])));
  }
}

class PlayLocationScreen extends ConsumerWidget {
  const PlayLocationScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    ref.watch(storyRestSyncProvider);
    return StoryFrame(
      child: StoryColumns(
        introduction: LayoutBuilder(builder: (context, constraints) {
          final size = (constraints.maxWidth * .42).clamp(128.0, 260.0);
          return Row(children: [
            Expanded(
                child: Text(l10n.storyChooseLocation,
                    style: Theme.of(context).textTheme.displaySmall)),
            const SizedBox(width: AppSpacing.sm),
            InteractiveVasily(
                key: const ValueKey('location-companion'),
                label: l10n.pixelVasily,
                hint: l10n.pixelVasilyPetHint,
                reactions: [
                  l10n.pixelVasilyWave,
                  l10n.pixelVasilyPurr,
                  l10n.pixelVasilyWink,
                ],
                size: size,
                animate: true,
                skin: ref.watch(cachedVasilySkinProvider)),
          ]);
        }),
        activity: const PlayLocationChoices(compact: true),
      ),
    );
  }
}
