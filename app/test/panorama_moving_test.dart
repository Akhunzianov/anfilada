import 'package:anfilada/l10n/localization_delegates.dart';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import 'package:anfilada/design/tokens.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:anfilada/features/battles/territory/panorama/panorama_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/features/battles/territory/panorama/panorama_camera.dart';
import 'package:anfilada/features/battles/territory/panorama/panorama_expedition.dart';
import 'panorama_surface_test.dart' show sphereFixture;

void main() {
  testWidgets('a visible doorway arrow moves to the linked panorama',
      (tester) async {
    final image =
        (await tester.runAsync(() => sphereFixture(cubeAtlas: true)))!;
    int? destination;
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      locale: const Locale('en'),
      localizationsDelegates: appLocalizationDelegates,
      supportedLocales: AppL10n.supportedLocales,
      home: Scaffold(
          body: PanoramaSurface(
        image: image,
        cubeAtlas: true,
        exits: const [PanoramaExit(1, 0, 0), PanoramaExit(2, pi, 0)],
        onMove: (target) => destination = target,
      )),
    ));
    await tester
        .runAsync(() => ui.FragmentProgram.fromAsset('shaders/panorama.frag'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Move forward'), findsOneWidget);
    await tester.tap(find.byTooltip('Move forward'));
    expect(destination, 1);
    await tester.pumpWidget(const SizedBox());
    image.dispose();
    expect(tester.takeException(), isNull);
  });
  test('hotspot projection follows camera and hides exits behind viewer', () {
    final camera = PanoramaCamera();
    final center = camera.project(0, 0, 600, 400);
    expect(center?.$1, closeTo(300, .01));
    expect(center?.$2, closeTo(200, .01));
    expect(camera.project(pi, 0, 600, 400), isNull);
    expect(
      PanoramaCamera(yaw: pi / 2).project(pi / 2, 0, 600, 400)?.$1,
      closeTo(300, .01),
    );
  });
  test('expedition progress roundtrips without losing guesses', () {
    final game = PanoramaExpedition.start(
      roomCount: 6,
      random: Random(5),
    ).answer(0).next();
    final loaded = PanoramaExpedition.fromJson(game.toJson(), roomCount: 6);
    expect(loaded.deck, game.deck);
    expect(loaded.index, 1);
    expect(loaded.history.single.guess, 0);
  });
}
