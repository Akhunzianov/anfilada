import 'package:material_ui/material_ui.dart';
import '../../../core/models.dart';
import '../../../design/tokens.dart';
import '../../../design/story_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/story.dart';

typedef SaveInteraction = Future<bool> Function(StoryCheckpoint);

class StoryInteractionTask extends StatefulWidget {
  const StoryInteractionTask(
      {required this.kind,
      required this.data,
      required this.checkpoint,
      required this.save,
      this.picture,
      super.key});
  final StoryTaskKind kind;
  final StoryInteraction data;
  final StoryCheckpoint checkpoint;
  final SaveInteraction save;
  final Picture? picture;
  @override
  State<StoryInteractionTask> createState() => _StoryInteractionTaskState();
}

class _StoryInteractionTaskState extends State<StoryInteractionTask> {
  int? selected;
  late bool hidden = widget.checkpoint.puzzle.isNotEmpty;
  IconData symbolIcon(int index) =>
      switch (index) { 0 => Icons.pets, 1 => Icons.key, _ => Icons.star };
  List<int> get arrangement => widget.checkpoint.puzzle.isEmpty
      ? widget.data.initial
      : widget.checkpoint.puzzle;
  bool matches(List<int> values) =>
      values.length == widget.data.solution.length &&
      values.indexed
          .every((entry) => entry.$2 == widget.data.solution[entry.$1]);
  Future<void> swap(int first, int second) async {
    final next = [...arrangement];
    final value = next[first];
    next[first] = next[second];
    next[second] = value;
    setState(() => selected = null);
    await widget.save(widget.checkpoint.copyWith(
        puzzle: next,
        attempts: [],
        solved: widget.kind == StoryTaskKind.mosaic && matches(next)));
  }

