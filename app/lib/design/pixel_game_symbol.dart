import 'package:material_ui/material_ui.dart';

enum PixelGameSymbol { star, coin, trophy, flame }

class PixelGameSymbolPainter extends CustomPainter {
  const PixelGameSymbolPainter(this.symbol, {required this.brightness});
  final PixelGameSymbol symbol;
  final Brightness brightness;

  static const _star = [
    '.......oo.......',
    '......ollo......',
    '......olho......',
    '.....olhhho.....',
    '.ooooohhhhooooo.',
    'ohhhhhhhhhhhhhho',
    '.ohhhhhhhhsssso.',
    '..ohhhhhhsssso..',
    '...ohhhhsssso...',
    '....ohhsssso....',
    '...ohhhsssso....',
    '...ohhhoossso...',
    '..ohhho..ossso..',
    '..ohho....osso..',
    '.ohho......osso.',
    '.ooo........ooo.',
  ];
  static const _coin = [
    '.....oooooo.....',
    '...oohhhhhhoo...',
    '..ohhhllllhhso..',
    '.ohhllssssllhso.',
    '.ohhlsooooslhso.',
    'ohhlsoohhooslhso',
    'ohhlsohhhsoslhso',
    'ohhlsohhssoslhso',
    'ohhlsohsssoslhso',
    'ohhlsoossooslhso',
    'ohhlssoooosslhso',
    '.ohhlsssssslhso.',
    '.oshlllllllhso..',
    '..osshhhhhhso...',
    '...oossssoo.....',
    '.....oooo.......',
  ];
  static const _trophy = [
    '....oooooooo....',
    '....ohhhhhso....',
    '.oooohllllsoooo.',
    'ohhhohllllsoshso',
    'oh.oohlllsso.oso',
    'oh.oohllllso.oso',
    '.ohoohlllssooso.',
    '..ooohllssooo...',
    '....ohhsso......',
    '.....osso.......',
    '.....oggo.......',
    '.....oggo.......',
    '....oggggo......',
    '...oggggggo.....',
    '..ohhhhhhsso....',
    '..oooooooooo....',
  ];
  static const _flame = [
    '........o.......',
    '.......oho......',
    '......ohho......',
    '......ohhso.....',
    '...o..ohhsso....',
    '..ohoohhhsso....',
    '..ohhohhhsso.o..',
    '.ohhhhhhhhssoho.',
    '.ohhhllhhhsssso.',
    'ohhhllllhhsssso.',
    'ohhhlllllhsssso.',
    'ohhllllllhsssso.',
    '.ohllllllhssso..',
    '.oshllllhssso...',
    '..osshhhssso....',
    '...oooooooo.....',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final pixels = switch (symbol) {
      PixelGameSymbol.star => _star,
      PixelGameSymbol.coin => _coin,
      PixelGameSymbol.trophy => _trophy,
      PixelGameSymbol.flame => _flame,
    };
    final fiery = symbol == PixelGameSymbol.flame;
    final palette = {
      'o': brightness == Brightness.dark
          ? const Color(0xFFAAC4B6)
          : const Color(0xFF233D35),
      'h': fiery ? const Color(0xFFED793D) : const Color(0xFFF3B75C),
      'l': fiery ? const Color(0xFFFFDA76) : const Color(0xFFFFE8BD),
      's': fiery ? const Color(0xFFC54E32) : const Color(0xFFB9792E),
      'g': const Color(0xFF5D9B77),
    };
    final paint = Paint()..isAntiAlias = false;
    // Snap every shared edge, keeping even the 20px counters crisp.
    final origin = Offset((size.width - size.shortestSide) / 2,
        (size.height - size.shortestSide) / 2);
    final unit = size.shortestSide / 16;
    for (var y = 0; y < pixels.length; y++) {
      for (var x = 0; x < pixels[y].length; x++) {
        final colour = palette[pixels[y][x]];
        if (colour == null) continue;
        paint.color = colour;
        canvas.drawRect(
            Rect.fromLTRB(
                origin.dx + (x * unit).roundToDouble(),
                origin.dy + (y * unit).roundToDouble(),
                origin.dx + ((x + 1) * unit).roundToDouble(),
                origin.dy + ((y + 1) * unit).roundToDouble()),
            paint);
      }
    }
  }

  @override
  bool shouldRepaint(PixelGameSymbolPainter oldDelegate) =>
      oldDelegate.symbol != symbol || oldDelegate.brightness != brightness;
}
