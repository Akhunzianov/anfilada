import 'package:anfilada/l10n/localization_delegates.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:anfilada/features/expeditions/postcard_personalisation.dart';
import 'package:anfilada/features/expeditions/room_layout.dart';
import 'package:anfilada/core/session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:anfilada/features/expeditions/postcards.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'story_flow_test.dart' show openStoryApp, settleVasily;
import 'expedition_game_test.dart' show press;

void main() {
  testWidgets(
      'changed copies allow free reinspection, reject wrong answers and keep main progress',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = await openStoryApp(tester, expeditions: true);
    addTearDown(container.dispose);
    await press(tester, find.byKey(const ValueKey('story-location-home')));
    await press(tester, find.byKey(const ValueKey('home-changes')));
    expect(
        container
            .read(storyAdventureProvider(StoryLocation.home))
            .requireValue
            .id,
        'hermitage.home.changes');
    await press(tester, find.byKey(const ValueKey('adventure-start')));
    await settleVasily(tester);
    for (final answer in [0, 1, 0]) {
      expect(find.text('Original for comparison'), findsOneWidget);
      await press(tester, find.byKey(const ValueKey('changes-ready')));
      expect(find.text('Vasily’s playful copy · not the original'),
          findsOneWidget);
      await press(tester, find.byKey(const ValueKey('changes-peek')));
      expect(find.text('Original for comparison'), findsOneWidget);
      await press(tester, find.byKey(const ValueKey('changes-peek')));
      final before = container.read(adventureGameProvider).events.length;
      await press(
          tester, find.byKey(ValueKey('changes-answer-${(answer + 1) % 2}')));
      expect(container.read(adventureGameProvider).events.length, before);
      await press(tester, find.byKey(ValueKey('changes-answer-$answer')));
      expect(container.read(adventureGameProvider).events.length, before + 1);
      await press(tester, find.text('Next task'));
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets(
      'postcards require a finished visit and save once without rewards',
      (tester) async {
    final container = await openStoryApp(tester, expeditions: true);
    addTearDown(container.dispose);
    await press(tester, find.byKey(const ValueKey('story-location-museum')));
    await press(tester, find.byKey(const ValueKey('start-museum-case')));
    final story = container
        .read(storyAdventureProvider(StoryLocation.museum))
        .requireValue;
    final cards = container.read(postcardsProvider.notifier);
    expect(await tester.runAsync(() => cards.save(story, 'cup')), isFalse);
    await tester.runAsync(() => container
        .read(storyProgressProvider(StoryLocation.museum).notifier)
        .write(StoryCheckpoint(step: story.steps.length)));
    final xp = container.read(adventureGameProvider).xp;
    expect(await tester.runAsync(() => cards.save(story, 'unknown')), isFalse);
    expect(await tester.runAsync(() => cards.save(story, 'cup')), isTrue);
    expect(await tester.runAsync(() => cards.save(story, 'cup')), isTrue);
    expect(container.read(postcardsProvider).length, 1);
    expect(container.read(adventureGameProvider).xp, xp);
    expect(
        await tester.runAsync(
            () => cards.personalise(story.id, 'unknown', 'Hello', 'paw')),
        isFalse);
    expect(
        await tester.runAsync(
            () => cards.personalise(story.id, 'cup', 'x' * 141, 'paw')),
        isFalse);
    expect(
        await tester.runAsync(
            () => cards.personalise(story.id, 'cup', 'Hello', 'invalid')),
        isFalse);
    expect(
        await tester.runAsync(() =>
            cards.personalise(story.id, 'cup', ' My discovery! ', 'palace')),
        isTrue);
    expect(container.read(adventureGameProvider).xp, xp);
    container.invalidate(postcardsProvider);
    expect(container.read(postcardsProvider).single['favourite'], 'cup');
    expect(
        container.read(postcardsProvider).single['caption'], 'My discovery!');
    expect(container.read(postcardsProvider).single['stamp'], 'palace');
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final savedCard = container.read(postcardsProvider).single;
    expect(
        await tester.runAsync(
            () => container.read(roomLayoutProvider.notifier).pin(story.id)),
        isTrue);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppL10n.supportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
                body: SingleChildScrollView(
                    child: PersonalPostcard(card: savedCard))))));
    await tester.pumpAndSettle();
    expect(find.text('My discovery!'), findsOneWidget);
    expect(find.byIcon(Icons.account_balance), findsOneWidget);
    final boundary = tester.renderObject<RenderRepaintBoundary>(find
        .descendant(
            of: find.byType(PersonalPostcard),
            matching: find.byType(RepaintBoundary))
        .first);
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1);
      try {
        return await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
    });
    expect(bytes!.buffer.asUint8List().take(8).toList(),
        [137, 80, 78, 71, 13, 10, 26, 10]);
    expect(bytes.lengthInBytes, greaterThan(1000));
    await tester.runAsync(() =>
        File('${Directory.systemTemp.path}/anfilada-personal-postcard.png')
            .writeAsBytes(bytes.buffer.asUint8List()));
    await press(tester, find.byKey(const ValueKey('postcard-personalise')));
    expect(tester.takeException(), isNull);
    await tester.enterText(
        find.byKey(const ValueKey('postcard-caption')), 'My discovery!');
    await press(
        tester, find.byKey(const ValueKey('postcard-personalise-save')));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    container.read(sessionProvider.notifier).state = AuthSession(
        accessToken: 'header.${base64Url.encode(utf8.encode(jsonEncode({
                  'sub': 'another-account'
                }))).replaceAll('=', '')}.signature',
        refreshToken: 'unused');
    expect(container.read(postcardsProvider), isEmpty);
    expect(container.read(roomLayoutProvider)['postcard'], isNull);
    container.read(sessionProvider.notifier).state = null;
    expect(container.read(postcardsProvider).length, 1);
    expect(container.read(roomLayoutProvider)['postcard'], story.id);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
