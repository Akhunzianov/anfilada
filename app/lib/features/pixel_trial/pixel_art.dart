import 'dart:math' as math;
import 'dart:async';
import 'package:material_ui/material_ui.dart';

abstract final class PixelPalette {
  static const ink = Color(0xFF233D35);
  static const ginger = Color(0xFFE99A48);
  static const shadow = Color(0xFFBA6237);
  static const light = Color(0xFFFFD293);
  static const cream = Color(0xFFFFEDCB);
  static const green = Color(0xFF38735B);
  static const gold = Color(0xFFEBC568);
}

enum VasilyMotion {
  idle,
  walking,
  thinking,
  celebration,
  inspecting,
  sheepish,
  presenting
}

enum VasilyTouchReaction { wave, purr, wink }

class PixelVasily extends StatefulWidget {
  const PixelVasily(
      {this.size = 240,
      this.celebrating = false,
      this.animate = true,
      this.loop = true,
      this.motion = VasilyMotion.idle,
      this.skin = 'vasily.default',
      super.key});
  final double size;
  final bool celebrating;
  final bool animate;
  final bool loop;
  final VasilyMotion motion;
  final String skin;
  @override
  State<PixelVasily> createState() => _PixelVasilyState();
}

class _PixelVasilyState extends State<PixelVasily>
    with SingleTickerProviderStateMixin {
  late final AnimationController clock = AnimationController(
      vsync: this,
      duration: Duration(
          milliseconds: widget.motion == VasilyMotion.walking
              ? 1600
              : widget.celebrating || widget.motion == VasilyMotion.celebration
                  ? 2400
                  : 4200));
  Timer? idlePause;
  int idleVariant = 0;
  bool motionEnabled = false;
  @override
  void initState() {
    super.initState();
    clock.addStatusListener((status) {
      if (status == AnimationStatus.completed && widget.loop && motionEnabled) {
        idlePause?.cancel();
        idlePause =
            Timer(Duration(milliseconds: [1600, 2300, 1900][idleVariant]), () {
          if (mounted && motionEnabled) {
            idleVariant = (idleVariant + 1) % 3;
            clock.forward(from: 0);
          }
        });
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    syncMotion();
  }

  @override
  void didUpdateWidget(PixelVasily oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate ||
        oldWidget.loop != widget.loop ||
        oldWidget.celebrating != widget.celebrating ||
        oldWidget.motion != widget.motion ||
        oldWidget.skin != widget.skin) {
      syncMotion();
    }
  }

  void syncMotion() {
    idlePause?.cancel();
    clock.duration = Duration(
        milliseconds: widget.motion == VasilyMotion.walking
            ? 1600
            : widget.celebrating || widget.motion == VasilyMotion.celebration
                ? 2400
                : 4200);
    motionEnabled = widget.animate &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (!widget.animate ||
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      clock.stop();
      clock.value = 0;
    } else {
      clock.forward(from: 0);
    }
  }

  @override
  void dispose() {
    idlePause?.cancel();
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
      child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: AnimatedBuilder(
              animation: clock,
              builder: (context, _) => CustomPaint(
                  painter: PixelCatPainter(
                      (clock.value * 48).floor(),
                      widget.celebrating ||
                          widget.motion == VasilyMotion.celebration,
                      skin: widget.skin,
                      idleVariant: (widget.motion == VasilyMotion.thinking ||
                              widget.motion == VasilyMotion.inspecting)
                          ? 2
                          : idleVariant,
                      motion: widget.motion)))));
}

class PixelCatPainter extends CustomPainter {
  PixelCatPainter(this.frame, this.celebrating,
      {this.skin = 'vasily.default',
      this.idleVariant = 0,
      this.touchReaction,
      this.motion = VasilyMotion.idle});
  final String skin;
  final int frame, idleVariant;
  final VasilyMotion motion;
  final VasilyTouchReaction? touchReaction;
  final bool celebrating;
  @override
  void paint(Canvas canvas, Size size) {
    final scale = (math.min(size.width, size.height) / 64)
        .floorToDouble()
        .clamp(1.0, 20.0);
    canvas.save();
    canvas.translate(
        (size.width - 64 * scale) / 2, (size.height - 64 * scale) / 2);
    canvas.scale(scale);
    final paint = Paint()..isAntiAlias = false;
    void box(double x, double y, double w, double h, Color c) {
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), paint..color = c);
    }

    const ink = PixelPalette.ink,
        orange = PixelPalette.ginger,
        light = PixelPalette.light;
    box(16, 58, 33, 2, ink.withValues(alpha: .18));
    final phase = frame % 48;
    final headwear = skin == 'vasily.crown' ||
        skin == 'vasily.top_hat' ||
        skin == 'vasily.royal' ||
        skin == 'vasily.astronaut';
    final breathing = !headwear && phase >= 10 && phase < 30 ? 1.0 : 0.0;
    if (celebrating) {
      final hop = headwear ? 1 : 4;
      canvas.translate(
          0, -(math.sin(frame / 48 * math.pi * 4).abs() * hop).floorToDouble());
    } else {
      canvas.translate(
          motion == VasilyMotion.walking
              ? (math.sin(phase / 48 * math.pi * 2) * 2).roundToDouble()
              : 0,
          motion == VasilyMotion.walking
              ? -(phase ~/ 6 % 2).toDouble()
              : -breathing);
    }
    // Each coordinate is on the same 64-pixel grid; no filtered scaling or rotated sprites.
    final tail =
        const [0.0, -1.0, -2.0, -3.0, -2.0, -1.0, 0.0, 1.0][phase ~/ 6];
    box(46, 42 + tail, 8, 13, ink);
    box(51, 38 + tail, 5, 10, ink);
    box(48, 43 + tail, 4, 10, orange);
    box(53, 40 + tail, 2, 7, light);
    box(16, 33, 32, 23, ink);
    box(13, 39, 38, 14, ink);
    box(18, 35, 28, 22, orange);
    box(15, 41, 34, 11, orange);
    box(21, 40, 20, 17, PixelPalette.cream);
    final stepLeft = motion == VasilyMotion.walking
        ? (phase ~/ 6 % 2 == 0 ? -2.0 : 1.0)
        : 0.0;
    final stepRight = motion == VasilyMotion.walking ? -stepLeft : 0.0;
    box(16, 54 + stepLeft, 13, 4, ink);
    box(35, 54 + stepRight, 13, 4, ink);
    box(18, 54 + stepLeft, 9, 2, light);
    box(37, 54 + stepRight, 9, 2, light);
    // Palace cape and key.
    box(15, 34, 34, 4, ink);
    box(17, 38, 30, 3,
        skin == 'vasily.royal' ? const Color(0xFF7955A7) : PixelPalette.green);
    box(19, 37, 26, 2, PixelPalette.gold);
    box(30, 39, 4, 4, PixelPalette.gold);
    box(31, 43, 2, 7, PixelPalette.gold);
    box(33, 47, 3, 2, PixelPalette.gold);
    canvas.save();
    final looking = !celebrating && idleVariant == 0;
    final glance = looking && phase >= 8 && phase < 18
        ? 1.0
        : looking && phase >= 26 && phase < 34
            ? -1.0
            : 0.0;
    final nod = !celebrating && idleVariant == 2 && phase >= 12 && phase < 26
        ? 1.0
        : 0.0;
    canvas.translate(glance, nod);
    box(13, 14, 38, 21, ink);
    box(10, 20, 44, 11, ink);
    final ear = motion == VasilyMotion.sheepish
        ? 3.0
        : !celebrating && phase >= 18 && phase < 22
            ? 2.0
            : 0.0;
    box(14, 7 + ear, 10, 13, ink);
    box(40, 7, 10, 13 + ear, ink);
    box(16, 10 + ear, 6, 9, orange);
    box(42, 10, 6, 9, orange);
    box(18, 12 + ear, 3, 6, PixelPalette.shadow);
    box(43, 12, 3, 6 + ear, PixelPalette.shadow);
    box(15, 16, 34, 17, orange);
    box(12, 22, 40, 7, orange);
    box(19, 16, 26, 3, light);
    box(28, 17, 2, 5, PixelPalette.shadow);
    box(34, 17, 2, 5, PixelPalette.shadow);
    final blink = !celebrating &&
        (phase >= 36 && phase <= 38 || phase >= 42 && phase <= 43);
    final purring = touchReaction == VasilyTouchReaction.purr;
    final winking =
        touchReaction == VasilyTouchReaction.wink && phase >= 8 && phase < 40;
    if (blink || celebrating || motion == VasilyMotion.sheepish || purring) {
      box(19, 24, 8, 2, ink);
      box(37, 24, 8, 2, ink);
      if (celebrating) {
        box(21, 22, 4, 2, ink);
        box(39, 22, 4, 2, ink);
      }
    } else {
      box(18, 21, 10, 8, ink);
      box(21 + glance, 23, 5, 5, PixelPalette.green);
      box(20, 21, 3, 3, Colors.white);
      box(24, 26, 2, 2, PixelPalette.gold);
      if (winking) {
        box(36, 24, 10, 2, ink);
        box(38, 22, 6, 2, ink);
      } else {
        box(36, 21, 10, 8, ink);
        box(38 + glance, 23, 5, 5, PixelPalette.green);
        box(38, 21, 3, 3, Colors.white);
        box(42, 26, 2, 2, PixelPalette.gold);
      }
    }
    box(23, 29, 18, 5, PixelPalette.cream);
    box(29, 28, 6, 3, PixelPalette.shadow);
    box(31, 31, 2, 3, ink);
    box(28, 34, 8, 1, ink);
    box(9, 29, 10, 1, light);
    box(45, 29, 10, 1, light);
    box(11, 32, 8, 1, light);
    box(45, 32, 8, 1, light);
    if (celebrating) {
      for (final p in [
        const Offset(8, 12),
        const Offset(55, 23),
        const Offset(7, 43)
      ]) {
        final dy = (frame ~/ 8) % 2 * 2;
        box(p.dx, p.dy + dy, 2, 6, PixelPalette.gold);
        box(p.dx - 2, p.dy + 2 + dy, 6, 2, PixelPalette.gold);
      }
    }
    if (purring && phase >= 8 && phase < 40) {
      final rise = (phase ~/ 8 % 2).toDouble();
      for (final point in [const Offset(5, 14), const Offset(56, 34)]) {
        box(point.dx, point.dy - rise, 2, 2, PixelPalette.shadow);
        box(point.dx + 4, point.dy - rise, 2, 2, PixelPalette.shadow);
        box(point.dx, point.dy + 2 - rise, 6, 2, PixelPalette.shadow);
        box(point.dx + 2, point.dy + 4 - rise, 2, 2, PixelPalette.shadow);
      }
    }
    if (skin == 'vasily.crown' || skin == 'vasily.royal') {
      box(23, 7, 18, 5, PixelPalette.gold);
      box(23, 3, 4, 6, PixelPalette.gold);
      box(30, 1, 4, 8, PixelPalette.gold);
      box(37, 3, 4, 6, PixelPalette.gold);
      box(31, 7, 2, 2, const Color(0xFFAE4B48));
    } else if (skin == 'vasily.top_hat') {
      box(23, 1, 18, 12, ink);
      box(19, 11, 26, 3, ink);
      box(23, 8, 18, 3, PixelPalette.gold);
    }
    if (skin == 'vasily.beret') {
      box(19, 5, 28, 7, ink);
      box(16, 8, 32, 5, const Color(0xFF476C9B));
      box(20, 6, 24, 5, const Color(0xFF6B95C4));
      box(32, 2, 3, 4, ink);
    } else if (skin == 'vasily.detective') {
      box(19, 4, 26, 9, ink);
      box(21, 6, 22, 6, const Color(0xFFAA8350));
      box(16, 12, 34, 3, PixelPalette.gold);
      for (double x = 23; x < 43; x += 6) {
        box(x, 6, 2, 6, PixelPalette.shadow);
      }
    } else if (skin == 'vasily.astronaut') {
      box(9, 4, 46, 3, PixelPalette.cream);
      box(6, 7, 3, 25, PixelPalette.cream);
      box(55, 7, 3, 25, PixelPalette.cream);
      box(9, 32, 46, 3, PixelPalette.cream);
      box(10, 7, 3, 9, const Color(0xFFBDE5EB));
      box(49, 7, 3, 3, Colors.white);
      box(4, 16, 3, 9, PixelPalette.gold);
      box(58, 16, 3, 9, PixelPalette.gold);
    }
    if (motion == VasilyMotion.thinking) {
      box(54, 6, 7, 2, PixelPalette.gold);
      box(59, 8, 2, 4, PixelPalette.gold);
      box(56, 12, 4, 2, PixelPalette.gold);
      box(56, 16, 2, 2, PixelPalette.gold);
    }
    if (motion == VasilyMotion.inspecting) {
      final lift = phase >= 12 && phase < 32 ? 2.0 : 0.0;
      // A square magnifying glass lifted to the clue, entirely within the sprite.
      box(46, 32 - lift, 11, 11, ink);
      box(48, 34 - lift, 7, 7, const Color(0xFFA9DAD2));
      box(49, 35 - lift, 2, 3, Colors.white);
      box(48, 43 - lift, 3, 9, PixelPalette.gold);
      box(44, 45 - lift, 7, 5, light);
    }
    if (motion == VasilyMotion.sheepish) {
      final shrug = phase >= 10 && phase < 30 ? 2.0 : 0.0;
      box(7, 36 - shrug, 10, 6, ink);
      box(9, 37 - shrug, 7, 3, light);
      box(47, 36 - shrug, 10, 6, ink);
      box(48, 37 - shrug, 7, 3, light);
      box(26, 34, 4, 1, ink);
      box(30, 35, 7, 1, ink);
    }
    if (motion == VasilyMotion.presenting) {
      final lift = phase >= 12 && phase < 32 ? 2.0 : 0.0;
      box(29, 39 - lift, 25, 16, ink);
      box(31, 41 - lift, 21, 12, PixelPalette.cream);
      box(34, 44 - lift, 11, 2, PixelPalette.green);
      box(35, 46 - lift, 2, 4, PixelPalette.green);
      box(42, 46 - lift, 2, 4, PixelPalette.green);
      box(34, 50 - lift, 11, 1, PixelPalette.gold);
      box(26, 45 - lift, 7, 5, light);
      box(50, 45 - lift, 7, 5, light);
    }
    canvas.restore();
    if (motion != VasilyMotion.walking &&
        (celebrating ||
            idleVariant == 1 && phase >= 12 && phase < 34 ||
            touchReaction == VasilyTouchReaction.wave &&
                phase >= 4 &&
                phase < 44)) {
      final lift = phase >= 18 && phase < 28 ? 3.0 : 0.0;
      box(10, 35, 7, 13, ink);
      box(12, 36, 4, 10, orange);
      box(7, 29 - lift, 10, 10, ink);
      box(9, 31 - lift, 6, 6, light);
      box(10, 33 - lift, 4, 3, PixelPalette.cream);
    }
    if (skin == 'vasily.scarf') {
      box(16, 36, 32, 4, const Color(0xFF507FAD));
      box(39, 39, 5, 12, const Color(0xFF507FAD));
      box(39, 47, 5, 2, PixelPalette.gold);
    }
    if (skin == 'vasily.royal') {
      box(15, 40, 5, 13, const Color(0xFF7955A7));
      box(44, 40, 5, 13, const Color(0xFF7955A7));
    }
    if (skin == 'vasily.bow') {
      box(24, 36, 6, 6, const Color(0xFFAE4B48));
      box(34, 36, 6, 6, const Color(0xFFAE4B48));
      box(30, 37, 4, 4, PixelPalette.gold);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PixelCatPainter old) =>
      old.frame != frame ||
      old.celebrating != celebrating ||
      old.skin != skin ||
      old.idleVariant != idleVariant ||
      old.touchReaction != touchReaction ||
      old.motion != motion;
}

