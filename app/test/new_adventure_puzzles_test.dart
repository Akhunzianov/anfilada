import 'dart:convert';
import 'dart:io';
import 'package:anfilada/core/bundled_content.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/core/progress_sync.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:anfilada/features/expeditions/expedition_plan.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'story_flow_test.dart' show openStoryApp;
import 'expedition_game_test.dart'
    show press, openHomeTask, planner, finishField;

void main() {
  testWidgets(
      'new cases are immediately playable and preserve the main checkpoint',
      (tester) async {
    final container = await openStoryApp(tester, expeditions: true);
    addTearDown(container.dispose);
    await press(tester, find.byKey(const ValueKey('story-location-home')));
    await container
        .read(storyProgressProvider(StoryLocation.home).notifier)
        .write(const StoryCheckpoint(step: 4, puzzle: [2, 0, 1]));
    await press(tester, find.byKey(const ValueKey('home-new-cases')));
    final story =
        container.read(storyAdventureProvider(StoryLocation.home)).requireValue;
    expect(story.id, 'hermitage.case.postcard.home');
    expect(
        story.steps
            .where((step) => step.taskId != null)
            .map((step) => step.taskId),
        [
          'postcard-home-portrait',
          'postcard-home-table',
          'postcard-home-return',
          'postcard-home-evidence',
          'postcard-home-final'
        ]);
    expect(container.read(adventureGameProvider).xp, 0);
    await press(tester, find.byKey(const ValueKey('home-new-cases')));
    expect(container.read(storyProgressProvider(StoryLocation.home)).step, 4);
    expect(container.read(storyProgressProvider(StoryLocation.home)).puzzle,
        [2, 0, 1]);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets('matching requires every correct pair and awards once',
      (tester) async {
    final container = await openStoryApp(tester, expeditions: true);
    addTearDown(container.dispose);
    await openHomeTask(tester, container, 'home-genre-match');
    await press(tester, find.byKey(const ValueKey('match-left-0')));
    await press(tester, find.byKey(const ValueKey('match-right-0')));
    expect(find.byKey(const ValueKey('match-retry')), findsOneWidget);
    expect(container.read(adventureGameProvider).xp, 0);
    for (final pair in [(0, 2), (1, 0), (2, 1)]) {
      await press(tester, find.byKey(ValueKey('match-left-${pair.$1}')));
      await press(tester, find.byKey(ValueKey('match-right-${pair.$2}')));
    }
    expect(container.read(storyProgressProvider(StoryLocation.home)).solved,
        isTrue);
    expect(container.read(adventureGameProvider).xp, 50);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets(
      'detail hunt checks each actual tap and retains partial discoveries',
      (tester) async {
    final container = await openStoryApp(tester, expeditions: true);
    addTearDown(container.dispose);
    await openHomeTask(tester, container, 'home-breakfast-hunt');
    Future<void> point(double x, double y) async {
      final image = find.byKey(const ValueKey('detail-hunt-image'));
      await tester.ensureVisible(image);
      final origin = tester.getTopLeft(image), size = tester.getSize(image);
      await tester.runAsync(() async {
        await tester.tapAt(origin + Offset(size.width * x, size.height * y));
        await Future<void>.delayed(const Duration(milliseconds: 180));
      });
      await tester.pumpAndSettle();
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
    }

    await point(.95, .5);
    expect(find.byKey(const ValueKey('hunt-hint')), findsOneWidget);
    expect(container.read(adventureGameProvider).events, isEmpty);
    await tester.runAsync(() async {
      for (var index = 0; index < 10; index++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      }
      for (var index = 0; index < 5; index++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await Future<void>.delayed(const Duration(milliseconds: 180));
    });
    await tester.pumpAndSettle();
    expect(container.read(storyProgressProvider(StoryLocation.home)).puzzle,
        [250, 625]);
    expect(container.read(adventureGameProvider).coins, 0);
    await point(.265, .50);
    await point(.58, .53);
    expect(container.read(storyProgressProvider(StoryLocation.home)).solved,
        isTrue);
    expect(container.read(adventureGameProvider).coins, 10);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets(
      'home evidence rejects partial answers and requires the whole set',
      (tester) async {
    final container = await openStoryApp(tester, expeditions: true);
    addTearDown(container.dispose);
    await openHomeTask(tester, container, 'home-table-evidence');
    for (final index in [0, 2]) {
      await press(tester, find.byKey(ValueKey('evidence-$index')));
    }
    await press(tester, find.byKey(const ValueKey('evidence-check')));
    expect(find.byKey(const ValueKey('evidence-hint')), findsOneWidget);
    expect(container.read(adventureGameProvider).coins, 0);
    await press(tester, find.byKey(const ValueKey('evidence-3')));
    await press(tester, find.byKey(const ValueKey('evidence-check')));
    expect(container.read(adventureGameProvider).coins, 10);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets(
      'museum evidence uses observation answers without painting previews',
      (tester) async {
    final container = await openStoryApp(tester, expeditions: true);
    addTearDown(container.dispose);
    await press(tester, find.byKey(const ValueKey('story-location-museum')));
    await planner(tester, 'palace-detectives', '195', length: 6);
    for (var index = 0; index < 2; index++) {
      await finishField(tester);
      await press(tester, find.text('Next task'));
    }
    expect(find.byType(Image), findsNothing);
    for (final index in [0, 2, 3]) {
      await press(tester, find.byKey(ValueKey('evidence-$index')));
    }
    await press(tester, find.byKey(const ValueKey('evidence-check')));
    expect(container.read(adventureGameProvider).xp, 90);
    expect(container.read(adventureGameProvider).coins, 18);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  for (final version in [2, 3]) {
    test('completed home version $version continues at its first new task',
        () async {
      final ending = version == 2 ? 10 : 16;
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(overrides: [
        bundledContentProvider.overrideWithValue(BundledContent.fromJsonString(
            File('assets/content.json').readAsStringSync())),
        preferencesProvider.overrideWithValue(prefs),
      ]);
      addTearDown(container.dispose);
      final owner = container.read(progressOwnerProvider);
      await prefs.setString(
          'anfilada.story.v2.$owner.hermitage.hermitage.home.$version',
          jsonEncode(StoryCheckpoint(step: ending + 1).toJson()));
      expect(container.read(storyProgressProvider(StoryLocation.home)).step,
          ending);
    });
  }
  test(
      'existing daily run keeps its original task identities when content grows',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [
      bundledContentProvider.overrideWithValue(BundledContent.fromJsonString(
          File('assets/content.json').readAsStringSync())),
      preferencesProvider.overrideWithValue(prefs),
    ]);
    addTearDown(container.dispose);
    final owner = container.read(progressOwnerProvider);
    const date = '2026-11-09';
    await prefs.setString(
        'anfilada.story.v2.$owner.hermitage.hermitage.home.daily.$date.1',
        jsonEncode(const StoryCheckpoint(step: 2).toJson()));
    container.read(homeDailyRunProvider.notifier).state = date;
    await container.read(storyDocumentProvider.future);
    final story =
        container.read(storyAdventureProvider(StoryLocation.home)).requireValue;
    expect(
        story.steps
            .where((step) => step.taskId != null)
            .map((step) => step.taskId),
        ['home-vasily-duel', 'home-actor', 'home-curator']);
  });
}
