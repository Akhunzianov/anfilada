import '../../expeditions/epilogue.dart';
import '../../expeditions/game_controller.dart';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models.dart';
import '../../../core/providers.dart';
import '../../../design/tokens.dart';
import '../../../design/story_widgets.dart';
import '../../../design/widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../missions/mission_models.dart';
import '../../missions/mission_providers.dart';
import '../../missions/mission_tasks.dart';
import '../domain/story.dart';
import 'story_panorama.dart';
import 'story_interactions.dart';
import '../../expeditions/expedition_tasks.dart';

typedef SaveStoryTask = Future<bool> Function(StoryCheckpoint);

class StoryActivity extends ConsumerWidget {
  const StoryActivity(
      {required this.story,
      required this.step,
      required this.checkpoint,
      required this.save,
      required this.busy,
      super.key});
  final StoryAdventure story;
  final StoryStep step;
  final StoryCheckpoint checkpoint;
  final SaveStoryTask save;
  final bool busy;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final content = ref.watch(bundledContentProvider);
    final locale = ref.watch(localeProvider);
    final quest =
        step.questId == null ? null : content.quest(step.questId!, locale);
    MissionStep? missionStep;
    if (step.missionId != null) {
      for (final mission in ref.watch(missionsProvider)) {
        if (mission.id == step.missionId &&
            step.missionStep != null &&
            step.missionStep! < mission.steps.length) {
          missionStep = mission.steps[step.missionStep!];
        }
      }
    }
    Future<bool> solve() => save(checkpoint.complete());
    final task = switch (step.kind) {
      StoryTaskKind.introduction ||
      StoryTaskKind.ending =>
        StoryPrimary(label: step.action, onPressed: busy ? null : solve),
      StoryTaskKind.quest when quest != null => _StoryQuest(
          quest: quest,
          location: story.location,
          checkpoint: checkpoint,
          save: save,
          busy: busy),
      StoryTaskKind.panorama when quest != null => Column(children: [
          StoryPanorama(fallback: step.fallback),
          _StoryQuest(
              quest: quest,
              location: story.location,
              checkpoint: checkpoint,
              save: save,
              busy: busy)
        ]),
      StoryTaskKind.spot when missionStep?.target != null => Center(
          child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: StoryLayout.detailWidth),
              child: MissionSpot(step: missionStep!, onSolved: solve))),
      StoryTaskKind.memory when missionStep != null => _StoryMemory(
          step: missionStep, checkpoint: checkpoint, save: save, busy: busy),
      StoryTaskKind.restore when missionStep != null => _StoryRestore(
          step: missionStep, checkpoint: checkpoint, save: save, busy: busy),
      StoryTaskKind.sketch => StorySketch(
          checkpoint: checkpoint, save: save, busy: busy, action: step.action),
      StoryTaskKind.field ||
      StoryTaskKind.duel ||
      StoryTaskKind.curate ||
      StoryTaskKind.palette ||
      StoryTaskKind.evidence ||
      StoryTaskKind.match ||
      StoryTaskKind.inspect ||
      StoryTaskKind.observation ||
      StoryTaskKind.deduction ||
      StoryTaskKind.difference when step.taskId != null =>
        ExpeditionTask(
            taskId: step.taskId!,
            taskOverride: story.practice
                ? epilogueTask(
                    ref.read(adventureCatalogueProvider).task(step.taskId!)!,
                    ref
                                .read(adventureCatalogueProvider)
                                .json['epilogue_pictures']
                            as Map<String, Object?>? ??
                        {})
                : null,
            checkpoint: checkpoint,
            save: save),
      StoryTaskKind.mosaic ||
      StoryTaskKind.order ||
      StoryTaskKind.pattern when step.interaction != null =>
        StoryInteractionTask(
            key: ValueKey(step.id),
            kind: step.kind,
            data: step.interaction!,
            checkpoint: checkpoint,
            save: save,
            picture: step.interaction!.pictureQuestId == null
                ? null
                : content
                    .quest(step.interaction!.pictureQuestId!, locale)
                    ?.picture),
      StoryTaskKind.lock => _StoryLock(
          story: story, checkpoint: checkpoint, save: save, busy: busy),
      _ => Text(l10n.storyMissing),
    };
    return IgnorePointer(
        ignoring: busy,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          task,
          if (missionStep?.quest.picture case final picture?) ...[
            const SizedBox(height: AppSpacing.md),
            Text('${picture.author} · ${picture.license}',
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ]));
  }
}

