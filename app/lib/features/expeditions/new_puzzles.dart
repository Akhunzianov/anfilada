import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../story/domain/story.dart';
import 'game_model.dart';
import 'task_feedback.dart';

typedef PuzzleSave = Future<bool> Function(StoryCheckpoint);

String evidenceFeedback(Map<String, Object?> question, Set<int> chosen,
    AdventureCatalogue catalogue, String locale, AppL10n l10n) {
  final hints = question['response_hints'] as Map<String, Object?>?;
  if (hints == null) return '';
  final matches = [
    for (final index in chosen)
      if (hints.containsKey('$index')) catalogue.text(hints['$index'], locale)
  ];
  return matches.isEmpty ? l10n.feedbackEvidenceCount : matches.join(' ');
}

class EvidencePuzzle extends StatelessWidget {
  const EvidencePuzzle(
      {required this.task,
      required this.catalogue,
      required this.locale,
      required this.checkpoint,
      required this.save,
      this.picture,
      this.onExplore,
      super.key});
  final Map<String, Object?> task;
  final AdventureCatalogue catalogue;
  final String locale;
  final StoryCheckpoint checkpoint;
  final PuzzleSave save;
  final Picture? picture;
  final VoidCallback? onExplore;
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final question =
        (task['questions']! as List<Object?>).first! as Map<String, Object?>;
    final options = question['options']! as List<Object?>;
    final chosen = checkpoint.puzzle.where((index) => index >= 0).toSet();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (picture != null) ...[
        PictureBanner(picture: picture!, showCaption: false, height: 240),
        Text('${picture!.author} · ${picture!.license}',
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: AppSpacing.md),
      ],
      Text(catalogue.text(question['prompt'], locale),
          style: Theme.of(context).textTheme.headlineSmall),
      Text(l10n.expSelectEvidence),
      if (onExplore != null)
        OutlinedButton.icon(
            onPressed: onExplore,
            icon: const Icon(Icons.search),
            label: Text(l10n.expLook)),
      for (final (index, option) in options.indexed)
        CheckboxListTile(
            key: ValueKey('evidence-$index'),
            contentPadding: EdgeInsets.zero,
            title: Text(catalogue.text(option, locale)),
            value: chosen.contains(index),
            onChanged: (value) {
              final next = {...chosen};
              value == true ? next.add(index) : next.remove(index);
              save(checkpoint
                  .copyWith(puzzle: next.toList()..sort(), attempts: []));
            }),
      ProgressiveHint(
          key: const ValueKey('evidence-hint'),
          id: '${task['id']}-evidence',
          steps: catalogue.coachingSteps(question, locale),
          wrong: checkpoint.attempts.isNotEmpty,
          feedback: evidenceFeedback(question, chosen, catalogue, locale, l10n),
          hint: catalogue.text(question['hint'], locale)),
      FilledButton(
          key: const ValueKey('evidence-check'),
          onPressed: chosen.isEmpty
              ? null
              : () {
                  final expected = (question['answers']! as List<Object?>)
                      .cast<int>()
                      .toSet();
                  final correct = chosen.length == expected.length &&
                      chosen.containsAll(expected);
                  save(checkpoint.copyWith(
                      puzzle: chosen.toList()..sort(),
                      solved: correct,
                      attempts: correct ? [] : [1]));
                },
          child: Text(l10n.expCheckEvidence)),
    ]);
  }
}

class MatchingPuzzle extends ConsumerStatefulWidget {
  const MatchingPuzzle(
      {required this.task,
      required this.catalogue,
      required this.locale,
      required this.checkpoint,
      required this.save,
      super.key});
  final Map<String, Object?> task;
  final AdventureCatalogue catalogue;
  final String locale;
  final StoryCheckpoint checkpoint;
  final PuzzleSave save;
  @override
  ConsumerState<MatchingPuzzle> createState() => _MatchingPuzzleState();
}

