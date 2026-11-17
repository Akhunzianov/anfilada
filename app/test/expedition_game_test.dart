import 'dart:io';
import 'package:anfilada/core/api_client_stub.dart';
import 'package:anfilada/core/bundled_content.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/design/widgets.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:anfilada/features/expeditions/game_model.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'story_flow_test.dart' show openStoryApp;

Future<void> press(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.runAsync(() async {
    await tester.tap(target);
    await Future<void>.delayed(const Duration(milliseconds: 80));
  });
  await tester.pumpAndSettle();
  await tester
      .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
  await tester.pumpAndSettle();
}

BundledContent content() => BundledContent.fromJsonString(
    File('assets/content.json').readAsStringSync());
Map<String, Object?> event(String id, DateTime time,
        {List<int> answers = const [1], String? key}) =>
    {
      'task_id': id,
      'occurred_at': time.toUtc().toIso8601String(),
      'answers': id == '249-table' && answers.length == 1 && answers.first == 1
          ? [2]
          : answers,
      'idempotency_key': key ?? '$id:$time'
    };
Future<void> planner(WidgetTester tester, String route, String room,
    {int? length}) async {
  await press(tester, find.byKey(ValueKey('route-$route')));
  await press(tester, find.byKey(ValueKey('room-$room')));
  if (length != null) {
    await press(tester, find.byKey(ValueKey('length-$length')));
  }
  await press(tester, find.byKey(const ValueKey('build-expedition')));
  await press(tester, find.byKey(const ValueKey('adventure-start')));
}

Future<void> finishField(WidgetTester tester) async {
  if (find.byKey(const ValueKey('field-arrived')).evaluate().isNotEmpty) {
    await press(tester, find.byKey(const ValueKey('field-arrived')));
  }
  await press(tester, find.byKey(const ValueKey('field-explore')));
  await press(tester, find.byKey(const ValueKey('field-return')));
  final container =
      ProviderScope.containerOf(tester.element(find.byType(StoryFrame)));
  final story =
      container.read(storyAdventureProvider(StoryLocation.museum)).requireValue;
  final checkpoint =
      container.read(storyProgressProvider(StoryLocation.museum));
  final id = story.steps[checkpoint.step].taskId!;
  final question = (container
          .read(adventureCatalogueProvider)
          .task(id)!['questions']! as List<Object?>)
      .first! as Map<String, Object?>;
  await press(
      tester, find.byKey(ValueKey('museum-answer-${question['answer']}')));
}

Future<void> openHomeTask(
    WidgetTester tester, ProviderContainer container, String id) async {
  await press(tester, find.byKey(const ValueKey('story-location-home')));
  final story =
      container.read(storyAdventureProvider(StoryLocation.home)).requireValue;
  final index = story.steps.indexWhere((step) => step.taskId == id);
  await container
      .read(storyProgressProvider(StoryLocation.home).notifier)
      .write(StoryCheckpoint(step: index));
  GoRouter.of(tester.element(find.byType(StoryFrame))).go('/story/home?map=1');
  await tester.pumpAndSettle();
}

