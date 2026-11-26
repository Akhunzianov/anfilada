import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models.dart';
import '../../core/progress_sync.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../l10n/app_localizations.dart';
import '../activities/image_similarity.dart';
import '../studio/domain/studio_document.dart';
import 'copy_controller.dart';
import 'review_providers.dart';

const copyColors = [AppColors.ink, AppColors.card, ...AppColors.questOptions];

class CopyScreen extends ConsumerStatefulWidget {
  const CopyScreen({super.key});
  @override
  ConsumerState<CopyScreen> createState() => _CopyScreenState();
}

class _CopyScreenState extends ConsumerState<CopyScreen> {
  Picture? selected;
  int color = 0;
  double width = .01;
  bool hideReference = false;
  bool busy = false;
  bool saveError = false;
  double? score;
  final points = <StudioPoint>[];

  void choose(Picture picture) {
    setState(() {
      selected = picture;
      saveError = false;
    });
  }

  Future<void> saveStroke() async {
    final picture = selected;
    if (picture == null || points.isEmpty || busy) return;
    final stroke = StudioStroke(
      points: List.of(points),
      color: color,
      width: width,
    );
    setState(() {
      busy = true;
      points.clear();
      score = null;
    });
    try {
      final current =
          ref.read(copyControllerProvider(picture.asset)).requireValue;
      final saved = await ref
          .read(copyControllerProvider(picture.asset).notifier)
          .change([...current.strokes, stroke]);
      if (mounted) setState(() => saveError = !saved);
    } catch (_) {
      if (mounted) setState(() => saveError = true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppL10n.of(context).activityStudioSaveError)),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> evaluate() async {
    final picture = selected;
    if (picture == null || busy) return;
    setState(() => busy = true);
    ui.Image? reference;
    ui.Image? drawing;
    ui.Picture? rendered;
    try {
      final data = await rootBundle.load(picture.asset);
      reference = await decodeComparisonImage(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      final document =
          ref.read(copyControllerProvider(picture.asset)).requireValue;
      final recorder = ui.PictureRecorder();
      CopyPainter(
        document.strokes,
      ).paint(Canvas(recorder), const Size(240, 240));
      rendered = recorder.endRecording();
      drawing = await rendered.toImage(240, 240);
      final Uint8List original = await imageSamples(reference);
      final result = document.strokes.isEmpty
          ? 0.0
          : imageSimilarity(original, await imageSamples(drawing));
      await ref.read(recordProgressProvider)('copy', picture.asset, result);
      if (mounted) setState(() => score = result);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppL10n.of(context).activityImageError)),
        );
      }
    } finally {
      reference?.dispose();
      drawing?.dispose();
      rendered?.dispose();
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    final deck = ref.watch(reviewDeckProvider);
    final picture = selected;
    return PopScope(
      canPop: !busy && !saveError,
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.activityCopyTitle)),
        body: picture == null
            ? deck.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => AppEmptyState(message: l10n.reviewLoadFailed),
                data: (cards) {
                  final pictures = {
                    for (final card in cards)
                      if (card.picture != null)
                        card.picture!.asset: card.picture!,
                  }.values;
                  if (pictures.isEmpty) {
                    return AppEmptyState(message: l10n.reviewEmpty);
                  }
                  return ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Text(l10n.activityCopyIntro),
                      ),
                      for (final item in pictures)
                        ListTile(
                          leading: Image.asset(
                            item.asset,
                            width: AppSpacing.xl * 2,
                          ),
                          title: Text(item.caption),
                          onTap: busy ? null : () => choose(item),
                        ),
                    ],
                  );
                },
              )
            : ref.watch(copyControllerProvider(picture.asset)).when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, __) => AppEmptyState(
                    message: l10n.activityStudioLoadError,
                    retryLabel: l10n.commonRetry,
                    onRetry: () =>
                        ref.invalidate(copyControllerProvider(picture.asset)),
                  ),
                  data: (document) => ListView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    children: [
                      Text(
                        picture.caption,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (saveError)
                        OutlinedButton.icon(
                          icon: const Icon(Icons.sync_problem),
                          label: Text(l10n.activityStudioSaveError),
                          onPressed: busy
                              ? null
                              : () async {
                                  setState(() => busy = true);
                                  try {
                                    final saved = await ref
                                        .read(
                                          copyControllerProvider(
                                            picture.asset,
                                          ).notifier,
                                        )
                                        .retry();
                                    if (mounted) {
                                      setState(() => saveError = !saved);
                                    }
                                  } catch (_) {
                                    if (mounted) {
                                      setState(() => saveError = true);
                                    }
                                  } finally {
                                    if (mounted) setState(() => busy = false);
                                  }
                                },
                        ),
                      SwitchListTile(
                        title: Text(l10n.activityCopyMemory),
                        value: hideReference,
                        onChanged: busy
                            ? null
                            : (value) => setState(() => hideReference = value),
                      ),
                      if (!hideReference)
                        SizedBox(
                          height: AppSpacing.xl * 6,
                          child: Image.asset(
                            picture.asset,
                            fit: BoxFit.contain,
                            semanticLabel: picture.caption,
                          ),
                        ),
                      Text(
                        '${picture.author} · ${picture.license}',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      Text(
                        l10n.activityCopyCanvas,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      SizedBox(
                          height: MediaQuery.sizeOf(context).height * .55,
                          child: Center(
                              child: AspectRatio(
                            aspectRatio: ref
                                    .watch(copyReferenceRatioProvider(
                                        picture.asset))
                                    .valueOrNull ??
                                1,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                void add(Offset position) {
                                  if (busy ||
                                      points.length >= 512 ||
                                      document.strokes.length >= 80) {
                                    return;
                                  }
                                  setState(
                                    () => points.add(
                                      StudioPoint(
                                        (position.dx / constraints.maxWidth)
                                            .clamp(0, 1),
                                        (position.dy / constraints.maxHeight)
                                            .clamp(0, 1),
                                      ),
                                    ),
                                  );
                                }

                                return GestureDetector(
                                  key: const ValueKey('copy-canvas'),
                                  onPanStart: (details) =>
                                      add(details.localPosition),
                                  onPanUpdate: (details) =>
                                      add(details.localPosition),
                                  onPanEnd: (_) => saveStroke(),
                                  onPanCancel: () => setState(points.clear),
                                  onTapUp: (details) {
                                    add(details.localPosition);
                                    saveStroke();
                                  },
                                  child: CustomPaint(
                                    painter: CopyPainter([
                                      ...document.strokes,
                                      if (points.isNotEmpty)
                                        StudioStroke(
                                          points: List.of(points),
                                          color: color,
                                          width: width,
                                        ),
                                    ]),
                                  ),
                                );
                              },
                            ),
                          ))),
                      Wrap(
                        spacing: AppSpacing.sm,
                        children: [
                          for (var index = 0;
                              index < copyColors.length;
                              index++)
                            IconButton(
                              tooltip: l10n.activityCopyColor(index + 1),
                              onPressed: busy
                                  ? null
                                  : () => setState(() => color = index),
                              icon: Icon(
                                color == index
                                    ? Icons.radio_button_checked
                                    : Icons.circle,
                                color: copyColors[index],
                              ),
                            ),
                        ],
                      ),
                      Slider(
                        value: width,
                        min: .002,
                        max: .025,
                        label: l10n.activityStudioBrushSize,
                        onChanged: busy
                            ? null
                            : (value) => setState(() => width = value),
                      ),
                      if (document.strokes.length >= 80)
                        Text(l10n.activityStudioStrokeLimit),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.undo),
                        label: Text(l10n.activityStudioUndo),
                        onPressed: busy || document.strokes.isEmpty
                            ? null
                            : () async {
                                setState(() {
                                  busy = true;
                                  score = null;
                                });
                                try {
                                  final saved = await ref
                                      .read(
                                        copyControllerProvider(
                                          picture.asset,
                                        ).notifier,
                                      )
                                      .change(
                                        document.strokes
                                            .take(document.strokes.length - 1)
                                            .toList(),
                                      );
                                  if (mounted) {
                                    setState(() => saveError = !saved);
                                  }
                                } catch (_) {
                                  if (mounted) {
                                    setState(() => saveError = true);
                                  }
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(
                                      context,
                                    ).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          l10n.activityStudioSaveError,
                                        ),
                                      ),
                                    );
                                  }
                                } finally {
                                  if (mounted) setState(() => busy = false);
                                }
                              },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      FilledButton(
                        onPressed:
                            busy || document.strokes.isEmpty ? null : evaluate,
                        child: Text(
                          busy
                              ? l10n.activityStudioSaving
                              : l10n.activityCopyEvaluate,
                        ),
                      ),
                      if (score != null)
                        Text(
                          l10n.activitySimilarity(score!.round()),
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      Text(l10n.activitySimilarityHint),
                      TextButton(
                        onPressed: busy || saveError
                            ? null
                            : () => setState(() {
                                  selected = null;
                                  score = null;
                                  points.clear();
                                }),
                        child: Text(l10n.activityCopyChoose),
                      ),
                    ],
                  ),
                ),
      ),
    );
  }
}

class CopyPainter extends CustomPainter {
  CopyPainter(this.strokes);
  final List<StudioStroke> strokes;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.card);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (final stroke in strokes) {
      final paint = Paint()
        ..color = copyColors[stroke.color]
        ..strokeWidth = stroke.width * size.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      final first = stroke.points.first;
      if (stroke.points.length == 1) {
        canvas.drawCircle(
          Offset(first.x * size.width, first.y * size.height),
          paint.strokeWidth / 2,
          Paint()..color = paint.color,
        );
      } else {
        final path = Path()
          ..moveTo(first.x * size.width, first.y * size.height);
        for (final point in stroke.points.skip(1)) {
          path.lineTo(point.x * size.width, point.y * size.height);
        }
        canvas.drawPath(path, paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(CopyPainter oldDelegate) => oldDelegate.strokes != strokes;
}
