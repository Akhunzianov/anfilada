import 'package:anfilada/l10n/localization_delegates.dart';
import 'dart:ui' as ui;

import 'package:anfilada/design/tokens.dart';
import 'package:anfilada/features/battles/territory/panorama/panorama_surface.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

Future<ui.Image> sphereFixture({bool cubeAtlas = false}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  for (var index = 0; index < (cubeAtlas ? 6 : 8); index++) {
    canvas.drawRect(
        Rect.fromLTWH(
            index * (cubeAtlas ? 128 : 32.0), 0, cubeAtlas ? 128 : 32, 128),
        Paint()..color = Color.fromARGB(255, index * 30, 255 - index * 30, 80));
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(cubeAtlas ? 768 : 256, 128);
  picture.dispose();
  return image;
}

void main() {
  for (final cubeAtlas in [false, true]) {
    testWidgets(
        'real renderer turns, resets and disposes; cube atlas=$cubeAtlas',
        (tester) async {
      final image =
          await tester.runAsync(() => sphereFixture(cubeAtlas: cubeAtlas));
      expect(image, isNotNull);
      await tester.pumpWidget(MaterialApp(
          theme: buildAppTheme(),
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: Scaffold(
              body: PanoramaSurface(image: image!, cubeAtlas: cubeAtlas))));
      await tester.runAsync(() async {
        await ui.FragmentProgram.fromAsset('shaders/panorama.frag');
      });
      await tester.pumpAndSettle();
      final surface = find.byKey(const ValueKey('panorama-surface'));
      expect(surface, findsOneWidget);

      Future<int> centreRed() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(find
            .ancestor(of: surface, matching: find.byType(RepaintBoundary))
            .first);
        final captured = await boundary.toImage();
        final bytes =
            await captured.toByteData(format: ui.ImageByteFormat.rawRgba);
        final offset =
            ((captured.height ~/ 2) * captured.width + captured.width ~/ 2) * 4;
        final value = bytes!.getUint8(offset);
        captured.dispose();
        return value;
      }

      final initial = await tester.runAsync(centreRed);
      for (var step = 0; step < 6; step++) {
        await tester.tap(find.byTooltip('Look right'));
        await tester.pump();
      }
      final turned = await tester.runAsync(centreRed);
      expect(turned, isNot(initial));
      if (cubeAtlas) {
        for (var step = 0; step < 8; step++) {
          await tester.tap(find.byTooltip('Look up'));
          await tester.pump();
        }
        expect(await tester.runAsync(centreRed), closeTo(120, 2));
        for (var step = 0; step < 16; step++) {
          await tester.tap(find.byTooltip('Look down'));
          await tester.pump();
        }
        expect(await tester.runAsync(centreRed), closeTo(150, 2));
      }
      await tester.tap(find.byTooltip('Reset view'));
      await tester.pump();
      expect(await tester.runAsync(centreRed), initial);
      await tester.pumpWidget(const SizedBox());
      image.dispose();
      expect(tester.takeException(), isNull);
    });
  }
}
