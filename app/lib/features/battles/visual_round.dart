import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../design/story_widgets.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';

/// Restore uses the same square crop for the board and each loose tile.
/// Flash shows the whole painting once, then three centre details.
class VisualRound extends ConsumerStatefulWidget {
  const VisualRound(
      {super.key,
      required this.round,
      required this.picture,
      required this.practice,
      required this.onAnswer});
  final BattleRound round;
  final Picture picture;
  final bool practice;
  final ValueChanged<int>? onAnswer;

  @override
  ConsumerState<VisualRound> createState() => _VisualRoundState();
}

class _VisualRoundState extends ConsumerState<VisualRound> {
  Timer? _preview;
  int? _selected;

  @override
  void initState() {
    super.initState();
    final round = widget.round;
    if (round.format == BattleFormat.flash && round.previewMs > 0) {
      _preview = Timer(Duration(milliseconds: round.previewMs), () {
        setState(() => _preview = null);
      });
    }
  }

  @override
  void dispose() {
    _preview?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final round = widget.round;
    final l = AppL10n.of(context);
    final text = Theme.of(context).textTheme;
    final restore = round.format == BattleFormat.restore;
    final catalogue = ref.watch(bundledContentProvider);
    final locale = ref.watch(localeProvider);
    final assets = restore
        ? List.filled(round.tiles.length, widget.picture.asset)
        : [
            for (final file in round.pictureChoices)
              catalogue.pictureByFile(file, locale)?.asset
          ];
    final height = MediaQuery.sizeOf(context).height;
    return AppCard(
        padding: const EdgeInsets.all(10),
        child: Column(children: [
          if (!widget.practice)
            Text(l.battleRound(round.index + 1), style: text.labelLarge),
          Text(_preview != null ? l.arenaMemorize : round.prompt,
              textAlign: TextAlign.center, style: text.titleMedium),
          const SizedBox(height: 10),
          if (_preview != null) ...[
            SizedBox(
                height: (height * .36).clamp(170.0, 320.0),
                child: Image.asset(widget.picture.asset,
                    fit: BoxFit.contain, excludeFromSemantics: true)),
            const SizedBox(height: 8),
            TweenAnimationBuilder<double>(
                tween: Tween(begin: 1, end: 0),
                duration: Duration(milliseconds: round.previewMs),
                builder: (context, value, _) => LinearProgressIndicator(
                    value: value, color: AppColors.palaceGold)),
          ] else ...[
            if (restore && round.gap != null) ...[
              LayoutBuilder(builder: (context, box) {
                final side =
                    math.min(box.maxWidth, (height * .26).clamp(144.0, 252.0));
                final gap = round.gap!;
                return SizedBox.square(
                    dimension: side,
                    child: Stack(fit: StackFit.expand, children: [
                      Image.asset(widget.picture.asset,
                          fit: BoxFit.cover, excludeFromSemantics: true),
                      Positioned(
                          left: (gap % 3) * side / 3,
                          top: (gap ~/ 3) * side / 3,
                          width: side / 3,
                          height: side / 3,
                          child: DecoratedBox(
                              decoration: BoxDecoration(
                                  color: StoryLayout.night,
                                  border: Border.all(
                                      color: AppColors.palaceGold, width: 3)),
                              child: Center(
                                  child: Text('?',
                                      style: text.headlineMedium?.copyWith(
                                          color: AppColors.palaceGold)))))
                    ]));
              }),
              const SizedBox(height: 12),
            ],
            ConstrainedBox(
                constraints: BoxConstraints(maxWidth: restore ? 336 : 480),
                child: Row(children: [
                  for (final (i, asset) in assets.indexed)
                    Expanded(
                        child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: Material(
                                color: _selected == i
                                    ? AppColors.palaceGold
                                    : StoryLayout.night,
                                child: InkWell(
                                    key: ValueKey('picture-choice-$i'),
                                    onTap: widget.onAnswer == null ||
                                            _selected != null
                                        ? null
                                        : () {
                                            setState(() => _selected = i);
                                            widget.onAnswer!(i);
                                          },
                                    child: Padding(
                                        padding: const EdgeInsets.all(3),
                                        child: Column(children: [
                                          AspectRatio(
                                              aspectRatio: 1,
                                              child: asset == null
                                                  ? Text(l.arenaMissing)
                                                  : PaintingTile(
                                                      asset: asset,
                                                      cell: restore
                                                          ? round.tiles[i]
                                                          : 4)),
                                          Text(round.options[i],
                                              style: text.titleMedium?.copyWith(
                                                  color: _selected == i
                                                      ? AppColors.ink
                                                      : Colors.white))
                                        ])))))),
                ])),
          ],
        ]));
  }
}

class PaintingTile extends StatelessWidget {
  const PaintingTile({super.key, required this.asset, required this.cell});
  final String asset;
  final int cell;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final size = box.maxWidth;
        return Stack(children: [
          Positioned(
              left: -(cell % 3) * size,
              top: -(cell ~/ 3) * size,
              width: size * 3,
              height: size * 3,
              child: Image.asset(asset,
                  fit: BoxFit.cover, excludeFromSemantics: true))
        ]);
      });
}
