import 'package:anfilada/l10n/localization_delegates.dart';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:anfilada/core/bundled_content.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/tokens.dart';
import 'package:anfilada/features/battles/territory/panorama/panorama_providers.dart';
import 'package:anfilada/features/battles/territory/panorama/panorama_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'panorama_surface_test.dart' show sphereFixture;

void main() {
  for (final width in [390.0, 1280.0]) {
    testWidgets('full offline expedition and replay at width $width',
        (tester) async {
      tester.view.physicalSize = Size(width, 950);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final image = (await tester.runAsync(sphereFixture))!;
      final container = ProviderContainer(overrides: [
        bundledContentProvider.overrideWithValue(BundledContent.fromJsonString(
            File('assets/content.json').readAsStringSync())),
        localeProvider.overrideWith((ref) => 'en'),
        panoramaImagesProvider
            .overrideWith((ref) async => List<ui.Image>.filled(6, image)),
      ]);
      addTearDown(container.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildAppTheme(),
            locale: const Locale('en'),
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppL10n.supportedLocales,
            home: const PanoramaScreen(),
          )));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start a 360° expedition'));
      await tester.pump();
      await tester.runAsync(() async {
        await ui.FragmentProgram.fromAsset('shaders/panorama.frag');
      });
      await tester.pumpAndSettle();
      for (var round = 0; round < 6; round++) {
        final target = container.read(panoramaExpeditionProvider)!.target;
        final confirm = find.byKey(const ValueKey('panorama-confirm'));
        await tester.scrollUntilVisible(confirm, 300);
        await tester.pumpAndSettle();
        expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
        expect(find.text('Copy official panorama link'), findsNothing);
        final choice = find.byKey(ValueKey('territory-room-$target'));
        await tester.ensureVisible(choice);
        await tester.pumpAndSettle();
        await tester.tap(choice);
        await tester.pump();
        await tester.ensureVisible(confirm);
        await tester.pumpAndSettle();
        await tester.tap(confirm);
        await tester.pumpAndSettle();
        expect(find.text('You found the room!'), findsOneWidget);
        final next =
            find.text(round == 5 ? 'See expedition results' : 'Next interior');
        await tester.scrollUntilVisible(next, 200);
        await tester.pumpAndSettle();
        await tester.tap(next);
        await tester.pumpAndSettle();
      }
      expect(find.text('Expedition complete!'), findsOneWidget);
      expect(find.text('6 / 6'), findsOneWidget);
      final replay = find.text('Another expedition');
      await tester.scrollUntilVisible(replay, -200);
      await tester.pumpAndSettle();
      await tester.tap(replay);
      await tester.pumpAndSettle();
      expect(container.read(panoramaExpeditionProvider)!.history, isEmpty);
      await tester.pumpWidget(const SizedBox());
      image.dispose();
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('missing panorama pack gives an actionable offline state',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
        overrides: [
          localeProvider.overrideWith((ref) => 'en'),
          panoramaImagesProvider.overrideWith(
              (ref) async => throw const FormatException('missing')),
        ],
        child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppL10n.supportedLocales,
            home: PanoramaScreen())));
    await tester.pumpAndSettle();
    expect(find.textContaining('panorama pack is missing'), findsOneWidget);
    expect(find.text('Start a 360° expedition'), findsNothing);
  });
}
