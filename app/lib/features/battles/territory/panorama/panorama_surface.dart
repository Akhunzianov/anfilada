import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../design/tokens.dart';
import '../../../../l10n/app_localizations.dart';
import 'panorama_camera.dart';

class PanoramaExit {
  const PanoramaExit(this.target, this.yaw, this.pitch);
  final int target;
  final double yaw, pitch;
}

class PanoramaSurface extends StatefulWidget {
  const PanoramaSurface(
      {required this.image,
      this.cubeAtlas = false,
      this.initialYaw = 0,
      this.exits = const [],
      this.onMove,
      super.key});

  final ui.Image image;
  final bool cubeAtlas;
  final double initialYaw;
  final List<PanoramaExit> exits;
  final ValueChanged<int>? onMove;

  @override
  State<PanoramaSurface> createState() => _PanoramaSurfaceState();
}

class _PanoramaSurfaceState extends State<PanoramaSurface> {
  ui.FragmentShader? _shader;
  bool _failed = false;
  PanoramaCamera _camera = PanoramaCamera();
  PanoramaCamera _gestureStart = PanoramaCamera();
  Offset _gestureOrigin = Offset.zero;

  @override
  void initState() {
    super.initState();
    _camera = PanoramaCamera(yaw: widget.initialYaw);
    _load();
  }

  Future<void> _load() async {
    try {
      final program =
          await ui.FragmentProgram.fromAsset('shaders/panorama.frag');
      if (!mounted) return;
      setState(() => _shader = program.fragmentShader());
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void didUpdateWidget(PanoramaSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image != widget.image ||
        oldWidget.initialYaw != widget.initialYaw) {
      _camera = PanoramaCamera(yaw: widget.initialYaw);
    }
  }

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  void _turn(double horizontal, double vertical) {
    setState(() => _camera = _camera.turn(horizontal, vertical));
  }

  void _zoom(double scale) {
    setState(() => _camera = _camera.zoom(scale));
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowLeft) {
      _turn(-0.12, 0);
    } else if (key == LogicalKeyboardKey.arrowRight) {
      _turn(0.12, 0);
    } else if (key == LogicalKeyboardKey.arrowUp) {
      _turn(0, 0.12);
    } else if (key == LogicalKeyboardKey.arrowDown) {
      _turn(0, -0.12);
    } else if (key == LogicalKeyboardKey.equal ||
        key == LogicalKeyboardKey.add) {
      _zoom(1.15);
    } else if (key == LogicalKeyboardKey.minus ||
        key == LogicalKeyboardKey.numpadSubtract) {
      _zoom(1 / 1.15);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppL10n.of(context);
    if (_failed) return Center(child: Text(l10n.territoryPanoramaUnavailable));
    final shader = _shader;
    if (shader == null) {
      return Center(child: Text(l10n.territoryPanoramaLoading));
    }
    return Column(children: [
      Expanded(child: LayoutBuilder(builder: (context, constraints) {
        return Focus(
            onKeyEvent: _key,
            child: Builder(builder: (context) {
              return Listener(
                  onPointerDown: (_) => Focus.of(context).requestFocus(),
                  onPointerSignal: (event) {
                    if (event is PointerScrollEvent) {
                      GestureBinding.instance.pointerSignalResolver
                          .register(event, (_) {
                        _zoom(event.scrollDelta.dy > 0 ? 1 / 1.12 : 1.12);
                      });
                    }
                  },
                  child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onScaleStart: (details) {
                        _gestureStart = _camera;
                        _gestureOrigin = details.localFocalPoint;
                      },
                      onScaleUpdate: (details) {
                        final delta = details.localFocalPoint - _gestureOrigin;
                        setState(() => _camera = _gestureStart
                            .turn(-delta.dx / constraints.maxHeight * 2,
                                delta.dy / constraints.maxHeight * 2)
                            .zoom(details.scale));
                      },
                      child: Stack(fit: StackFit.expand, children: [
                        Semantics(
                            label: l10n.territoryPanoramaControls,
                            image: true,
                            child: RepaintBoundary(
                                child: CustomPaint(
                                    key: const ValueKey('panorama-surface'),
                                    size: Size.infinite,
                                    painter: _PanoramaPainter(
                                        shader,
                                        widget.image,
                                        _camera,
                                        widget.cubeAtlas)))),
                        for (final exit in widget.exits)
                          if (_camera.project(exit.yaw, exit.pitch,
                                  constraints.maxWidth, constraints.maxHeight)
                              case final position?)
                            Positioned(
                                left: (position.$1 - AppSpacing.lg).clamp(0,
                                    constraints.maxWidth - AppSpacing.xl * 1.5),
                                top: (position.$2 - AppSpacing.lg).clamp(
                                    0,
                                    constraints.maxHeight -
                                        AppSpacing.xl * 1.5),
                                child: IconButton.filled(
                                  tooltip: l10n.territoryPanoramaMove,
                                  icon: const Icon(Icons.arrow_upward),
                                  onPressed: widget.onMove == null
                                      ? null
                                      : () => widget.onMove!(exit.target),
                                )),
                      ])));
            }));
      })),
      Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.center,
          children: [
            IconButton(
                tooltip: l10n.territoryLookLeft,
                onPressed: () => _turn(-0.2, 0),
                icon: const Icon(Icons.chevron_left)),
            IconButton(
                tooltip: l10n.territoryLookUp,
                onPressed: () => _turn(0, 0.2),
                icon: const Icon(Icons.keyboard_arrow_up)),
            IconButton(
                tooltip: l10n.territoryLookDown,
                onPressed: () => _turn(0, -0.2),
                icon: const Icon(Icons.keyboard_arrow_down)),
            IconButton(
                tooltip: l10n.territoryLookRight,
                onPressed: () => _turn(0.2, 0),
                icon: const Icon(Icons.chevron_right)),
            IconButton(
                tooltip: l10n.territoryZoomIn,
                onPressed: () => _zoom(1.2),
                icon: const Icon(Icons.add)),
            IconButton(
                tooltip: l10n.territoryZoomOut,
                onPressed: () => _zoom(1 / 1.2),
                icon: const Icon(Icons.remove)),
            IconButton(
                tooltip: l10n.territoryResetView,
                onPressed: () => setState(
                    () => _camera = PanoramaCamera(yaw: widget.initialYaw)),
                icon: const Icon(Icons.restart_alt)),
          ]),
      Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Text(l10n.territoryPanoramaControls,
              style: Theme.of(context).textTheme.labelSmall)),
    ]);
  }
}

class _PanoramaPainter extends CustomPainter {
  _PanoramaPainter(this.shader, this.image, this.camera, this.cubeAtlas);

  final ui.FragmentShader shader;
  final ui.Image image;
  final PanoramaCamera camera;
  final bool cubeAtlas;

  @override
  void paint(Canvas canvas, Size size) {
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, camera.yaw)
      ..setFloat(3, camera.pitch)
      ..setFloat(4, camera.fieldOfView)
      ..setFloat(5, cubeAtlas ? 1 : 0)
      ..setFloat(6, image.height.toDouble())
      ..setImageSampler(0, image);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_PanoramaPainter oldDelegate) =>
      oldDelegate.image != image ||
      oldDelegate.camera != camera ||
      oldDelegate.cubeAtlas != cubeAtlas;
}