class PixelRoom extends StatelessWidget {
  const PixelRoom({required this.child, this.dark, super.key});
  final bool? dark;
  final Widget child;
  @override
  Widget build(BuildContext context) => ClipRect(
      child: CustomPaint(
          painter: _RoomPainter(
              dark ?? Theme.of(context).brightness == Brightness.dark),
          child: child));
}

class _RoomPainter extends CustomPainter {
  _RoomPainter(this.dark);
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    canvas.drawRect(Offset.zero & size,
        p..color = dark ? const Color(0xFF203E35) : const Color(0xFFD7E8CE));
    for (double x = 16; x < size.width; x += 64) {
      canvas.drawRect(Rect.fromLTWH(x, 12, 40, math.max(0, size.height - 44)),
          p..color = dark ? const Color(0xFF2B5141) : const Color(0xFFC3D9BB));
      canvas.drawRect(Rect.fromLTWH(x + 2, 14, 36, 2),
          p..color = PixelPalette.gold.withValues(alpha: .6));
    }
    canvas.drawRect(Rect.fromLTWH(0, size.height - 28, size.width, 28),
        p..color = PixelPalette.shadow);
    for (double x = 0; x < size.width; x += 32) {
      canvas.drawRect(Rect.fromLTWH(x, size.height - 25, 29, 10),
          p..color = PixelPalette.ginger);
      canvas.drawRect(Rect.fromLTWH(x + 12, size.height - 12, 29, 10),
          p..color = PixelPalette.light);
    }
  }

  @override
  bool shouldRepaint(_RoomPainter old) => old.dark != dark;
}

