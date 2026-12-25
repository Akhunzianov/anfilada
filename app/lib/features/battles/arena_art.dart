import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../l10n/app_localizations.dart';

extension FormatText on BattleFormat {
  String title(AppL10n l) => switch (this) {
        BattleFormat.classic => l.arenaClassic,
        BattleFormat.dates => l.arenaDates,
        BattleFormat.detail => l.arenaDetail,
        BattleFormat.compare => l.arenaCompare,
        BattleFormat.restore => l.arenaRestore,
        BattleFormat.flash => l.arenaFlash,
      };
  String hint(AppL10n l) => switch (this) {
        BattleFormat.classic => l.arenaClassicHint,
        BattleFormat.dates => l.arenaDatesHint,
        BattleFormat.detail => l.arenaDetailHint,
        BattleFormat.compare => l.arenaCompareHint,
        BattleFormat.restore => l.arenaRestoreHint,
        BattleFormat.flash => l.arenaFlashHint,
      };
  ArenaIcon get icon => switch (this) {
        BattleFormat.classic => ArenaIcon.swords,
        BattleFormat.dates => ArenaIcon.calendar,
        BattleFormat.detail => ArenaIcon.lens,
        BattleFormat.compare => ArenaIcon.hourglass,
        BattleFormat.restore => ArenaIcon.puzzle,
        BattleFormat.flash => ArenaIcon.camera,
      };
}

enum ArenaIcon {
  puzzle([
    '.....kkk.....',
    '....kyyyk....',
    '....kyyyk....',
    '.kkkkbybkkkk.',
    '.kyyyyyyyyyk.',
    '.kyyywyyybbk.',
    '.kyywyyykkkk.',
    '.kyyyyybk....',
    '.kyyyyybk....',
    '.kyyyyybbkkk.',
    '.kbbbbbbbbbk.',
    '.kkkkkkkkkkk.',
    '.............',
  ]),
  camera([
    '.............',
    '....kkkkk....',
    '.kkkkyyykkkk.',
    'kwwwwwwwwggwk',
    'kbbbkkkkkbbbk',
    'kbbkgyyygkbbk',
    'kbbkykwkykbbk',
    'kbbkykkkykbbk',
    'kbbkgyyygkbbk',
    'kbbbbkkkbbbbk',
    'kgggggggggggk',
    '.kkkkkkkkkkk.',
    '.............',
  ]),
  swords([
    'kk.........kk',
    'kwk.......kwk',
    'kwwk.....kwwk',
    '.kbwk...kwbk.',
    '..kbwk.kwbk..',
    '...kbwkwbk...',
    '.g..kbwbk..g.',
    '..g.kwbwk.g..',
    '...gwbkbwg...',
    '..krg...grk..',
    '.krk.g.g.krk.',
    'gg.........gg',
    'gg.........gg'
  ]),
  lens([
    '..kkkkkk.....',
    '.kggggggk....',
    'kgyyywyygk...',
    'kgywwyyygk...',
    'kgywyyyygk...',
    'kgyyyyybgk...',
    'kgyyybbbgk...',
    'kgybbbbbgk...',
    '.kggggggkk...',
    '..kkkkkkgrk..',
    '.........krgk',
    '..........kgk',
    '...........kk'
  ]),
  calendar([
    '..kk.....kk..',
    'kkggkkkkkggkk',
    'krwwrrrrrwwrk',
    'krrrrrrrrrrrk',
    'kkkkkkkkkkkkk',
    'kwwwwwwwwwwwk',
    'kwwkkwkkwkkwk',
    'kwwwwwwwwwwwk',
    'kwwkkwrrwkkwk',
    'kwwwwwrrwwwwk',
    'kwwkkwwwwkkwk',
    'kbbbbbbbbbbbk',
    'kkkkkkkkkkkkk'
  ]),
  hourglass([
    'kkkkkkkkkkkkk',
    'kgggggggggggk',
    '.kkwwwwwwwkk.',
    '..kwyyyyywk..',
    '..kwgggggwk..',
    '...kbgggbk...',
    '....kbgwk....',
    '...kwygwwk...',
    '..kwyygyywk..',
    '..kwygggywk..',
    '.kkgggggggkk.',
    'kgggggggggggk',
    'kkkkkkkkkkkkk'
  ]),
  bolt([
    '.......kkk...',
    '......kwgk...',
    '.....kwgk....',
    '....kwggk....',
    '...kwggk.....',
    '..kwgggggggk.',
    '.kwgggggggk..',
    '.kkkkkgggk...',
    '.....kggk....',
    '....kggk.....',
    '...kggk......',
    '...kgk.......',
    '...kk........'
  ]),
  mail([
    '.............',
    '.............',
    'kkkkkkkkkkkkk',
    'kgwwwwwwwwwgk',
    'kwggwwwwwggwk',
    'kwwwggwggwwwk',
    'kwwwwrrrwwwwk',
    'kwwwgrrrgwwwk',
    'kwggwwwwwggwk',
    'kgbbbbbbbbbgk',
    'kkkkkkkkkkkkk',
    '.............',
    '.............'
  ]),
  flag([
    '...kk........',
    '..kggkkkkk...',
    '..kkkgrrrrkkk',
    '...kkgrrrrrrk',
    '...kkgrrrrkkk',
    '...kkkkkkk...',
    '...kk........',
    '...kk...kkk..',
    '..kkkkkkgggkk',
    '.kyyykgggkkbk',
    'kywkyykkkbbbk',
    'kbbbbbbbbbbbk',
    'kkkkkkkkkkkkk'
  ]);