class _MatchingPuzzleState extends ConsumerState<MatchingPuzzle> {
  int? selected;
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final left =
        (widget.task['left']! as List<Object?>).cast<Map<String, Object?>>();
    final right =
        (widget.task['right']! as List<Object?>).cast<Map<String, Object?>>();
    final solution = (widget.task['solution']! as List<Object?>).cast<int>();
    final pairs = widget.checkpoint.puzzle.length == left.length
        ? widget.checkpoint.puzzle
        : List.filled(left.length, -1);
    final illustrated =
        [...left, ...right].any((item) => item['picture_quest_id'] != null);
    Widget card(Map<String, Object?> item, String key, bool active, bool done,
        VoidCallback? press) {
      final picture = item['picture_quest_id'] == null
          ? null
          : ref
              .read(bundledContentProvider)
              .quest(item['picture_quest_id']! as String, widget.locale)
              ?.picture;
      return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: Semantics(
              selected: active,
              child: OutlinedButton(
                  key: ValueKey(key),
                  onPressed: press,
                  style: OutlinedButton.styleFrom(
                      minimumSize: Size.fromHeight(illustrated ? 180 : 104),
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      backgroundColor: active
                          ? Theme.of(context).colorScheme.primaryContainer
                          : done
                              ? Theme.of(context).colorScheme.secondaryContainer
                              : null),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    if (picture != null) ...[
                      Image.asset(picture.asset,
                          height: 80, fit: BoxFit.contain),
                      Text('${picture.author} · ${picture.license}',
                          style: Theme.of(context).textTheme.labelSmall),
                    ],
                    Text(widget.catalogue.text(item['label'], widget.locale),
                        textAlign: TextAlign.center),
                    if (done) const Icon(Icons.check),
                  ]))));
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(l10n.expMatchHelp),
      Text('${pairs.where((value) => value >= 0).length} / ${left.length}',
          key: const ValueKey('match-progress')),
      const SizedBox(height: AppSpacing.md),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
            child: Column(children: [
          for (final (index, item) in left.indexed)
            card(
                item,
                'match-left-$index',
                selected == index,
                pairs[index] >= 0,
                pairs[index] >= 0
                    ? null
                    : () => setState(() => selected = index))
        ])),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
            child: Column(children: [
          for (final (index, item) in right.indexed)
            card(
                item,
                'match-right-$index',
                false,
                pairs.contains(index),
                selected == null || pairs.contains(index)
                    ? null
                    : () async {
                        final current = selected!;
                        if (solution[current] != index) {
                          await widget
                              .save(widget.checkpoint.copyWith(attempts: [1]));
                          return;
                        }
                        final next = [...pairs]..[current] = index;
                        if (await widget.save(widget.checkpoint.copyWith(
                                puzzle: next,
                                attempts: [],
                                solved: next.every((value) => value >= 0))) &&
                            mounted) {
                          setState(() => selected = null);
                        }
                      })
        ])),
      ]),
      if (widget.checkpoint.attempts.isNotEmpty)
        Text(l10n.expMatchRetry, key: const ValueKey('match-retry')),
    ]);
  }
}

