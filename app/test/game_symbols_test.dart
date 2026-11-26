import 'dart:ui' as ui;

import 'package:anfilada/design/game_symbols.dart';
import 'package:anfilada/design/tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'resources use illustrated pixels and other icons keep their glyph',
      (tester) async {
    const resources = [
      Icons.star,
      Icons.star_outline,
      Icons.star_rounded,
      Icons.monetization_on,
      Icons.monetization_on_rounded,
      Icons.emoji_events,
      Icons.workspace_premium,
      Icons.emoji_events_rounded,
      Icons.local_fire_department_rounded,
    ];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Wrap(children: [
      for (final resource in resources) GameIcon(resource),
      const GameIcon(Icons.mail_outline),
    ]))));
    for (final resource in resources) {
      final icon = find.byWidgetPredicate(
          (widget) => widget is GameIcon && widget.icon == resource);
      expect(find.descendant(of: icon, matching: find.byType(CustomPaint)),
          findsOneWidget);
      expect(
          find.descendant(of: icon, matching: find.byType(Icon)), findsNothing);
    }
    expect(find.byIcon(Icons.mail_outline), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    for (final size in [20.0, 64.0, 96.0]) {
      testWidgets(
          'four sharp shaded illustrations paint at $size in $brightness',
          (tester) async {
        const resources = [
          Icons.star_rounded,
          Icons.monetization_on_rounded,
          Icons.emoji_events_rounded,
          Icons.local_fire_department_rounded,
        ];
        await tester.pumpWidget(MaterialApp(
            theme: buildAppTheme(brightness: brightness),
            home: Scaffold(
                body: Row(children: [
              for (var i = 0; i < resources.length; i++)
                RepaintBoundary(
                    key: ValueKey('resource-$i'),
                    child: GameIcon(resources[i], size: size)),
            ]))));
        final images = <String>{};
        for (var i = 0; i < resources.length; i++) {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(ValueKey('resource-$i')));
          final pixels = await tester.runAsync(() async {
            final image = await boundary.toImage();
            try {
              return await image.toByteData(format: ui.ImageByteFormat.rawRgba);
            } finally {
              image.dispose();
            }
          });
          expect(pixels, isNotNull);
          final bytes = pixels!.buffer.asUint8List();
          final colours = <int>{};
          var transparent = 0;
          for (var offset = 0; offset < bytes.length; offset += 4) {
            if (bytes[offset + 3] == 0) {
              transparent++;
            } else {
              expect(bytes[offset + 3], 255,
                  reason:
                      'Pixel edges must stay sharp, without blended fringes');
              colours.add(pixels.getUint32(offset));
            }
          }
          expect(colours.length, greaterThanOrEqualTo(4));
          expect(transparent, greaterThan(0));
          images.add(bytes.join(','));
        }
        expect(images, hasLength(4));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('reward labels wrap at large text sizes without losing amounts',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Scaffold(
                body: Align(
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                        width: 160,
                        child: GameReward(
                            xp: 1250,
                            coins: 250,
                            xpLabel: 'опыта исследователя',
                            coinsLabel: 'музейных монет')))))));
    expect(find.text('+1250 опыта исследователя'), findsOneWidget);
    expect(find.text('+250 музейных монет'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('decorative pictures do not duplicate the spoken resource label',
      (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(const MaterialApp(
          home: Scaffold(
              body: GameStat(
                  icon: Icons.star_rounded, amount: '42', label: 'XP'))));
      expect(find.bySemanticsLabel('42 XP'), findsOneWidget);
      expect(
          find.bySemanticsLabel(
              RegExp('star|coin|trophy', caseSensitive: false)),
          findsNothing);
      expect(tester.takeException(), isNull);
    } finally {
      handle.dispose();
    }
  });
}