class _StoryQuest extends StatelessWidget {
  const _StoryQuest(
      {required this.quest,
      required this.location,
      required this.checkpoint,
      required this.save,
      required this.busy});
  final Quest quest;
  final StoryLocation location;
  final StoryCheckpoint checkpoint;
  final SaveStoryTask save;
  final bool busy;
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (location == StoryLocation.home && quest.picture != null) ...[
        PictureBanner(
            picture: quest.picture!,
            height: StoryLayout.compactArtHeight,
            showCaption: false,
            borderRadius: AppRadius.button),
        const SizedBox(height: AppSpacing.lg),
      ],
      Text(quest.prompt,
          style: Theme.of(context)
              .textTheme
              .bodyLarge
              ?.copyWith(fontWeight: FontWeight.w600)),
      const SizedBox(height: AppSpacing.lg),
      if (checkpoint.attempts.isNotEmpty)
        Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Semantics(liveRegion: true, child: Text(l10n.questWrong))),
      for (final (i, option) in quest.options.indexed)
        Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: OutlinedButton(
                key: ValueKey('story-answer-$i'),
                style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    minimumSize: const Size.fromHeight(68),
                    backgroundColor: checkpoint.attempts.contains(i)
                        ? Theme.of(context).colorScheme.errorContainer
                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                    foregroundColor: Theme.of(context).colorScheme.onSurface,
                    disabledForegroundColor:
                        Theme.of(context).colorScheme.onSurface,
                    side: BorderSide(
                        color: checkpoint.attempts.contains(i)
                            ? AppColors.danger
                            : const Color(0xFFA6BDB0),
                        width: 2),
                    shape: const RoundedRectangleBorder(
                        borderRadius: AppRadius.button),
                    padding: const EdgeInsets.all(AppSpacing.md)),
                onPressed: busy || checkpoint.attempts.contains(i)
                    ? null
                    : () => save(i == quest.answerIndex
                        ? checkpoint.complete()
                        : checkpoint
                            .copyWith(attempts: [...checkpoint.attempts, i])),
                child: Row(children: [
                  Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: checkpoint.attempts.contains(i)
                              ? AppColors.danger
                              : AppColors.palaceGreen,
                          shape: BoxShape.rectangle),
                      child: checkpoint.attempts.contains(i)
                          ? const Icon(Icons.close_rounded,
                              size: 18, color: AppColors.card)
                          : Text('${i + 1}',
                              style: const TextStyle(
                                  color: AppColors.card,
                                  fontWeight: FontWeight.w800))),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                      child: Text(option,
                          style: Theme.of(context).textTheme.titleMedium)),
                ]))),
    ]);
  }
}

class _StoryMemory extends StatelessWidget {
  const _StoryMemory(
      {required this.step,
      required this.checkpoint,
      required this.save,
      required this.busy});
  final MissionStep step;
  final StoryCheckpoint checkpoint;
  final SaveStoryTask save;
  final bool busy;
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final pairs = step.fragments.length;
    final cards = [
      for (var i = 0; i < pairs; i++) i,
      for (var i = pairs - 1; i >= 0; i--) i
    ];
    final open = checkpoint.puzzle;
    final mismatch = open.length == 2;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l10n.storyMemoryHelp),
      const SizedBox(height: AppSpacing.md),
      GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AppSpacing.sm,
          crossAxisSpacing: AppSpacing.sm,
          children: [
            for (final (index, pair) in cards.indexed)
              Semantics(
                  label: l10n.storyMemoryCard(index + 1),
                  value: checkpoint.attempts.contains(pair)
                      ? l10n.activityMemoryMatched
                      : open.contains(index)
                          ? l10n.activityMemoryOpen
                          : l10n.activityMemoryHidden,
                  child: Material(
                      color: checkpoint.attempts.contains(pair)
                          ? StoryLayout.sage
                          : AppColors.palaceGreen,
                      borderRadius: AppRadius.button,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                          key: ValueKey('story-memory-$index'),
                          onTap: busy ||
                                  mismatch ||
                                  open.contains(index) ||
                                  checkpoint.attempts.contains(pair)
                              ? null
                              : () {
                                  final next = [...open, index];
                                  if (next.length == 2 &&
                                      cards[next.first] == pair) {
                                    final matches = [
                                      ...checkpoint.attempts,
                                      pair
                                    ];
                                    save(checkpoint.copyWith(
                                        attempts: matches,
                                        puzzle: [],
                                        solved: matches.length == pairs));
                                  } else {
                                    save(checkpoint.copyWith(puzzle: next));
                                  }
                                },
                          child: open.contains(index) ||
                                  checkpoint.attempts.contains(pair)
                              ? _Fragment(
                                  step: step, fragment: step.fragments[pair])
                              : const Icon(Icons.auto_awesome,
                                  color: AppColors.goldLight))))
          ]),
      if (mismatch) ...[
        const SizedBox(height: AppSpacing.md),
        Text(l10n.questWrong),
        TextButton(
            onPressed:
                busy ? null : () => save(checkpoint.copyWith(puzzle: [])),
            child: Text(l10n.storyMemoryReset)),
      ],
    ]);
  }
}

