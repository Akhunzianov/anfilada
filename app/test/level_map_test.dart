import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'story_flow_test.dart' show openStoryApp, press;
import 'story_road_test.dart' show story;

void main() {
  test(
      'only the first unfinished level can be entered and partial state survives',
      () {
    final adventure = story();
    const partial = StoryCheckpoint(step: 1, attempts: [0], puzzle: [2, 1]);
    expect(adventure.checkpointForLevel(1, partial), same(partial));
    expect(adventure.checkpointForLevel(2, partial), isNull);
    expect(adventure.checkpointForLevel(0, partial), isNull);
    expect(adventure.checkpointForLevel(999, partial), isNull);
    const completed = StoryCheckpoint(step: 1, solved: true, ink: [
      [.1, .2]
    ]);
    expect(adventure.checkpointForLevel(1, completed), isNull);
    final next = adventure.checkpointForLevel(2, completed)!;
    expect(next.step, 2);
    expect(next.ink, completed.ink);
    expect(next.attempts, isEmpty);
  });
  for (final location in StoryLocation.values) {
    testWidgets(
        'all $location solutions render without writing to the ledger or progress',
        (tester) async {
      final container = await openStoryApp(tester);
      addTearDown(container.dispose);
      await tester.pumpAndSettle();
      await container.read(storyDocumentProvider.future);
      final adventure =
          container.read(storyAdventureProvider(location)).requireValue;
      final complete = StoryCheckpoint(step: adventure.steps.length, ink: [
        [.1, .2, .3, .4]
      ]);
      await container
          .read(storyProgressProvider(location).notifier)
          .write(complete);
      final pending = container.read(outboxProvider).pending.length;
      final router = GoRouter.of(tester.element(find.byType(StoryFrame)));
      for (final level in adventure.levels(complete)) {
        router.go('/solutions/${location.name}/${level.number}');
        await tester.pumpAndSettle();
        expect(find.text(level.step.title), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(container.read(storyProgressProvider(location)), same(complete));
        expect(container.read(outboxProvider).pending.length, pending);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  }
  for (final size in [const Size(390, 844), const Size(1366, 768)]) {
    testWidgets(
        'checked levels review without changing progress or rewards at $size',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = await openStoryApp(tester);
      addTearDown(container.dispose);
      await press(tester, find.byKey(const ValueKey('story-location-museum')));
      final locked = tester.widget<FilledButton>(
          find.byKey(const ValueKey('map-level-2-locked')));
      expect(locked.onPressed, isNull);
      await press(tester, find.byKey(const ValueKey('map-level-1-current')));
      final adventure = container
          .read(storyAdventureProvider(StoryLocation.museum))
          .requireValue;
      final level = adventure
          .levels(container.read(storyProgressProvider(StoryLocation.museum)))
          .first;
      final quest = container
          .read(bundledContentProvider)
          .quest(level.step.questId!, 'en')!;
      await press(
          tester, find.byKey(ValueKey('story-answer-${quest.answerIndex}')));
      await press(tester, find.text('Next task'));
      await press(tester, find.byKey(const ValueKey('footer-0')));
      expect(find.byKey(const ValueKey('map-level-1-done')), findsOneWidget);
      expect(find.byKey(const ValueKey('map-level-2-current')), findsOneWidget);
      final before =
          container.read(storyProgressProvider(StoryLocation.museum));
      final pending = container.read(outboxProvider).pending.length;
      await press(tester, find.byKey(const ValueKey('map-level-1-done')));
      expect(find.byKey(const ValueKey('solution-answer')), findsOneWidget);
      expect(find.text(quest.options[quest.answerIndex]), findsOneWidget);
      expect(container.read(storyProgressProvider(StoryLocation.museum)),
          same(before));
      expect(container.read(outboxProvider).pending.length, pending);
      GoRouter.of(tester.element(find.byType(StoryFrame)))
          .go('/solutions/museum/2');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('solution-answer')), findsNothing);
      expect(find.text('Still ahead'), findsOneWidget);
      expect(container.read(storyProgressProvider(StoryLocation.museum)),
          same(before));
      expect(container.read(storyProgressProvider(StoryLocation.home)).step, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  }
}
