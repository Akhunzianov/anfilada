import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/story/application/story_progress.dart';
import '../l10n/app_localizations.dart';
import 'tokens.dart';

class PixelNavigation extends ConsumerWidget {
  const PixelNavigation({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppL10n.of(context);
    final uri = GoRouterState.of(context).uri;
    final path = uri.path;
    final lastLocation = ref.watch(lastStoryLocationProvider).name;
    final segments = path.split('/');
    final location =
        segments.length > 2 && ['museum', 'home'].contains(segments[2])
            ? segments[2]
            : lastLocation;
    final selected = path.startsWith('/battles') || path.startsWith('/battle/')
        ? 3
        : path.startsWith('/profile') ||
                path == '/login' ||
                path.startsWith('/leaderboard') ||
                path.startsWith('/recover') ||
                path.startsWith('/room') ||
                path.startsWith('/shop') ||
                path.startsWith('/notebook')
            ? 2
            : path == '/rest'
                ? 1
                : path.startsWith('/museum-plan') ||
                        path.startsWith('/adventures') ||
                        path.startsWith('/story') ||
                        path.startsWith('/solutions')
                    ? 0
                    : -1;
    final labels = [
      l10n.pixelNavAdventure,
      l10n.pixelNavLocation,
      l10n.navProfile,
      l10n.battlesTitle
    ];
    final destinations = [
      '/adventures/$location',
      '/rest',
      '/profile',
      '/battles'
    ];
    final colors = Theme.of(context).colorScheme;
    return Material(
        color: colors.surfaceContainerLow,
        child: DecoratedBox(
            decoration: BoxDecoration(
                border:
                    Border(top: BorderSide(color: colors.primary, width: 3))),
            child: SafeArea(
                top: false,
                child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: AppSpacing.xs),
                            child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (final index in const [0, 1, 3, 2])
                                    Expanded(
                                        child: Semantics(
                                            selected: selected == index,
                                            child: TextButton(
                                                key: ValueKey('footer-$index'),
                                                style: TextButton.styleFrom(
                                                    minimumSize:
                                                        const Size(48, 60),
                                                    textStyle: const TextStyle(
                                                        fontFamily:
                                                            AppFonts.display,
                                                        fontSize: 20,
                                                        fontWeight:
                                                            FontWeight.w400),
                                                    backgroundColor: selected ==
                                                            index
                                                        ? colors
                                                            .primaryContainer
                                                        : Colors.transparent,
                                                    foregroundColor: selected == index
                                                        ? colors
                                                            .onPrimaryContainer
                                                        : colors.onSurface,
                                                    shape:
                                                        const RoundedRectangleBorder(),
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                            vertical: 10,
                                                            horizontal: 4)),
                                                onPressed: () => context
                                                    .go(destinations[index]),
                                                child: Column(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      CustomPaint(
                                                          size: const Size(
                                                              24, 24),
                                                          painter:
                                                              _NavigationSprite(
                                                                  index,
                                                                  colors
                                                                      .primary)),
                                                      const SizedBox(height: 4),
                                                      FittedBox(
                                                          fit: BoxFit.scaleDown,
                                                          child: Text(
                                                              labels[index],
                                                              textAlign:
                                                                  TextAlign
                                                                      .center)),
                                                    ])))),
                                ])))))));
  }
}

class _NavigationSprite extends CustomPainter {
  const _NavigationSprite(this.index, this.color);
  final int index;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final rows = switch (index) {
      0 => [
          '00011000',
          '00111100',
          '01111110',
          '01011010',
          '01011010',
          '01011010',
          '01111110',
          '00000000'
        ],
      1 => [
          '00111100',
          '01111110',
          '01100110',
          '01100110',
          '00111100',
          '00011000',
          '00011000',
          '00000000'
        ],
      3 => [
          '11000011',
          '11100111',
          '01111110',
          '00111100',
          '10111101',
          '01100110',
          '11011011',
          '10000001',
        ],
      _ => [
          '00111100',
          '00111100',
          '00111100',
          '00011000',
          '01111110',
          '01111110',
          '01111110',
          '00000000'
        ],
    };
    final paint = Paint()..color = color;
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        if (rows[y][x] == '1') {
          canvas.drawRect(Rect.fromLTWH(x * 3, y * 3, 3, 3), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_NavigationSprite old) =>
      old.index != index || old.color != color;
}
