import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/models.dart';
import '../../design/tokens.dart';
import '../../l10n/app_localizations.dart';
import 'restoration.dart';

class RestorerCanvas extends ConsumerWidget {
  const RestorerCanvas(this.file, this.picture, {super.key});
  final String file;
  final Picture picture;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(restorationProvider(file));
    final controller = ref.read(restorationProvider(file).notifier);
    final l = AppL10n.of(context);
    final art = Image.asset(picture.asset, fit: BoxFit.cover);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Center(
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      color: AppColors.ink,
                      border: Border.all(
                          width: AppSpacing.xs, color: AppColors.palaceGold)),
                  child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: AspectRatio(
                          aspectRatio: 0.8,
                          child: Stack(fit: StackFit.expand, children: [
                            if (!state.coloured || state.before)
                              ColorFiltered(
                                  colorFilter: const ColorFilter.mode(
                                      AppColors.muted, BlendMode.saturation),
                                  child: art)
                            else if (state.done)
                              Image.asset(picture.asset, fit: BoxFit.contain)
                            else
                              art,
                            if (!state.clean || state.before)
                              _Dust(state.before ? const {} : state.cleaned,
                                  controller),
                            if (state.coloured && !state.done)
                              for (final i in state.holes.skip(state.repaired))
                                FractionallySizedBox(
                                    widthFactor: 1 / 3,
                                    heightFactor: 1 / 4,
                                    alignment: _alignment(i),
                                    child: Container(
                                        decoration: BoxDecoration(
                                            color: AppColors.ink,
                                            border: Border.all(
                                                color: i ==
                                                        state.holes[
                                                            state.repaired]
                                                    ? AppColors.palaceGold
                                                    : AppColors.muted,
                                                width: AppSpacing.xs)),
                                        child: i == state.holes[state.repaired]
                                            ? const Icon(
                                                Icons.extension_outlined,
                                                color: AppColors.palaceGold)
                                            : null))
                          ])))))),
      const SizedBox(height: AppSpacing.sm),
      if (!state.clean)
        FilledButton.icon(
            key: const ValueKey('brush-row'),
            onPressed: controller.row,
            icon: const Icon(Icons.brush),
            label: Text(l.profileRestoreRow))
      else if (state.done)
        OutlinedButton.icon(
            key: const ValueKey('compare'),
            onPressed: controller.compare,
            icon: const Icon(Icons.compare),
            label: Text(
                state.before ? l.profileRestoreAfter : l.profileRestoreBefore))
      else ...[
        if (!state.coloured)
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Flexible(child: Text(l.profileRestoreSample)),
            const SizedBox(width: AppSpacing.sm),
            SizedBox(width: 64, height: 64, child: _Piece(art, 4))
          ]),
        if (state.missed)
          Semantics(
              liveRegion: true,
              child: Text(l.profileRestoreMiss, textAlign: TextAlign.center)),
        const SizedBox(height: AppSpacing.sm),
        Row(children: [
          for (final (position, index) in state.choices.indexed)
            Expanded(
                child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                    child: OutlinedButton(
                        key: ValueKey(
                            '${state.coloured ? "piece" : "tone"}-$index'),
                        style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.all(AppSpacing.xs)),
                        onPressed: () => controller.choose(index),
                        child: Column(children: [
                          AspectRatio(
                              aspectRatio: state.coloured ? 0.8 * 4 / 3 : 0.8,
                              child: state.coloured
                                  ? _Piece(art, index)
                                  : _Tone(art, index)),
                          Text(l.profileRestoreChoice(position + 1),
                              textAlign: TextAlign.center)
                        ]))))
        ])
      ]
    ]);
  }
}

Alignment _alignment(int index) =>
    Alignment((index % 3) - 1.0, (index ~/ 3) * 2 / 3 - 1);

class _Piece extends StatelessWidget {
  const _Piece(this.art, this.index);
  final Widget art;
  final int index;
  @override
  Widget build(BuildContext context) => ClipRect(
      child: FractionallySizedBox(
          widthFactor: 3,
          heightFactor: 4,
          alignment: _alignment(index),
          child: art));
}

class _Tone extends StatelessWidget {
  const _Tone(this.art, this.index);
  final Widget art;
  final int index;
  @override
  Widget build(BuildContext context) {
    if (index == 0) return art;
    return ColorFiltered(
        colorFilter: ColorFilter.mode(
            (index == 1 ? AppColors.palaceGreen : AppColors.palaceGold)
                .withValues(alpha: 0.72),
            BlendMode.color),
        child: art);
  }
}

class _Dust extends StatelessWidget {
  const _Dust(this.cleaned, this.controller);
  final Set<int> cleaned;
  final RestorationController controller;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        void wipe(Offset point) =>
            controller.brush(point.dx / box.maxWidth, point.dy / box.maxHeight);
        return GestureDetector(
            key: const ValueKey('dust'),
            behavior: HitTestBehavior.opaque,
            onTapDown: (event) => wipe(event.localPosition),
            onPanUpdate: (event) => wipe(event.localPosition),
            child: Column(children: [
              for (int row = 0; row < dustRows; row++)
                Expanded(
                    child: Row(children: [
                  for (int col = 0; col < dustColumns; col++)
                    Expanded(child: _DustCell(row * dustColumns + col, cleaned))
                ]))
            ]));
      });
}

class _DustCell extends StatelessWidget {
  const _DustCell(this.index, this.cleaned);
  final int index;
  final Set<int> cleaned;
  @override
  Widget build(BuildContext context) {
    if (cleaned.contains(index)) return const SizedBox.expand();
    return ColoredBox(
        color: AppColors.goldLight
            .withValues(alpha: 0.40 + (index * 37 % 13) / 50),
        child: Center(
            child: Icon(Icons.grain,
                size: AppSpacing.md,
                color: AppColors.ink.withValues(alpha: 0.35))));
  }
}
