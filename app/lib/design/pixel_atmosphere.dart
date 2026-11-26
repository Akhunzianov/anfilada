import 'dart:math' as math;
import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// A non-interactive backdrop: never competes with a task's hit targets.
class PixelAtmosphere extends StatefulWidget {
  const PixelAtmosphere({super.key});

  @override
  State<PixelAtmosphere> createState() => _PixelAtmosphereState();
}

class _PixelAtmosphereState extends State<PixelAtmosphere>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock =
      AnimationController(vsync: this, duration: const Duration(seconds: 3));

  Timer? _pause;

  @override
  void initState() {
    super.initState();
    _clock.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _pause = Timer(const Duration(seconds: 6), _start);
      }
    });
  }

  void _start() {
    if (mounted &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled) {
      _clock.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      _clock.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pause?.cancel();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
      child: ExcludeSemantics(
          child: RepaintBoundary(
              child: AnimatedBuilder(
                  animation: _clock,
                  builder: (context, _) => CustomPaint(
                      painter: _PixelAtmospherePainter(
                          MediaQuery.disableAnimationsOf(context)
                              ? 0
                              : _clock.value,
                          Theme.of(context).colorScheme.primary))))));
}

class _PixelAtmospherePainter extends CustomPainter {
  const _PixelAtmospherePainter(this.phase, this.color);
  final double phase;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    // Keep decoration in the margins, away from the reading column.
    for (var i = 0; i < 14; i++) {
      final x = i.isEven ? 9.0 + (i % 3) * 6 : size.width - 15 - (i % 3) * 6;
      final y =
          ((i * 83 + phase * 24) % math.max(1, size.height) / 3).floor() * 3.0;
      final lit = ((phase * 8).floor() + i) % 4 == 0;
      paint.color = color.withValues(alpha: lit ? .16 : .055);
      canvas.drawRect(Rect.fromLTWH(x, y, 3, 9), paint);
      canvas.drawRect(Rect.fromLTWH(x - 3, y + 3, 9, 3), paint);
    }
  }

  @override
  bool shouldRepaint(_PixelAtmospherePainter oldDelegate) =>
      phase != oldDelegate.phase || color != oldDelegate.color;
}