class _Fragment extends StatelessWidget {
  const _Fragment({required this.step, required this.fragment});
  final MissionStep step;
  final MissionTarget fragment;
  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        final width = math.max(
            constraints.maxWidth / (fragment.right - fragment.left),
            constraints.maxHeight *
                step.imageRatio /
                (fragment.bottom - fragment.top));
        final height = width / step.imageRatio;
        return ClipRect(
            child: OverflowBox(
                alignment: Alignment.topLeft,
                minWidth: width,
                maxWidth: width,
                minHeight: height,
                maxHeight: height,
                child: Transform.translate(
                    offset:
                        Offset(-fragment.left * width, -fragment.top * height),
                    child: Image.asset(step.quest.picture!.asset,
                        width: width,
                        height: height,
                        fit: BoxFit.fill,
                        excludeFromSemantics: true))));
      });
}

class _StoryRestore extends StatelessWidget {
  const _StoryRestore(
      {required this.step,
      required this.checkpoint,
      required this.save,
      required this.busy});
  final MissionStep step;
  final StoryCheckpoint checkpoint;
  final SaveStoryTask save;
  final bool busy;
  Future<bool> swap(int a, int b) {
    final order = [
      ...(checkpoint.puzzle.isEmpty ? [2, 0, 1] : checkpoint.puzzle)
    ];
    final value = order[a];
    order[a] = order[b];
    order[b] = value;
    return save(
        checkpoint.copyWith(puzzle: order, solved: order.join() == '012'));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final order = checkpoint.puzzle.isEmpty ? [2, 0, 1] : checkpoint.puzzle;
    return Column(children: [
      for (var i = 0; i < 3; i++)
        Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(children: [
              Expanded(
                  child: AspectRatio(
                      aspectRatio: step.imageRatio * 3,
                      child: _Fragment(
                          step: step,
                          fragment: MissionTarget(
                              left: 0,
                              top: order[i] / 3,
                              right: 1,
                              bottom: (order[i] + 1) / 3)))),
              Column(children: [
                IconButton(
                    key: ValueKey('story-strip-up-$i'),
                    tooltip: '${l10n.activityMissionUp} ${i + 1}',
                    onPressed: busy || i == 0 ? null : () => swap(i, i - 1),
                    icon: const Icon(Icons.arrow_upward)),
                IconButton(
                    key: ValueKey('story-strip-down-$i'),
                    tooltip: '${l10n.activityMissionDown} ${i + 1}',
                    onPressed: busy || i == 2 ? null : () => swap(i, i + 1),
                    icon: const Icon(Icons.arrow_downward)),
              ]),
            ])),
    ]);
  }
}

class _StoryLock extends ConsumerWidget {
  const _StoryLock(
      {required this.story,
      required this.checkpoint,
      required this.save,
      required this.busy});
  final StoryAdventure story;
  final StoryCheckpoint checkpoint;
  final SaveStoryTask save;
  final bool busy;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final content = ref.watch(bundledContentProvider);
    final locale = ref.watch(localeProvider);
    final quests = [
      for (final s in story.steps)
        if (s.questId != null) content.quest(s.questId!, locale)
    ].whereType<Quest>().toList();
    final order = checkpoint.puzzle;
    // Reverse presentation order so the player must remember, not just tap downwards.
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l10n.storyLockHelp),
      const SizedBox(height: AppSpacing.md),
      for (final (i, q) in quests.indexed.toList().reversed)
        Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: OutlinedButton(
                onPressed: busy || order.contains(i)
                    ? null
                    : () {
                        if (i != order.length) {
                          save(checkpoint.copyWith(attempts: [i]));
                          return;
                        }
                        save(checkpoint.copyWith(
                            puzzle: [...order, i],
                            attempts: [],
                            solved: order.length + 1 == quests.length));
                      },
                child: Row(children: [
                  if (q.picture != null)
                    Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Image.asset(q.picture!.asset,
                            width: 64, height: 64, fit: BoxFit.cover)),
                  Expanded(child: Text(q.picture?.caption ?? q.prompt)),
                  if (order.contains(i)) Text('${order.indexOf(i) + 1}'),
                ]))),
      if (checkpoint.attempts.isNotEmpty) Text(l10n.questWrong),
      if (order.isNotEmpty)
        TextButton(
            onPressed: busy
                ? null
                : () => save(checkpoint.copyWith(puzzle: [], attempts: [])),
            child: Text(l10n.storyLockReset)),
    ]);
  }
}

