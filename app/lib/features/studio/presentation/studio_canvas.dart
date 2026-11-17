import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design/tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../application/studio_controller.dart';
import '../domain/studio_document.dart';
import 'studio_painter.dart';

StudioObject? studioHitTest(StudioDocument document, Offset point) {
  for (final object in document.objects.reversed) {
    final dx = (point.dx - object.x) * 1000;
    final dy = (point.dy - object.y) * 750;
    final x = dx * math.cos(object.angle) + dy * math.sin(object.angle);
    final y = -dx * math.sin(object.angle) + dy * math.cos(object.angle);
    if (x.abs() <= object.scale * 540 && y.abs() <= object.scale * 740) {
      return object;
    }
  }
  return null;
}

class StudioCanvas extends ConsumerStatefulWidget {
  const StudioCanvas(
      {required this.brush,
      required this.brushColor,
      required this.brushWidth,
      super.key});
  final bool brush;
  final int brushColor;
  final double brushWidth;
  @override
  ConsumerState<StudioCanvas> createState() => _StudioCanvasState();
}

class _StudioCanvasState extends ConsumerState<StudioCanvas> {
  final points = <StudioPoint>[];
  StudioObject? dragging;
  Offset? origin;
  Offset normalise(Offset point, Size size, StudioDocument document) {
    final rect = studioInterior(size, document.frame);
    return Offset(((point.dx - rect.left) / rect.width).clamp(0, 1),
        ((point.dy - rect.top) / rect.height).clamp(0, 1));
  }

  void finish({bool cancel = false}) {
    final controller = ref.read(studioControllerProvider.notifier);
    if (dragging != null) controller.endGesture(cancel: cancel);
    if (!cancel && points.isNotEmpty) {
      final document = ref.read(studioControllerProvider).requireValue.document;
      if (document.strokes.length < 80) {
        controller.change(document.copyWith(strokes: [
          ...document.strokes,
          StudioStroke(
              points: points,
              color: widget.brushColor,
              width: widget.brushWidth)
        ]));
      }
    }
    setState(() {
      points.clear();
      dragging = null;
      origin = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(studioControllerProvider).requireValue;
    final document = session.document;
    final controller = ref.read(studioControllerProvider.notifier);
    final palette = ref
        .watch(studioCatalogProvider)
        .palettes
        .firstWhere((p) => p.id == document.palette);
    return Semantics(
        label: AppL10n.of(context).activityStudioCanvasHelp,
        child: LayoutBuilder(builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          return GestureDetector(
              key: const ValueKey('studio-canvas'),
              onTapUp: (event) {
                final point = normalise(event.localPosition, size, document);
                if (widget.brush && document.strokes.length < 80) {
                  controller.change(document.copyWith(strokes: [
                    ...document.strokes,
                    StudioStroke(
                        points: [StudioPoint(point.dx, point.dy)],
                        color: widget.brushColor,
                        width: widget.brushWidth)
                  ]));
                } else if (!widget.brush) {
                  controller.select(studioHitTest(document, point)?.id);
                }
              },
              onPanStart: (event) {
                final point = normalise(event.localPosition, size, document);
                if (widget.brush) {
                  if (document.strokes.length < 80) {
                    setState(() => points.add(StudioPoint(point.dx, point.dy)));
                  }
                } else {
                  dragging = studioHitTest(document, point);
                  controller.select(dragging?.id);
                  if (dragging != null) {
                    origin = point;
                    controller.beginGesture();
                  }
                }
              },
              onPanUpdate: (event) {
                final point = normalise(event.localPosition, size, document);
                if (widget.brush && points.isNotEmpty && points.length < 512) {
                  if ((Offset(points.last.x, points.last.y) - point).distance >
                      .002) {
                    setState(() => points.add(StudioPoint(point.dx, point.dy)));
                  }
                } else if (dragging != null && origin != null) {
                  final moved = dragging!.copyWith(
                      x: (dragging!.x + point.dx - origin!.dx).clamp(.03, .97),
                      y: (dragging!.y + point.dy - origin!.dy).clamp(.06, .94));
                  controller.preview(document.copyWith(objects: [
                    for (final object in document.objects)
                      if (object.id == moved.id) moved else object
                  ]));
                }
              },
              onPanEnd: (_) => finish(),
              onPanCancel: () => finish(cancel: true),
              child: DecoratedBox(
                  decoration: const BoxDecoration(boxShadow: AppShadows.card),
                  child: Stack(fit: StackFit.expand, children: [
                    RepaintBoundary(
                        child: CustomPaint(
                            painter: StudioPainter(
                                document: document,
                                palette: palette,
                                liveStroke: points.isEmpty
                                    ? null
                                    : StudioStroke(
                                        points: points,
                                        color: widget.brushColor,
                                        width: widget.brushWidth)))),
                    if (!widget.brush && session.selected != null)
                      IgnorePointer(
                          child: CustomPaint(
                              painter: _SelectionPainter(
                                  document: document,
                                  selected: session.selected!)))
                  ])));
        }));
  }
}

class _SelectionPainter extends CustomPainter {
  _SelectionPainter({required this.document, required this.selected});
  final StudioDocument document;
  final String selected;
  @override
  void paint(Canvas canvas, Size size) {
    final matching = document.objects.where((o) => o.id == selected);
    if (matching.isEmpty) return;
    final object = matching.first;
    final rect = studioInterior(size, document.frame);
    canvas.translate(
        rect.left + object.x * rect.width, rect.top + object.y * rect.height);
    canvas.scale(rect.width / 1000, rect.height / 750);
    canvas.rotate(object.angle);
    canvas.scale(object.scale * 10);
    const bounds = Rect.fromLTWH(-54, -74, 108, 148);
    canvas.drawRRect(
        RRect.fromRectAndRadius(bounds, const Radius.circular(5)),
        Paint()
          ..color = AppColors.goldLight
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2);
    for (final point in [
      bounds.topLeft,
      bounds.topRight,
      bounds.bottomLeft,
      bounds.bottomRight
    ]) {
      canvas.drawCircle(point, 3, Paint()..color = AppColors.palaceGold);
    }
  }

  @override
  bool shouldRepaint(_SelectionPainter old) =>
      old.document != document || old.selected != selected;
}
