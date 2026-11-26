import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../design/tokens.dart';
import '../story/domain/story.dart';
import '../pixel_trial/pixel_art.dart';
import 'game_controller.dart';
import 'task_feedback.dart';

/// The original asset is never modified. The game copy is a labelled UI layer.
class DifferenceCopy extends ConsumerWidget {
  const DifferenceCopy({required this.task, required this.altered, super.key});
  final Map<String, Object?> task;
  final bool altered;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider), l10n = AppL10n.of(context);
    final picture = ref
        .watch(bundledContentProvider)
        .quest(task['picture_quest_id']! as String, locale)!
        .picture!;
    final rect = (task['rect']! as List<Object?>).cast<num>();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(altered ? l10n.changesCopy : l10n.changesOriginal,
          style: Theme.of(context).textTheme.titleMedium),
      Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AspectRatio(
                  aspectRatio: (task['image_ratio'] as num? ?? .8).toDouble(),
                  child: LayoutBuilder(
                      builder: (context, box) =>
                          Stack(fit: StackFit.expand, children: [
                            Transform(
                                alignment: Alignment.center,
                                transform: Matrix4.rotationY(
                                    altered && task['variant'] == 'mirror'
                                        ? math.pi
                                        : 0),
                                child: Image.asset(picture.asset,
                                    fit: BoxFit.fill)),
                            if (altered && task['variant'] == 'cover')
                              Positioned(
                                  left: box.maxWidth * rect[0],
                                  top: box.maxHeight * rect[1],
                                  width: box.maxWidth * (rect[2] - rect[0]),
                                  height: box.maxHeight * (rect[3] - rect[1]),
                                  child: ColoredBox(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primaryContainer,
                                      child: Icon(Icons.pets,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onPrimaryContainer))),
                          ]))))),
      Text('${picture.author} · ${picture.license}',
          style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}

class DifferencePuzzle extends ConsumerStatefulWidget {
  const DifferencePuzzle(
      {required this.task,
      required this.checkpoint,
      required this.save,
      super.key});
  final Map<String, Object?> task;
  final StoryCheckpoint checkpoint;
  final Future<bool> Function(StoryCheckpoint) save;
  @override
  ConsumerState<DifferencePuzzle> createState() => _DifferencePuzzleState();
}

class _DifferencePuzzleState extends ConsumerState<DifferencePuzzle> {
  bool peeking = false, busy = false;
  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context),
        catalogue = ref.watch(adventureCatalogueProvider);
    final locale = ref.watch(localeProvider);
    final ready = widget.checkpoint.puzzle.contains(-1);
    final question = (widget.task['questions']! as List<Object?>).first!
        as Map<String, Object?>;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      DifferenceCopy(task: widget.task, altered: ready && !peeking),
      const SizedBox(height: AppSpacing.md),
      if (!ready)
        FilledButton(
            key: const ValueKey('changes-ready'),
            onPressed: busy
                ? null
                : () async {
                    setState(() => busy = true);
                    await widget.save(widget.checkpoint.copyWith(puzzle: [-1]));
                    if (mounted) setState(() => busy = false);
                  },
            child: Text(l10n.changesReady))
      else ...[
        TextButton(
            key: const ValueKey('changes-peek'),
            onPressed: () => setState(() => peeking = !peeking),
            child: Text(peeking ? l10n.changesBackCopy : l10n.changesPeek)),
        Text(catalogue.text(question['prompt'], locale),
            style: Theme.of(context).textTheme.headlineSmall),
        for (final (index, option)
            in (question['options']! as List<Object?>).indexed)
          Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: OutlinedButton(
                  key: ValueKey('changes-answer-$index'),
                  onPressed: busy || widget.checkpoint.attempts.contains(index)
                      ? null
                      : () async {
                          setState(() => busy = true);
                          await widget.save(widget.checkpoint.copyWith(
                              puzzle:
                                  index == question['answer'] ? [index] : [-1],
                              attempts: index == question['answer']
                                  ? []
                                  : [...widget.checkpoint.attempts, index],
                              solved: index == question['answer']));
                          if (mounted) setState(() => busy = false);
                        },
                  child: Text(catalogue.text(option, locale)))),
        ProgressiveHint(
            id: '${widget.task['id']}-changes',
            wrong: widget.checkpoint.attempts.isNotEmpty,
            hint: l10n.changesTryAgain),
        if (widget.checkpoint.attempts.isNotEmpty)
          Row(children: [
            PixelVasily(
                size: 80,
                motion: VasilyMotion.inspecting,
                loop: false,
                skin: ref.watch(cachedVasilySkinProvider)),
            Expanded(child: Text(l10n.changesTryAgain))
          ]),
      ],
    ]);
  }
}