class DetailHuntImage extends StatelessWidget {
  const DetailHuntImage(
      {required this.task,
      required this.picture,
      required this.found,
      this.onPoint,
      this.cursor,
      super.key});
  final Map<String, Object?> task;
  final Picture picture;
  final int found;
  final void Function(Offset)? onPoint;
  final Offset? cursor;
  @override
  Widget build(BuildContext context) {
    final targets =
        (task['targets']! as List<Object?>).cast<Map<String, Object?>>();
    return Center(
        child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: AspectRatio(
                aspectRatio: (task['image_ratio']! as num).toDouble(),
                child: LayoutBuilder(
                  builder: (context, box) => GestureDetector(
                      key: const ValueKey('detail-hunt-image'),
                      onTapDown: onPoint == null
                          ? null
                          : (details) => onPoint!(Offset(
                              details.localPosition.dx / box.maxWidth,
                              details.localPosition.dy / box.maxHeight)),
                      child: Stack(children: [
                        Positioned.fill(
                            child:
                                Image.asset(picture.asset, fit: BoxFit.fill)),
                        for (final target in targets.take(found))
                          Builder(builder: (context) {
                            final rect =
                                (target['rect']! as List<Object?>).cast<num>();
                            return Positioned(
                                left: rect[0] * box.maxWidth,
                                top: rect[1] * box.maxHeight,
                                width: (rect[2] - rect[0]) * box.maxWidth,
                                height: (rect[3] - rect[1]) * box.maxHeight,
                                child: IgnorePointer(
                                    child: DecoratedBox(
                                        decoration: BoxDecoration(
                                            color: AppColors.palaceGreen
                                                .withValues(alpha: .2),
                                            border: Border.all(
                                                color: AppColors.palaceGold,
                                                width: 3)),
                                        child: const Icon(Icons.check,
                                            color: Colors.white))));
                          }),
                        if (cursor != null)
                          Positioned(
                              left: (cursor!.dx * box.maxWidth - 12)
                                  .clamp(0, math.max(0, box.maxWidth - 24)),
                              top: (cursor!.dy * box.maxHeight - 12)
                                  .clamp(0, math.max(0, box.maxHeight - 24)),
                              child: const IgnorePointer(
                                  child: Icon(Icons.add_circle_outline,
                                      color: Colors.white, size: 24))),
                      ])),
                ))));
  }
}

class DetailHuntPuzzle extends ConsumerStatefulWidget {
  const DetailHuntPuzzle(
      {required this.task,
      required this.catalogue,
      required this.locale,
      required this.checkpoint,
      required this.save,
      super.key});
  final Map<String, Object?> task;
  final AdventureCatalogue catalogue;
  final String locale;
  final StoryCheckpoint checkpoint;
  final PuzzleSave save;
  @override
  ConsumerState<DetailHuntPuzzle> createState() => _DetailHuntState();
}