class PixelPlace extends StatelessWidget {
  const PixelPlace({required this.museum, this.size = 160, super.key});
  final bool museum;
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _PlaceSprite(museum)));
}

class _PlaceSprite extends CustomPainter {
  _PlaceSprite(this.museum);
  final bool museum;
  @override
  void paint(Canvas canvas, Size size) {
    final scale = (math.min(size.width, size.height) / 64)
        .floorToDouble()
        .clamp(1.0, 10.0);
    canvas.save();
    canvas.translate(
        (size.width - 64 * scale) / 2, (size.height - 64 * scale) / 2);
    canvas.scale(scale);
    final p = Paint()..isAntiAlias = false;
    void box(double x, double y, double w, double h, Color c) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), p..color = c);
    box(6, 55, 52, 4, PixelPalette.ink);
    if (museum) {
      box(8, 23, 48, 32, PixelPalette.ink);
      box(10, 25, 44, 28, PixelPalette.green);
      box(6, 21, 52, 4, PixelPalette.gold);
      box(10, 17, 44, 4, PixelPalette.gold);
      box(16, 13, 32, 4, PixelPalette.gold);
      box(22, 9, 20, 4, PixelPalette.gold);
      box(28, 5, 8, 4, PixelPalette.gold);
      for (final x in [12.0, 23.0, 36.0, 47.0]) {
        box(x, 28, 5, 24, PixelPalette.cream);
        box(x - 1, 27, 7, 3, PixelPalette.light);
      }
      box(28, 34, 8, 19, PixelPalette.ink);
      box(30, 36, 4, 17, PixelPalette.ginger);
      box(5, 53, 54, 3, PixelPalette.light);
    } else {
      box(13, 25, 30, 29, PixelPalette.ink);
      box(16, 27, 24, 21, PixelPalette.shadow);
      box(18, 29, 20, 12, PixelPalette.ginger);
      box(10, 39, 8, 14, PixelPalette.ginger);
      box(38, 39, 8, 14, PixelPalette.ginger);
      box(18, 44, 20, 8, PixelPalette.light);
      box(15, 53, 5, 4, PixelPalette.ink);
      box(36, 53, 5, 4, PixelPalette.ink);
      box(23, 33, 11, 9, PixelPalette.green);
      box(25, 34, 7, 6, PixelPalette.gold);
      box(50, 18, 2, 35, PixelPalette.gold);
      box(45, 14, 12, 5, PixelPalette.gold);
      box(47, 10, 8, 4, PixelPalette.cream);
      box(46, 53, 12, 3, PixelPalette.ink);
      box(8, 6, 22, 15, PixelPalette.cream);
      box(10, 8, 18, 11, PixelPalette.green);
      box(18, 8, 2, 11, PixelPalette.gold);
      box(10, 13, 18, 2, PixelPalette.gold);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PlaceSprite old) => old.museum != museum;
}
