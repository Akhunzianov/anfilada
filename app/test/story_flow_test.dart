import 'package:anfilada/core/progress_sync.dart';
import 'dart:ui' as ui;
import 'package:anfilada/app.dart';
import 'package:anfilada/core/bundled_content.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:anfilada/features/story/presentation/story_panorama.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fixtures.dart';
import 'package:anfilada/features/expeditions/expedition_plan.dart';
import 'panorama_surface_test.dart' show sphereFixture;

Future<void> press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.runAsync(() async {
    await tester.tap(finder);
    await Future<void>.delayed(const Duration(milliseconds: 80));
  });
  await tester.pumpAndSettle();
  await settleVasily(tester);
}

Future<void> settleVasily(WidgetTester tester) async {
  for (final id in ['vasily-intro-proceed', 'vasily-success-stay']) {
    final choice = find.byKey(ValueKey(id));
    if (choice.evaluate().isNotEmpty) {
      await tester.ensureVisible(choice);
      await tester.runAsync(() async {
        await tester.tap(choice);
        await Future<void>.delayed(const Duration(milliseconds: 80));
      });
      await tester.pumpAndSettle();
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pumpAndSettle();
    }
  }
}

Future<ProviderContainer> openStoryApp(WidgetTester tester,
    {bool expeditions = false, bool freshHome = false}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final content =
      await tester.runAsync(() => rootBundle.loadString('assets/content.json'));
  final image = (await tester.runAsync(sphereFixture))!;
  addTearDown(image.dispose);
  await tester
      .runAsync(() => ui.FragmentProgram.fromAsset('shaders/panorama.frag'));
  final container = ProviderContainer(overrides: [
    expeditionsEnabledProvider.overrideWithValue(expeditions),
    storyPanoramaProvider.overrideWith((ref) async => image),
    ...fixtureOverrides,
    bundledContentProvider
        .overrideWithValue(BundledContent.fromJsonString(content!)),
    preferencesProvider.overrideWithValue(prefs),
    localeProvider.overrideWith((ref) => 'en'),
  ]);
  // Existing exercise tests intentionally continue the older chapter. New-guest
  // onboarding has a separate test with no saved chapter selection.
  if (!freshHome) {
    await prefs.setBool(
        'anfilada.home.bonus.${container.read(progressOwnerProvider)}', false);
  }
  await tester.pumpWidget(UncontrolledProviderScope(
      container: container, child: const AnfiladaApp()));
  await tester.pumpAndSettle();
  return container;
}

Future<void> finishBonusTasks(WidgetTester tester, ProviderContainer container,
    StoryLocation location) async {
  final story = container.read(storyAdventureProvider(location)).requireValue;
  final rewards = container.read(outboxProvider).pending.length;
  while (true) {
    final checkpoint = container.read(storyProgressProvider(location));
    final step = story.steps[checkpoint.step];
    final data = step.interaction;
    if (data == null) break;
    if (step.kind == StoryTaskKind.mosaic) {
      final values = [...data.initial];
      for (var index = 0; index < values.length; index++) {
        final other = values.indexOf(index);
        if (other == index) continue;
        await press(tester, find.byKey(ValueKey('mosaic-tile-$index')));
        await press(tester, find.byKey(ValueKey('mosaic-tile-$other')));
        final value = values[index];
        values[index] = values[other];
        values[other] = value;
      }
    } else if (step.kind == StoryTaskKind.order) {
      await press(tester, find.byKey(const ValueKey('order-check')));
      expect(container.read(storyProgressProvider(location)).solved, isFalse);
      final values = [...data.initial];
      for (var index = 0; index < values.length; index++) {
        var slot = values.indexOf(index);
        while (slot > index) {
          await press(tester, find.byKey(ValueKey('order-up-$slot')));
          final value = values[slot];
          values[slot] = values[slot - 1];
          values[slot - 1] = value;
          slot--;
        }
      }
      await press(tester, find.byKey(const ValueKey('order-check')));
    } else {
      await press(tester, find.byKey(const ValueKey('pattern-ready')));
      await press(
          tester,
          find.byKey(ValueKey(
              'pattern-symbol-${(data.solution.first + 1) % data.labels.length}')));
      expect(container.read(storyProgressProvider(location)).puzzle, isEmpty);
      for (final symbol in data.solution) {
        await press(tester, find.byKey(ValueKey('pattern-symbol-$symbol')));
      }
    }
    expect(container.read(storyProgressProvider(location)).solved, isTrue);
    expect(container.read(outboxProvider).pending.length, rewards);
    await press(tester, find.text('Next task'));
  }
}

