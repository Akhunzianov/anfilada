import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../domain/studio_catalog.dart';
import '../domain/studio_document.dart';

Rect studioInterior(Size size, String frame) {
  final inset = frame == 'none' ? 0.0 : size.width * .026;
  return Rect.fromLTWH(
      inset, inset, size.width - inset * 2, size.height - inset * 2);
}

class StudioPainter extends CustomPainter {
  StudioPainter(
      {required this.document, required this.palette, this.liveStroke});
  final StudioDocument document;
  final StudioPalette palette;
  final StudioStroke? liveStroke;
  Color color(int index) => Color(palette.colors[index]);
  Color shade(Color base, double amount) =>
      Color.lerp(
          base, amount > 0 ? color(5) : color(0), amount.abs().clamp(0, 1)) ??
      base;

  @override
  void paint(Canvas canvas, Size size) {
    final interior = studioInterior(size, document.frame);
    final frameColor = document.frame == 'wood' ? color(3) : color(2);
    canvas.drawRect(
        Offset.zero & size, Paint()..color = shade(frameColor, -.4));
    for (var i = 0; i < 5 && document.frame != 'none'; i++) {
      canvas.drawRect(
          (Offset.zero & size).deflate(size.width * (.003 + i * .004)),
          Paint()
            ..color = shade(frameColor, i.isEven ? .25 : -.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = size.width * .003);
    }
    canvas.save();
    canvas.clipRect(interior);
    canvas.translate(interior.left, interior.top);
    canvas.scale(interior.width / 1000, interior.height / 750);
    final light = document.light;
    const wall = Rect.fromLTWH(0, 0, 1000, 750);
    canvas.drawRect(
        wall,
        Paint()
          ..shader = LinearGradient(
                  begin: Alignment(light * 2 - 1, -1),
                  end: Alignment(1 - light * 2, 1),
                  colors: [shade(color(1), document.intensity * .12), color(0)])
              .createShader(wall));
    _backdrop(canvas);
    canvas.drawRect(
        const Rect.fromLTWH(0, 490, 1000, 260),
        Paint()
          ..shader = LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [shade(color(3), -.32), shade(color(0), .06)])
              .createShader(const Rect.fromLTWH(0, 490, 1000, 260)));
    canvas.drawLine(
        const Offset(0, 490),
        const Offset(1000, 490),
        Paint()
          ..color = color(2).withValues(alpha: .28)
          ..strokeWidth = 2);
    for (var i = 0; i < 9; i++) {
      canvas.drawLine(
          Offset(0, 510.0 + i * 29),
          Offset(1000, 500.0 + i * 29),
          Paint()
            ..color = color(2).withValues(alpha: .045)
            ..strokeWidth = 1);
    }
    if (document.cloth) _cloth(canvas);
    for (final object in document.objects) {
      _shadow(canvas, object);
      canvas.save();
      canvas.translate(object.x * 1000, object.y * 750);
      canvas.rotate(object.angle);
      canvas.scale(object.scale * 10);
      _object(canvas, object);
      canvas.restore();
    }
    final warm = Color.lerp(color(4), color(2), document.warmth) ?? color(2);
    canvas.drawRect(
        wall,
        Paint()
          ..shader = RadialGradient(
              center: Alignment(light * 2 - 1, -.8),
              radius: 1.5,
              colors: [
                warm.withValues(alpha: document.intensity * .17),
                color(0).withValues(alpha: .08)
              ]).createShader(wall));
    for (final stroke in [
      ...document.strokes,
      if (liveStroke != null) liveStroke!
    ]) {
      _stroke(canvas, stroke);
    }
    final random = math.Random(19);
    final grain = Paint()..color = color(5).withValues(alpha: .035);
    for (var i = 0; i < 650; i++) {
      canvas.drawCircle(
          Offset(random.nextDouble() * 1000, random.nextDouble() * 750),
          random.nextDouble() * 1.3 + .2,
          grain);
    }
    canvas.drawRect(
        wall,
        Paint()
          ..shader = RadialGradient(radius: .85, colors: [
            color(0).withValues(alpha: 0),
            color(0).withValues(alpha: .33)
          ]).createShader(wall));
    canvas.restore();
  }