void main() {
  test('Moscow days, streak gaps and calendar challenges are deterministic',
      () {
    final catalogue = AdventureCatalogue(content().expeditionDocument);
    final first = event('249-table', DateTime.utc(2026, 11, 9, 20, 59));
    final second = event('249-table', DateTime.utc(2026, 11, 9, 21, 1));
    expect(eventDay(first), '2026-11-09');
    expect(eventDay(second), '2026-11-10');
    expect(gameTotals(catalogue, [first, first]).xp, 50);
    expect(gameTotals(catalogue, [first, second]).xp, 80);
    expect(
        AdventureStatus(catalogue, [first, second],
                now: DateTime.utc(2026, 11, 10, 12))
            .streak,
        2);
    expect(
        AdventureStatus(catalogue, [first, second],
                now: DateTime.utc(2026, 11, 13, 12))
            .streak,
        0);
    expect(periodStart(DateTime.utc(2026, 11, 9), 'weekly'),
        DateTime.utc(2026, 11, 9));
    expect(periodStart(DateTime.utc(2027, 1, 2), 'monthly'),
        DateTime.utc(2027, 1, 1));
  });
  test('demo rewards persist and reject conflicting replay keys', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final api = StubApiClient(content: content(), preferences: prefs);
    final first = event('249-table', DateTime.now(), key: 'same-event');
    await api.syncAdventureEvents([first, first]);
    expect((await api.getAdventureState())['xp'], 50);
    final changed = {...first, 'task_id': '254-hands'};
    final result = await api.syncAdventureEvents([changed]);
    expect((result['results']! as List).first['accepted'], false);
    final restored = StubApiClient(content: content(), preferences: prefs);
    expect((await restored.getProfile()).coins, 10);
    await restored.syncAdventureEvents([first]);
    expect((await restored.getProfile()).coins, 10);
  });
  testWidgets(
      'museum planner creates real-world tasks without painting previews and unlocks badges',
      (tester) async {
    final container = await openStoryApp(tester, expeditions: true);
    addTearDown(container.dispose);
    await press(tester, find.byKey(const ValueKey('story-location-museum')));
    await planner(tester, 'details', '249');
    expect(find.byType(PictureBanner), findsNothing);
    expect(find.byType(Image), findsNothing);
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(find.text('Vasily’s hunch · help me test it'), findsOneWidget);
    await press(tester, find.byKey(const ValueKey('museum-answer-1')));
    expect(container.read(adventureGameProvider).events, isEmpty);
    expect(container.read(adventureGameProvider).xp, 0);
    expect(
        find.byKey(const ValueKey('museum-observation-hint')), findsOneWidget);
    expect(container.read(storyProgressProvider(StoryLocation.museum)).solved,
        isFalse);
    await finishField(tester);
    expect(find.text('You corrected my notes!'), findsOneWidget);
    expect(container.read(adventureGameProvider).xp, 50);
    expect(container.read(adventureGameProvider).coins, 10);
    expect(container.read(adventureStatusProvider).badges, contains('first'));
    expect(find.byKey(const ValueKey('task-reward')), findsOneWidget);
    await press(tester, find.byKey(const ValueKey('story-back')));
    await press(tester, find.text('I’m in another room / change route'));
    await planner(tester, 'people', '254');
    await finishField(tester);
    expect(
        container.read(adventureStatusProvider).badges, contains('explorer'));
    expect(container.read(adventureGameProvider).xp, 70);
    expect(container.read(outboxProvider).pending, isEmpty);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets(
      'Vasily battle can be lost, retried and won without farming rewards',
      (tester) async {
    final container = await openStoryApp(tester, expeditions: true);
    addTearDown(container.dispose);
    await openHomeTask(tester, container, 'home-vasily-duel');
    for (var i = 0; i < 3; i++) {
      await press(tester, find.byKey(const ValueKey('duel-answer-0')));
    }
    expect(find.byKey(const ValueKey('duel-retry')), findsOneWidget);
    expect(container.read(adventureGameProvider).events, isEmpty);
    await press(tester, find.byKey(const ValueKey('duel-retry')));
    for (final answer in [0, 1, 2]) {
      await press(tester, find.byKey(ValueKey('duel-answer-$answer')));
    }
    await press(tester, find.byKey(const ValueKey('duel-complete')));
    expect(container.read(storyProgressProvider(StoryLocation.home)).solved,
        isTrue,
        reason: find
            .byType(Text)
            .evaluate()
            .map((element) => (element.widget as Text).data)
            .join(' | '));
    expect(container.read(adventureStatusProvider).badges, contains('rival'));
    expect(container.read(adventureGameProvider).coins, 10);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets(
      'creative exhibition keeps its title and selection for solution review',
      (tester) async {
    final container = await openStoryApp(tester, expeditions: true);
    addTearDown(container.dispose);
    await openHomeTask(tester, container, 'home-curator');
    for (final index in [0, 1, 2]) {
      await press(tester, find.byKey(ValueKey('curate-$index')));
    }
    await tester.enterText(find.byType(TextField), 'Tiny theatre');
    await press(tester, find.byKey(const ValueKey('curate-complete')));
    expect(find.text('Tiny theatre'), findsOneWidget);
    final story =
        container.read(storyAdventureProvider(StoryLocation.home)).requireValue;
    final checkpoint =
        container.read(storyProgressProvider(StoryLocation.home));
    final level = story
        .levels(checkpoint)
        .firstWhere((level) => level.step.taskId == 'home-curator');
    GoRouter.of(tester.element(find.byType(StoryFrame)))
        .go('/solutions/home/${level.number}');
    await tester.pumpAndSettle();
    expect(find.text('Tiny theatre'), findsOneWidget);
    expect(container.read(adventureGameProvider).events.length, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets('colour laboratory requires three correct mixtures',
      (tester) async {
    final container = await openStoryApp(tester, expeditions: true);
    addTearDown(container.dispose);
    await openHomeTask(tester, container, 'home-palette');
    for (final pair in [
      [0, 1],
      [1, 2],
      [0, 2]
    ]) {
      for (final paint in pair) {
        await press(tester, find.byKey(ValueKey('paint-$paint')));
      }
      await press(tester, find.byKey(const ValueKey('paint-mix')));
    }
    expect(container.read(storyProgressProvider(StoryLocation.home)).solved,
        isTrue);
    expect(container.read(adventureGameProvider).events.length, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