class StorySketch extends StatefulWidget {
  const StorySketch(
      {required this.checkpoint,
      required this.save,
      required this.busy,
      required this.action,
      super.key});
  final StoryCheckpoint checkpoint;
  final SaveStoryTask save;
  final bool busy;
  final String action;
  @override
  State<StorySketch> createState() => _StorySketchState();
}

class _StorySketchState extends State<StorySketch> {
  final List<double> _stroke = [];
  List<List<double>>? _unsaved;
  List<List<double>> get lines => _unsaved ?? widget.checkpoint.ink;
  Future<void> persist(List<List<double>> value) async {
    setState(() => _unsaved = value);
    if (await widget.save(widget.checkpoint.copyWith(ink: value)) && mounted) {
      setState(() => _unsaved = null);
    }
  }

  void point(Offset p, Size size) {
    if (_stroke.length < 1024) {
      _stroke.addAll(
          [(p.dx / size.width).clamp(0, 1), (p.dy / size.height).clamp(0, 1)]);
    }
  }

  Future<void> finish() async {
    if (_stroke.isEmpty) return;
    final value = [...lines, List<double>.of(_stroke)];
    setState(_stroke.clear);
    await persist(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l10n.storySketchHelp),
      const SizedBox(height: AppSpacing.md),
      ClipRRect(
          borderRadius: AppRadius.button,
          child: ColoredBox(
              color: StoryLayout.paper,
              child: SizedBox(
                  height: StoryLayout.canvasHeight,
                  child: LayoutBuilder(builder: (context, constraints) {
                    final size =
                        Size(constraints.maxWidth, StoryLayout.canvasHeight);
                    return Semantics(
                        label: l10n.activityCopyCanvas,
                        child: GestureDetector(
                            key: const ValueKey('story-sketch'),
                            onPanStart: widget.busy || lines.length >= 80
                                ? null
                                : (d) => setState(
                                    () => point(d.localPosition, size)),
                            onPanUpdate: widget.busy
                                ? null
                                : (d) => setState(
                                    () => point(d.localPosition, size)),
                            onPanEnd: (_) => finish(),
                            onPanCancel: finish,
                            child: CustomPaint(
                                size: size,
                                painter: _InkPainter([
                                  ...lines,
                                  if (_stroke.isNotEmpty) _stroke
                                ]))));
                  })))),
      Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
        TextButton.icon(
            onPressed: widget.busy || lines.length >= 80
                ? null
                : () => persist([
                      ...lines,
                      [
                        .5,
                        .15,
                        .6,
                        .4,
                        .85,
                        .4,
                        .65,
                        .58,
                        .73,
                        .85,
                        .5,
                        .68,
                        .27,
                        .85,
                        .35,
                        .58,
                        .15,
                        .4,
                        .4,
                        .4,
                        .5,
                        .15
                      ]
                    ]),
            icon: const Icon(Icons.star_outline),
            label: Text(l10n.storySketchStar)),
        TextButton.icon(
            onPressed: widget.busy || lines.isEmpty
                ? null
                : () => persist(lines.take(lines.length - 1).toList()),
            icon: const Icon(Icons.undo),
            label: Text(l10n.storyUndo)),
      ]),
      StoryPrimary(
          label: widget.action,
          onPressed: widget.busy || lines.isEmpty
              ? null
              : () => widget
                  .save(widget.checkpoint.copyWith(ink: lines, solved: true))),
    ]);
  }
}

class _InkPainter extends CustomPainter {
  _InkPainter(this.lines);
  final List<List<double>> lines;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.palaceGreen
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final line in lines) {
      if (line.length < 2) continue;
      final path = Path()..moveTo(line[0] * size.width, line[1] * size.height);
      for (var i = 2; i + 1 < line.length; i += 2) {
        path.lineTo(line[i] * size.width, line[i + 1] * size.height);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_InkPainter oldDelegate) => true;
}

class StoryDrawingPreview extends StatelessWidget {
  const StoryDrawingPreview({required this.lines, super.key});
  final List<List<double>> lines;
  @override
  Widget build(BuildContext context) => Semantics(
      label: AppL10n.of(context).activityCopyCanvas,
      child: SizedBox(
          height: StoryLayout.canvasHeight,
          child: CustomPaint(painter: _InkPainter(lines))));
}
