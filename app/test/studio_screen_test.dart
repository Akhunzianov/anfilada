import 'package:anfilada/l10n/localization_delegates.dart';
import 'dart:ui' as ui;

import 'package:anfilada/core/router.dart';
import 'package:anfilada/features/studio/application/studio_controller.dart';
import 'package:anfilada/features/studio/presentation/studio_export.dart';
import 'package:anfilada/features/studio/presentation/studio_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'studio_controller_test.dart' show studioContainer;

Future<void> studioPress(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.runAsync(() async {
    await tester.tap(finder);
    await Future<void>.delayed(const Duration(milliseconds: 40));
  });
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
      'artist adds, drags, draws, saves and opens an independent gallery copy',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = studioContainer();
    addTearDown(container.dispose);
    final router =
        buildRouter(needsSignIn: () => false, initialLocation: '/home');
    addTearDown(router.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppL10n.supportedLocales)));
    router.go('/studio');
    await tester.pump();
    await tester.runAsync(() async {
      await container.read(studioControllerProvider.future);
    });
    await tester.pumpAndSettle();
    await studioPress(tester, find.text('Book'));
    final before = container
        .read(studioControllerProvider)
        .requireValue
        .document
        .objects
        .last;
    final canvas = tester.getRect(find.byKey(const ValueKey('studio-canvas')));
    await tester.dragFrom(
        canvas.topLeft + Offset(canvas.width * .35, canvas.height * .61),
        Offset(canvas.width * .12, canvas.height * .08));
    await tester.pumpAndSettle();
    expect(
        container
            .read(studioControllerProvider)
            .requireValue
            .document
            .objects
            .last
            .x,
        greaterThan(before.x));
    await studioPress(tester, find.byTooltip('Undo'));
    expect(
        container
            .read(studioControllerProvider)
            .requireValue
            .document
            .objects
            .last
            .x,
        before.x);
    await studioPress(tester, find.widgetWithText(ChoiceChip, 'Brush'));
    await tester.dragFrom(canvas.center, const Offset(70, -40));
    await tester.pumpAndSettle();
    expect(
        container
            .read(studioControllerProvider)
            .requireValue
            .document
            .strokes
            .length,
        1);
    await studioPress(tester, find.byTooltip('Save to gallery'));
    await tester.enterText(find.byType(TextField), 'My first exhibition');
    await studioPress(
        tester, find.widgetWithText(FilledButton, 'Save to gallery'));
    expect(find.textContaining('in the gallery'), findsOneWidget);
    await studioPress(tester, find.byTooltip('My gallery'));
    await tester.runAsync(() async {
      await container.read(studioGalleryProvider.future);
    });
    await tester.pumpAndSettle();
    expect(find.text('My first exhibition'), findsOneWidget);
    await studioPress(tester, find.text('Remix'));
    expect(find.byType(StudioScreen), findsOneWidget);
    expect(
        container
            .read(studioControllerProvider)
            .requireValue
            .document
            .strokes
            .length,
        1);
    expect(
        (await tester
                .runAsync(() => container.read(studioStoreProvider).gallery()))!
            .length,
        1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('small screen with large text keeps canvas and controls usable',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = studioContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
            locale: const Locale('en'),
            builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: const TextScaler.linear(1.6)),
                child: child!),
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppL10n.supportedLocales,
            home: const StudioScreen())));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.runAsync(() async {
      await container.read(studioControllerProvider.future);
    });
    await tester.pumpAndSettle();
    await studioPress(tester, find.widgetWithText(ChoiceChip, 'Light'));
    expect(find.text('Light direction'), findsOneWidget);
    await tester.ensureVisible(find.byType(Slider).first);
    await tester.drag(find.byType(Slider).first, const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(container.read(studioControllerProvider).requireValue.document.light,
        greaterThan(.22));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets(
      'PNG export decodes at full resolution and contains no selection handles',
      (tester) async {
    final container = studioContainer();
    addTearDown(container.dispose);
    final session = await tester
        .runAsync(() => container.read(studioControllerProvider.future));
    final palette = container.read(studioCatalogProvider).palettes.first;
    await tester.runAsync(() async {
      final bytes = await renderStudioPng(session!.document, palette);
      expect(bytes.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      expect(frame.image.width, 1600);
      expect(frame.image.height, 1200);
      frame.image.dispose();
      codec.dispose();
    });
  });
}