class _DetailHuntState extends ConsumerState<DetailHuntPuzzle> {
  final focus = FocusNode();
  Offset cursor = const Offset(.5, .5);
  bool showCursor = false;
  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  void move(double x, double y) => setState(() {
        showCursor = true;
        cursor =
            Offset((cursor.dx + x).clamp(0, 1), (cursor.dy + y).clamp(0, 1));
      });
  Future<void> hit(Offset point) async {
    final targets =
        (widget.task['targets']! as List<Object?>).cast<Map<String, Object?>>();
    final found = widget.checkpoint.puzzle.length ~/ 2;
    final rect = (targets[found]['rect']! as List<Object?>).cast<num>();
    final x = (point.dx * 1000).round(), y = (point.dy * 1000).round();
    final correct = x >= rect[0] * 1000 &&
        x <= rect[2] * 1000 &&
        y >= rect[1] * 1000 &&
        y <= rect[3] * 1000;
    if (!correct) {
      await widget.save(widget.checkpoint.copyWith(attempts: [1]));
      return;
    }
    await widget.save(widget.checkpoint.copyWith(
        puzzle: [...widget.checkpoint.puzzle, x, y],
        attempts: [],
        solved: found + 1 == targets.length));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final targets =
        (widget.task['targets']! as List<Object?>).cast<Map<String, Object?>>();
    final found = widget.checkpoint.puzzle.length ~/ 2;
    final picture = ref
        .watch(bundledContentProvider)
        .quest(widget.task['picture_quest_id']! as String, widget.locale)!
        .picture!;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(
          '${found + 1} / ${targets.length} · ${widget.catalogue.text(targets[found]['label'], widget.locale)}',
          style: Theme.of(context).textTheme.titleLarge),
      Text(l10n.expHuntHelp),
      const SizedBox(height: AppSpacing.md),
      Focus(
          focusNode: focus,
          onKeyEvent: (_, event) {
            if (event is! KeyDownEvent) return KeyEventResult.ignored;
            if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
              move(-.025, 0);
            } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
              move(.025, 0);
            } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
              move(0, -.025);
            } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
              move(0, .025);
            } else if (event.logicalKey == LogicalKeyboardKey.enter ||
                event.logicalKey == LogicalKeyboardKey.space) {
              hit(cursor);
            } else {
              return KeyEventResult.ignored;
            }
            return KeyEventResult.handled;
          },
          child: Semantics(
              label:
                  widget.catalogue.text(targets[found]['label'], widget.locale),
              image: true,
              child: DetailHuntImage(
                  task: widget.task,
                  picture: picture,
                  found: found,
                  cursor: showCursor ? cursor : null,
                  onPoint: (point) {
                    focus.requestFocus();
                    hit(point);
                  }))),
      Text('${picture.author} · ${picture.license}',
          style: Theme.of(context).textTheme.bodySmall),
      ProgressiveHint(
          key: ValueKey('hunt-hint-$found'),
          id: '${widget.task['id']}-$found',
          steps: widget.catalogue.coachingSteps(widget.task, widget.locale),
          wrong: widget.checkpoint.attempts.isNotEmpty,
          hint: widget.catalogue.text(targets[found]['hint'], widget.locale)),
      if (widget.checkpoint.attempts.isNotEmpty)
        const SizedBox(key: ValueKey('hunt-hint')),
      ExpansionTile(title: Text(l10n.expPrecisionControls), children: [
        Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.center,
            children: [
              IconButton(
                  tooltip: l10n.territoryLookLeft,
                  onPressed: () => move(-.025, 0),
                  icon: const Icon(Icons.chevron_left)),
              IconButton(
                  tooltip: l10n.territoryLookUp,
                  onPressed: () => move(0, -.025),
                  icon: const Icon(Icons.keyboard_arrow_up)),
              IconButton(
                  tooltip: l10n.territoryLookDown,
                  onPressed: () => move(0, .025),
                  icon: const Icon(Icons.keyboard_arrow_down)),
              IconButton(
                  tooltip: l10n.territoryLookRight,
                  onPressed: () => move(.025, 0),
                  icon: const Icon(Icons.chevron_right)),
            ]),
        FilledButton(
            onPressed: () => hit(cursor), child: Text(l10n.expMarkDetail)),
      ]),
    ]);
  }
}

class MatchingSolution extends ConsumerWidget {
  const MatchingSolution(
      {required this.task,
      required this.catalogue,
      required this.locale,
      super.key});
  final Map<String, Object?> task;
  final AdventureCatalogue catalogue;
  final String locale;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget item(Map<String, Object?> data) {
      final picture = data['picture_quest_id'] == null
          ? null
          : ref
              .watch(bundledContentProvider)
              .quest(data['picture_quest_id']! as String, locale)
              ?.picture;
      return Column(children: [
        if (picture != null) ...[
          Image.asset(picture.asset, height: 100, fit: BoxFit.contain),
          Text('${picture.author} · ${picture.license}',
              style: Theme.of(context).textTheme.bodySmall),
        ],
        Text(catalogue.text(data['label'], locale)),
      ]);
    }

    final left = (task['left']! as List<Object?>).cast<Map<String, Object?>>();
    final right =
        (task['right']! as List<Object?>).cast<Map<String, Object?>>();
    final solution = (task['solution']! as List<Object?>).cast<int>();
    return Column(children: [
      for (final (index, data) in left.indexed)
        Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Row(children: [
              Expanded(child: item(data)),
              const Padding(
                  padding: EdgeInsets.all(AppSpacing.sm),
                  child: Icon(Icons.check)),
              Expanded(child: item(right[solution[index]])),
            ]))
    ]);
  }
}