void main() {
  testWidgets(
      'optional activities explain themselves and retain a story return',
      (tester) async {
    final container = await openStoryApp(tester);
    addTearDown(container.dispose);
    await press(tester, find.byKey(const ValueKey('story-location-home')));
    await press(tester, find.byKey(const ValueKey('adventure-start')));
    await press(tester, find.byKey(const ValueKey('story-back')));
    await press(tester, find.byKey(const ValueKey('footer-2')));
    await press(tester, find.text('More activities'));
    await press(
        tester, find.byTooltip('What is this and how do I play?').first);
    expect(find.textContaining('Routes, rooms and quests.'), findsOneWidget);
    await press(tester, find.text('Cancel'));
    await press(tester, find.text("Vasily's missions"));
    expect(find.byKey(const ValueKey('footer-0')), findsOneWidget);
    await press(tester, find.byKey(const ValueKey('footer-0')));
    expect(find.text('Your adventure'), findsWidgets);
    await press(tester, find.byKey(const ValueKey('adventure-start')));
    expect(find.text('The first key is overhead'), findsWidgets);
    await closeApp(tester);
  });

  for (final size in [const Size(390, 844), const Size(1366, 768)]) {
    testWidgets('museum chapter completes without menus at $size',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = await openStoryApp(tester);
      addTearDown(container.dispose);
      expect(
          find.byKey(const ValueKey('story-location-museum')), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      await press(tester, find.byKey(const ValueKey('story-location-museum')));
      await press(tester, find.byKey(const ValueKey('adventure-start')));
      final story = container
          .read(storyAdventureProvider(StoryLocation.museum))
          .requireValue;
      for (final step
          in story.steps.where((s) => s.kind == StoryTaskKind.quest)) {
        final quest =
            container.read(bundledContentProvider).quest(step.questId!, 'en')!;
        if (step.id == 'breakfast') {
          final wrong = (quest.answerIndex + 1) % quest.options.length;
          await press(tester, find.byKey(ValueKey('story-answer-$wrong')));
          expect(
              container
                  .read(storyProgressProvider(StoryLocation.museum))
                  .solved,
              isFalse);
        }
        await press(
            tester, find.byKey(ValueKey('story-answer-${quest.answerIndex}')));
        expect(find.text(quest.story), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
        await press(tester, find.text('Next task'));
      }
      final questSteps = story.steps.where((s) => s.questId != null).toList();
      for (final step in questSteps) {
        final q =
            container.read(bundledContentProvider).quest(step.questId!, 'en')!;
        await press(
            tester,
            find.widgetWithText(
                OutlinedButton, q.picture?.caption ?? q.prompt));
      }
      await press(tester, find.text('Next task'));
      await finishBonusTasks(tester, container, StoryLocation.museum);
      await press(tester, find.text('Keep my discoveries'));
      expect(find.text('Our discoveries'), findsOneWidget);
      expect(container.read(storyProgressProvider(StoryLocation.home)).step, 0);
      expect(container.read(outboxProvider).pending, hasLength(3));
      await press(tester, find.byKey(const ValueKey('story-back')));
      await press(tester, find.byKey(const ValueKey('footer-1')));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)));
        if (!container.read(storyRestSyncProvider).isLoading) break;
      }
      await tester.pumpAndSettle();
      expect((await container.read(profileProvider.future)).coins, 15);
      expect(tester.takeException(), isNull);
      await closeApp(tester);
    });
  }

  testWidgets('home story embeds spot, memory, restoration and saved drawing',
      (tester) async {
    tester.view.physicalSize = const Size(1366, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = await openStoryApp(tester);
    addTearDown(container.dispose);
    await press(tester, find.byKey(const ValueKey('story-location-home')));
    await press(tester, find.byKey(const ValueKey('adventure-start')));
    final panoramaQuest =
        container.read(bundledContentProvider).quest('the-tent-roof', 'en')!;
    await press(tester,
        find.byKey(ValueKey('story-answer-${panoramaQuest.answerIndex}')));
    await press(tester, find.text('Next task'));
    final image = find.byKey(const ValueKey('mission-spot-image'));
    await Scrollable.ensureVisible(tester.element(image), alignment: 1);
    final rect = tester.getRect(image);
    await tester
        .tapAt(rect.topLeft + Offset(rect.width * .85, rect.height * .9));
    await tester.pumpAndSettle();
    await settleVasily(tester);
    await press(tester, find.text('Next task'));
    for (final pair in [
      [0, 5],
      [1, 4],
      [2, 3]
    ]) {
      for (final index in pair) {
        await press(tester, find.byKey(ValueKey('story-memory-$index')));
      }
    }
    await press(tester, find.text('Next task'));
    await press(tester, find.byKey(const ValueKey('story-strip-up-1')));
    await press(tester, find.byKey(const ValueKey('story-strip-up-2')));
    await press(tester, find.text('Next task'));
    final quest = container
        .read(bundledContentProvider)
        .quest('the-feathered-musician', 'en')!;
    await press(
        tester, find.byKey(ValueKey('story-answer-${quest.answerIndex}')));
    await press(tester, find.text('Next task'));
    await press(tester, find.text('Add a star'));
    await press(tester, find.text('Add my drawing'));
    await press(tester, find.text('Next task'));
    await finishBonusTasks(tester, container, StoryLocation.home);
    await press(tester, find.text('Keep my discoveries'));
    expect(find.text('Our discoveries'), findsOneWidget);
    expect(container.read(storyProgressProvider(StoryLocation.home)).ink,
        isNotEmpty);
    expect(tester.takeException(), isNull);
    await closeApp(tester);
  });

  testWidgets('exit, profile and resume keep the right location and checkpoint',
      (tester) async {
    final container = await openStoryApp(tester);
    addTearDown(container.dispose);
    await press(tester, find.byKey(const ValueKey('story-location-home')));
    await press(tester, find.byKey(const ValueKey('adventure-start')));
    await press(tester, find.byKey(const ValueKey('story-back')));
    expect(find.byKey(const ValueKey('adventure-start')), findsOneWidget);
    expect(find.byKey(const ValueKey('story-location-home')), findsNothing);
    expect(container.read(storyProgressProvider(StoryLocation.home)).step, 1);
    expect(find.text('More activities'), findsNothing);
    expect(find.text('Artist’s studio'), findsNothing);
    await press(tester, find.byKey(const ValueKey('footer-2')));
    await press(tester, find.byKey(const ValueKey('footer-0')));
    await press(tester, find.byKey(const ValueKey('adventure-start')));
    expect(find.text('The first key is overhead'), findsWidgets);
    expect(container.read(storyProgressProvider(StoryLocation.home)).step, 1);
    expect(container.read(storyProgressProvider(StoryLocation.museum)).step, 0);
    await closeApp(tester);
  });
}