  const ArenaIcon(this.rows);
  final List<String> rows;
}

class ArenaSprite extends StatelessWidget {
  const ArenaSprite(this.icon, {this.size = 39, super.key});
  final ArenaIcon icon;
  final double size;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _Sprite(icon));
}

class _Sprite extends CustomPainter {
  const _Sprite(this.icon);
  final ArenaIcon icon;
  static const _colors = {
    'k': Color(0xff182d32),
    'w': Color(0xfffff8dd),
    'g': Color(0xffffbc45),
    'b': Color(0xff52a0ac),
    'y': Color(0xff98e9dd),
    'r': Color(0xfff2764c)
  };
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    final d = size.width / 13;
    for (final (y, row) in icon.rows.indexed) {
      for (var x = 0; x < row.length; x++) {
        final c = _colors[row[x]];
        if (c != null) {
          canvas.drawRect(Rect.fromLTWH(x * d, y * d, d, d), p..color = c);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_Sprite old) => icon != old.icon;
}

/// The arched window is anchored to Vasily's end of the banner, even on tablets.
class ArenaHall extends CustomPainter {
  const ArenaHall();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..isAntiAlias = false;
    final scale = size.height / 72;
    final w = size.width / scale;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(scale);
    void rect(double x, double y, double width, double height, int color) {
      canvas.drawRect(
          Rect.fromLTWH(x, y, width, height), p..color = Color(color));
    }

    const ink = 0xff112e32,
        jade = 0xff21514c,
        gold = 0xffebb458,
        light = 0xffffedaa;
    rect(0, 0, w, 72, ink);
    for (double x = 0; x < w; x += 9) {
      rect(x, 0, 8, 66, 0xff163a38);
      rect(x, 0, 1, 66, 0xff193f3c);
    }
    final cx = w * .79;
    // Keep the window inside the right-hand illustration column with large type.
    canvas.save();
    canvas.translate(cx, 0);
    canvas.scale((w * .19 / 27).clamp(0.0, 1.22), 1);
    canvas.translate(-cx, 0);
    for (int j = 0; j < 6; j++) {
      final dx = [9, 14, 17, 20, 22, 23][j].toDouble();
      final top = [3, 5, 8, 12, 16, 22][j].toDouble();
      rect(cx - dx - 2, top - 1, dx * 2 + 4, 62 - top, 0xff438175);
    }
    for (int j = 0; j < 6; j++) {
      final dx = [9, 14, 17, 20, 22, 23][j].toDouble();
      final top = [3, 5, 8, 12, 16, 22][j].toDouble();
      rect(cx - dx, top, dx * 2, 62 - top, 0xff12364b);
    }
    for (int i = 0; i < 6; i++) {
      rect(
          cx - 21,
          23 + i * 6,
          42,
          6,
          [
            0xff16435a,
            0xff1a5363,
            0xff236678,
            0xff2e8186,
            0xff5d9c95,
            0xff9cc090
          ][i]);
    }
    rect(cx + 5, 10, 7, 11, light);
    rect(cx + 3, 12, 11, 7, light);
    rect(cx + 3, 10, 7, 8, 0xff12364b);
    for (int i = 0; i < 25; i++) {
      final x = cx - 17 + (i * 19 % 35), y = 14.0 + i * 13 % 28;
      rect(x, y, 1, 1, light);
      if (i % 7 == 0) {
        rect(x - 1, y, 3, 1, gold);
        rect(x, y - 1, 1, 3, light);
      }
    }
    for (final side in [-1, 1]) {
      final x = cx + side * 22;
      rect(x - 3, 20, 6, 40, jade);
      rect(x - 2, 20, 1, 40, 0xff438175);
      for (final y in [19.0, 23.0, 55.0, 59.0]) {
        rect(x - 4, y, 8, 2, gold);
        rect(x - 4, y, 8, 1, light);
      }
      rect(cx + side * 10, 6, 1, 52, jade);
    }
    rect(-w, 62, w * 4, 10, ink);
    rect(-w, 62, w * 4, 1, gold);
    rect(-w, 64, w * 4, 2, jade);
    rect(cx - 23, 62, 46, 5, 0xff984c3b);
    rect(cx - 27, 67, 54, 4, 0xffc66b43);
    rect(cx - 27, 70, 54, 1, gold);
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(ArenaHall old) => false;
}