  Future<void> symbol(int value) async {
    final next = [...widget.checkpoint.puzzle, value];
    if (value != widget.data.solution[next.length - 1]) {
      await widget.save(widget.checkpoint.copyWith(puzzle: [], attempts: [1]));
    } else {
      await widget.save(widget.checkpoint
          .copyWith(puzzle: next, attempts: [], solved: matches(next)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final colors = Theme.of(context).colorScheme;
    final data = widget.data;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.checkpoint.attempts.isNotEmpty)
        Semantics(
            liveRegion: true,
            child:
                Text(l10n.commonRetry, style: TextStyle(color: colors.error))),
      if (widget.kind == StoryTaskKind.pattern) ...[
        if (!hidden) ...[
          Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: [
            for (final (index, symbol) in data.solution.indexed)
              Chip(
                  avatar: Icon(symbolIcon(symbol)),
                  label: Text('${index + 1}. ${data.labels[symbol]}'))
          ]),
          FilledButton(
              key: const ValueKey('pattern-ready'),
              onPressed: () => setState(() => hidden = true),
              child: Text(l10n.storyPuzzleRemember)),
        ] else ...[
          Text('${widget.checkpoint.puzzle.length} / ${data.solution.length}',
              textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.md),
          for (var index = 0; index < data.labels.length; index++)
            Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: OutlinedButton(
                    key: ValueKey('pattern-symbol-$index'),
                    onPressed: () => symbol(index),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(symbolIcon(index)),
                          const SizedBox(width: AppSpacing.sm),
                          Flexible(child: Text(data.labels[index]))
                        ]))),
          TextButton(
              onPressed: () => setState(() => hidden = false),
              child: Text(l10n.storyPuzzleLookAgain)),
        ],
      ],
      if (widget.kind == StoryTaskKind.order) ...[
        ReorderableListView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          onReorderItem: (oldIndex, newIndex) async {
            final next = [...arrangement];
            next.insert(newIndex, next.removeAt(oldIndex));
            await widget
                .save(widget.checkpoint.copyWith(puzzle: next, attempts: []));
          },
          children: [
            for (var slot = 0; slot < arrangement.length; slot++)
              Card(
                  key: ValueKey('order-item-${arrangement[slot]}'),
                  child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Row(children: [
                        ReorderableDragStartListener(
                            index: slot,
                            child: const Icon(Icons.drag_indicator)),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(child: Text(data.labels[arrangement[slot]])),
                        Column(children: [
                          IconButton(
                              key: ValueKey('order-up-$slot'),
                              tooltip: l10n.storyPuzzleUp,
                              onPressed:
                                  slot == 0 ? null : () => swap(slot, slot - 1),
                              icon: const Icon(Icons.arrow_upward)),
                          IconButton(
                              key: ValueKey('order-down-$slot'),
                              tooltip: l10n.storyPuzzleDown,
                              onPressed: slot == arrangement.length - 1
                                  ? null
                                  : () => swap(slot, slot + 1),
                              icon: const Icon(Icons.arrow_downward)),
                        ]),
                      ])))
          ],
        ),
        FilledButton(
            key: const ValueKey('order-check'),
            onPressed: () => widget.save(widget.checkpoint.copyWith(
                puzzle: arrangement,
                solved: matches(arrangement),
                attempts: matches(arrangement) ? [] : [1])),
            child: Text(l10n.storyPuzzleCheck)),
      ],
      if (widget.kind == StoryTaskKind.mosaic && widget.picture != null) ...[
        Center(
            child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: StoryLayout.detailWidth),
                child: GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: AppSpacing.xs,
                    crossAxisSpacing: AppSpacing.xs,
                    children: [
                      for (var slot = 0; slot < 4; slot++)
                        DragTarget<int>(
                          onWillAcceptWithDetails: (details) =>
                              details.data != slot,
                          onAcceptWithDetails: (details) =>
                              swap(details.data, slot),
                          builder: (context, candidates, rejected) =>
                              LongPressDraggable<int>(
                                  data: slot,
                                  feedback: Material(
                                      color: colors.primaryContainer,
                                      child: Padding(
                                          padding: const EdgeInsets.all(
                                              AppSpacing.md),
                                          child: Text('${slot + 1}'))),
                                  child: Semantics(
                                      label: l10n.storyPuzzlePiece(slot + 1),
                                      selected: selected == slot,
                                      child: InkWell(
                                        key: ValueKey('mosaic-tile-$slot'),
                                        onTap: () {
                                          if (selected == null) {
                                            setState(() => selected = slot);
                                          } else if (selected == slot) {
                                            setState(() => selected = null);
                                          } else {
                                            swap(selected!, slot);
                                          }
                                        },
                                        child: Container(
                                            padding: const EdgeInsets.all(
                                                AppSpacing.xs),
                                            color: selected == slot ||
                                                    candidates.isNotEmpty
                                                ? colors.primary
                                                : colors.outlineVariant,
                                            child: ExcludeSemantics(child:
                                                ClipRect(child: LayoutBuilder(
                                                    builder:
                                                        (context, constraints) {
                                              final edge = constraints.maxWidth;
                                              final piece = arrangement[slot];
                                              return OverflowBox(
                                                  alignment: Alignment.topLeft,
                                                  minWidth: edge * 2,
                                                  maxWidth: edge * 2,
                                                  minHeight: edge * 2,
                                                  maxHeight: edge * 2,
                                                  child: Transform.translate(
                                                      offset: Offset(
                                                          -(piece % 2) * edge,
                                                          -(piece ~/ 2) * edge),
                                                      child: Image.asset(
                                                          widget.picture!.asset,
                                                          width: edge * 2,
                                                          height: edge * 2,
                                                          fit: BoxFit.cover)));
                                            })))),
                                      ))),
                        ),
                    ]))),
        const SizedBox(height: AppSpacing.sm),
        Text('${widget.picture!.author} · ${widget.picture!.license}',
            style: Theme.of(context).textTheme.bodySmall),
      ],
    ]);
  }
}