  void _backdrop(Canvas canvas) {
    final left = document.light < .5;
    final x = left ? 90.0 : 660.0;
    if (document.backdrop == 'window') {
      final window = Rect.fromLTWH(x, 60, 240, 340);
      canvas.drawRRect(
          RRect.fromRectAndRadius(window, const Radius.circular(110)),
          Paint()
            ..color = color(5).withValues(alpha: document.intensity * .16));
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              window.deflate(8), const Radius.circular(105)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = color(2).withValues(alpha: .23));
      canvas.drawLine(
          Offset(x + 120, 60),
          Offset(x + 120, 400),
          Paint()
            ..color = color(0).withValues(alpha: .7)
            ..strokeWidth = 7);
      canvas.drawLine(
          Offset(x, 240),
          Offset(x + 240, 240),
          Paint()
            ..color = color(0).withValues(alpha: .7)
            ..strokeWidth = 7);
      final ray = Path()
        ..moveTo(x + 15, 395)
        ..lineTo(x + 220, 395)
        ..lineTo(left ? 800 : 100, 750)
        ..lineTo(left ? 380 : 530, 750)
        ..close();
      canvas.drawPath(
          ray,
          Paint()
            ..color = color(5).withValues(alpha: document.intensity * .045));
    } else if (document.backdrop == 'arch') {
      canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(200, 80, 600, 700),
              const Radius.circular(300)),
          Paint()..color = color(1).withValues(alpha: .35));
      canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(220, 100, 560, 700),
              const Radius.circular(280)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = color(2).withValues(alpha: .16));
    }
    final curtain = Path()
      ..moveTo(left ? 950 : 50, 0)
      ..cubicTo(
          left ? 720 : 280, 130, left ? 870 : 130, 310, left ? 810 : 190, 490)
      ..lineTo(left ? 1000 : 0, 490)
      ..lineTo(left ? 1000 : 0, 0)
      ..close();
    canvas.drawPath(curtain, Paint()..color = color(1).withValues(alpha: .28));
  }

  void _cloth(Canvas canvas) {
    final cloth = Path()
      ..moveTo(170, 510)
      ..cubicTo(390, 470, 570, 530, 720, 500)
      ..lineTo(850, 750)
      ..lineTo(190, 750)
      ..cubicTo(260, 660, 130, 560, 170, 510)
      ..close();
    canvas.drawPath(
        cloth,
        Paint()
          ..shader = LinearGradient(colors: [
            shade(color(4), .08),
            shade(color(4), -.32),
            shade(color(4), .15)
          ]).createShader(const Rect.fromLTWH(160, 500, 680, 250)));
    for (var i = 0; i < 6; i++) {
      final fold = Path()
        ..moveTo(210 + i * 85.0, 518)
        ..quadraticBezierTo(170 + i * 100.0, 620, 250 + i * 91.0, 750);
      canvas.drawPath(
          fold,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = color(5).withValues(alpha: .1));
    }
  }

  void _shadow(Canvas canvas, StudioObject object) {
    final width = object.scale * 1000;
    final offset = (.5 - document.light) * width * .8;
    canvas.drawOval(
        Rect.fromCenter(
            center:
                Offset(object.x * 1000 + offset, object.y * 750 + width * .58),
            width: width * 1.25,
            height: width * .18),
        Paint()
          ..color = color(0).withValues(alpha: .25 + document.intensity * .28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));
  }

  Paint _material(Color base, {double alpha = 1}) => Paint()
    ..shader = LinearGradient(
        begin: Alignment(document.light < .5 ? -1 : 1, -.5),
        end: Alignment(document.light < .5 ? 1 : -1, .5),
        colors: [
          shade(base, .33).withValues(alpha: alpha),
          base.withValues(alpha: alpha),
          shade(base, -.52).withValues(alpha: alpha)
        ],
        stops: const [
          0,
          .35,
          1
        ]).createShader(const Rect.fromLTWH(-55, -75, 110, 150));

  void _object(Canvas canvas, StudioObject object) {
    final base = color(object.color);
    final stem = Paint()
      ..color = shade(color(4), -.1)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    switch (object.kind) {
      case StudioKind.vase:
        _vase(canvas, base);
      case StudioKind.pear:
        final shape = Path()
          ..moveTo(-4, -51)
          ..cubicTo(-25, -46, -12, -15, -33, 10)
          ..cubicTo(-65, 58, 43, 71, 43, 28)
          ..cubicTo(42, -1, 12, -12, 13, -37)
          ..quadraticBezierTo(12, -56, -4, -51)
          ..close();
        canvas.drawPath(shape, _material(base));
        canvas.drawPath(
            Path()
              ..moveTo(0, -49)
              ..quadraticBezierTo(-4, -62, 7, -68),
            stem);
        _leaf(canvas, const Offset(5, -55), -1.0, 16);
      case StudioKind.apple:
        final apple = Path()
          ..moveTo(0, -35)
          ..cubicTo(-48, -57, -58, 9, -36, 40)
          ..cubicTo(-15, 65, -8, 49, 0, 53)
          ..cubicTo(28, 66, 53, 34, 48, 3)
          ..cubicTo(45, -39, 18, -46, 0, -35)
          ..close();
        canvas.drawPath(apple, _material(base));
        canvas.drawPath(
            Path()
              ..moveTo(0, -35)
              ..quadraticBezierTo(1, -50, 9, -55),
            stem);
        _leaf(canvas, const Offset(7, -47), -.7, 21);
      case StudioKind.lemon:
        final lemon = Path()
          ..moveTo(-48, 8)
          ..cubicTo(-37, -39, 25, -43, 44, -7)
          ..lineTo(52, -2)
          ..lineTo(45, 6)
          ..cubicTo(35, 44, -27, 52, -44, 16)
          ..close();
        canvas.drawPath(lemon, _material(base));
        canvas.drawOval(const Rect.fromLTWH(-27, -20, 26, 9),
            Paint()..color = color(5).withValues(alpha: .18));
      case StudioKind.goblet:
        canvas.drawPath(
            Path()
              ..moveTo(-35, -64)
              ..lineTo(35, -64)
              ..quadraticBezierTo(41, -5, 4, 6)
              ..lineTo(4, 56)
              ..lineTo(32, 64)
              ..lineTo(-32, 64)
              ..lineTo(-4, 56)
              ..lineTo(-4, 6)
              ..quadraticBezierTo(-41, -5, -35, -64)
              ..close(),
            _material(base, alpha: .7));
        canvas.drawOval(
            const Rect.fromLTWH(-35, -69, 70, 12),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = color(5).withValues(alpha: .7));
        canvas.drawLine(
            const Offset(-22, -50),
            const Offset(-17, -17),
            Paint()
              ..color = color(5).withValues(alpha: .55)
              ..strokeWidth = 3);
      case StudioKind.bowl:
        canvas.drawPath(
            Path()
              ..moveTo(-50, -12)
              ..lineTo(50, -12)
              ..quadraticBezierTo(40, 57, 0, 55)
              ..quadraticBezierTo(-40, 57, -50, -12)
              ..close(),
            _material(base));
        canvas.drawOval(const Rect.fromLTWH(-50, -28, 100, 32),
            _material(shade(base, -.25)));
        canvas.drawOval(
            const Rect.fromLTWH(-50, -28, 100, 32),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = shade(base, .4));
      case StudioKind.book:
        canvas.drawPath(
            Path()
              ..moveTo(-50, -18)
              ..lineTo(28, -42)
              ..lineTo(50, 9)
              ..lineTo(-30, 38)
              ..close(),
            _material(base));
        canvas.drawPath(
            Path()
              ..moveTo(-30, 38)
              ..lineTo(50, 9)
              ..lineTo(50, 26)
              ..lineTo(-30, 55)
              ..close(),
            _material(color(5)));
        for (var i = 0; i < 4; i++) {
          canvas.drawLine(
              Offset(-28, 41.0 + i * 3),
              Offset(49, 13.0 + i * 3),
              Paint()
                ..color = shade(color(5), -.4)
                ..strokeWidth = .7);
        }
        canvas.drawPath(
            Path()
              ..moveTo(-50, -18)
              ..lineTo(-30, 38)
              ..lineTo(-30, 55)
              ..lineTo(-50, -1)
              ..close(),
            _material(shade(base, -.3)));
        canvas.drawLine(
            const Offset(-20, -18),
            const Offset(17, -30),
            Paint()
              ..color = color(2)
              ..strokeWidth = 1.5);
      case StudioKind.candle:
        canvas.drawOval(
            const Rect.fromLTWH(-35, 47, 70, 18), _material(color(2)));
        canvas.drawRRect(
            RRect.fromRectAndRadius(const Rect.fromLTWH(-17, -48, 34, 100),
                const Radius.circular(4)),
            _material(base));
        canvas.drawOval(
            const Rect.fromLTWH(-17, -54, 34, 12), _material(shade(base, .2)));
        canvas.drawLine(const Offset(0, -50), const Offset(0, -63), stem);
        final flame = Path()
          ..moveTo(0, -90)
          ..cubicTo(-22, -68, -9, -54, 0, -59)
          ..cubicTo(14, -60, 15, -71, 0, -90)
          ..close();
        canvas.drawCircle(
            const Offset(0, -70),
            35,
            Paint()
              ..color = color(2).withValues(alpha: .25)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16));
        canvas.drawPath(flame, _material(color(2)));
      case StudioKind.flowers:
        for (var i = 0; i < 5; i++) {
          final x = -38.0 + i * 18;
          final y = -62.0 + (i.isEven ? 0 : 17);
          canvas.drawPath(
              Path()
                ..moveTo(0, 28)
                ..quadraticBezierTo(x * .6, -10, x, y),
              stem);
          _leaf(canvas, Offset(x * .6, -7), i.isEven ? -.6 : 2.1, 16);
          canvas.save();
          canvas.translate(x, y);
          for (var petal = 0; petal < 6; petal++) {
            canvas.save();
            canvas.rotate(petal * math.pi / 3);
            canvas.drawOval(const Rect.fromLTWH(-8, -24, 16, 25),
                _material(shade(base, i * .06)));
            canvas.restore();
          }
          canvas.drawCircle(Offset.zero, 6, _material(color(2)));
          canvas.restore();
        }
        canvas.save();
        canvas.translate(0, 40);
        canvas.scale(.55, .55);
        _vase(canvas, color(4));
        canvas.restore();
      case StudioKind.shell:
        final shell = Path()
          ..moveTo(0, 47)
          ..cubicTo(-60, 25, -58, -44, -27, -36)
          ..cubicTo(-24, -62, 0, -54, 0, -48)
          ..cubicTo(20, -65, 32, -49, 30, -36)
          ..cubicTo(62, -40, 58, 17, 0, 47)
          ..close();
        canvas.drawPath(shell, _material(base));
        for (var i = -3; i <= 3; i++) {
          canvas.drawPath(
              Path()
                ..moveTo(0, 44)
                ..quadraticBezierTo(i * 17.0, 6, i * 13.0, -36 + i.abs() * 5),
              Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.5
                ..color = shade(base, -.28));
        }
    }
    canvas.drawOval(const Rect.fromLTWH(-29, -20, 8, 28),
        Paint()..color = color(5).withValues(alpha: document.intensity * .1));
  }

  void _vase(Canvas canvas, Color base) {
    final vase = Path()
      ..moveTo(-15, -65)
      ..lineTo(15, -65)
      ..lineTo(14, -41)
      ..cubicTo(15, -15, 48, -15, 43, 20)
      ..cubicTo(40, 64, 22, 65, 0, 65)
      ..cubicTo(-22, 65, -40, 64, -43, 20)
      ..cubicTo(-48, -15, -15, -15, -14, -41)
      ..close();
    canvas.drawPath(vase, _material(base));
    canvas.drawOval(
        const Rect.fromLTWH(-15, -69, 30, 8), _material(shade(base, -.35)));
    canvas.drawPath(
        Path()
          ..moveTo(-11, -38)
          ..quadraticBezierTo(-26, 9, -20, 42),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = color(5).withValues(alpha: .23));
    canvas.drawLine(
        const Offset(-24, 48),
        const Offset(24, 48),
        Paint()
          ..color = color(2).withValues(alpha: .2)
          ..strokeWidth = 1.5);
  }

  void _leaf(Canvas canvas, Offset origin, double angle, double length) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(angle);
    canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..quadraticBezierTo(4, -length, 18, -length)
          ..quadraticBezierTo(22, -3, 0, 0)
          ..close(),
        _material(color(4)));
    canvas.restore();
  }

  void _stroke(Canvas canvas, StudioStroke stroke) {
    final points = stroke.points;
    final paint = Paint()
      ..color = color(stroke.color)
      ..strokeWidth = stroke.width * 1000
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    if (points.length == 1) {
      canvas.drawCircle(Offset(points.first.x * 1000, points.first.y * 750),
          stroke.width * 500, Paint()..color = color(stroke.color));
      return;
    }
    final path = Path()..moveTo(points.first.x * 1000, points.first.y * 750);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].x * 1000, points[i].y * 750);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(StudioPainter oldDelegate) =>
      document != oldDelegate.document ||
      palette != oldDelegate.palette ||
      liveStroke != oldDelegate.liveStroke;
}
