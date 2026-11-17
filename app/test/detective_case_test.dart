import 'package:anfilada/features/expeditions/expedition_plan.dart';
import 'package:anfilada/features/expeditions/postcards.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'story_flow_test.dart' show openStoryApp, settleVasily;
import 'expedition_game_test.dart' show press;

Future<void> findCaseDetails(
    WidgetTester tester, ProviderContainer container) async {
  final checkpoint = container.read(storyProgressProvider(StoryLocation.home));
  final story =
      container.read(storyAdventureProvider(StoryLocation.home)).requireValue;
  final task = container
      .read(adventureCatalogueProvider)
      .task(story.steps[checkpoint.step].taskId!)!;
  for (final target
      in (task['targets']! as List<Object?>).cast<Map<String, Object?>>()) {
    final rect = (target['rect']! as List<Object?>).cast<num>();
    final image = find.byKey(const ValueKey('detail-hunt-image'));
    await tester.ensureVisible(image);
    final origin = tester.getTopLeft(image), size = tester.getSize(image);
    await tester.runAsync(() async {
      await tester.tapAt(origin +
          Offset(size.width * (rect[0] + rect[2]) / 2,
              size.height * (rect[1] + rect[3]) / 2));
      await Future<void>.delayed(const Duration(milliseconds: 150));
    });
    await tester.pumpAndSettle();
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();
  }
}

void main() {
  for (final location in StoryLocation.values) {
    testWidgets(
        'complete ${location.name} case collects four clues before the deduction',
        (tester) async {
      tester.view.physicalSize = const Size(900, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = await openStoryApp(tester, expeditions: true);
      addTearDown(container.dispose);
      await press(
          tester, find.byKey(ValueKey('story-location-${location.name}')));
      if (location == StoryLocation.home) {
        await press(tester, find.byKey(const ValueKey('home-new-cases')));
      } else {
        await press(tester, find.byKey(const ValueKey('start-museum-case')));
      }
      await press(tester, find.byKey(const ValueKey('adventure-start')));
      await settleVasily(tester);
      for (var clue = 0; clue < 3; clue++) {
        if (location == StoryLocation.home) {
          await findCaseDetails(tester, container);
        } else {
          expect(find.byType(Image), findsNothing);
          if (find
              .byKey(const ValueKey('field-arrived'))
              .evaluate()
              .isNotEmpty) {
            await press(tester, find.byKey(const ValueKey('field-arrived')));
          }
          await press(tester,
              find.byKey(ValueKey('museum-answer-${clue == 0 ? 1 : 2}')));
        }
        expect(container.read(storyProgressProvider(location)).solved, isTrue);
        if (clue < 3) {
          expect(
              find.byKey(ValueKey(
                  'case-connection-${['portrait', 'table', 'return'][clue]}')),
              findsOneWidget);
        }
        await press(tester, find.text('Next task'));
      }
      for (final index in [0, 1]) {
        await press(tester, find.byKey(ValueKey('evidence-$index')));
      }
      await press(tester, find.byKey(const ValueKey('evidence-check')));
      expect(container.read(adventureGameProvider).events.length, 3);
      final evidence = container
          .read(adventureCatalogueProvider)
          .task('postcard-${location.name}-evidence')!;
      final question = (evidence['questions']! as List<Object?>).first!
          as Map<String, Object?>;
      final hints = question['response_hints']! as Map<String, Object?>;
      expect(
          find.text(container
              .read(adventureCatalogueProvider)
              .text(hints['1'], 'en')),
          findsOneWidget);
      await press(tester, find.byKey(const ValueKey('evidence-1')));
      await press(tester, find.byKey(const ValueKey('evidence-2')));
      await press(tester, find.byKey(const ValueKey('evidence-check')));
      await press(tester, find.text('Next task'));
      expect(container.read(adventureGameProvider).events.length, 4);
      await press(tester, find.byKey(const ValueKey('museum-answer-0')));
      expect(container.read(adventureGameProvider).events.length, 4);
      await press(tester, find.byKey(const ValueKey('museum-answer-2')));
      expect(container.read(adventureGameProvider).xp, 230);
      expect(container.read(adventureGameProvider).coins, 46);
      expect(container.read(storyProgressProvider(location)).solved, isTrue);
      await press(tester, find.text('Next task'));
      expect(find.byKey(const ValueKey('case-finale')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('case-reveal-evidence')), findsOneWidget);
      final earned = container.read(adventureGameProvider).events.length;
      await press(tester, find.byKey(const ValueKey('case-reveal-control')));
      expect(container.read(adventureGameProvider).events.length, earned);
      if (location == StoryLocation.museum) {
        final story =
            container.read(storyAdventureProvider(location)).requireValue;
        await press(tester, find.text(story.steps.last.action));
        expect(
            find.text('Which discovery was your favourite?'), findsOneWidget);
        await press(
            tester, find.byKey(const ValueKey('postcard-favourite-cup')));
        await press(tester, find.byKey(const ValueKey('postcard-save')));
        expect(container.read(postcardsProvider).length, 1);
        expect(container.read(adventureGameProvider).xp, 230);
        await tester
            .runAsync(() => container.read(selectHomeBonusProvider)(true));
        await tester.pumpAndSettle();
        await press(tester, find.byKey(const ValueKey('epilogue-open')));
        final epilogue = container
            .read(storyAdventureProvider(StoryLocation.home))
            .requireValue;
        expect(epilogue.practice, isTrue);
        expect(
            epilogue.steps
                .where((step) => step.taskId != null)
                .map((step) => step.taskId)
                .toList(),
            [
              'postcard-museum-portrait',
              'postcard-museum-table',
              'postcard-museum-return'
            ]);
        await press(tester, find.byKey(const ValueKey('adventure-start')));
        await settleVasily(tester);
        for (final answer in [1, 2, 2]) {
          await press(tester, find.byKey(ValueKey('museum-answer-$answer')));
          expect(container.read(adventureGameProvider).xp, 230);
          expect(container.read(adventureGameProvider).events.length, 5);
          await press(tester, find.text('Next task'));
        }
        await press(tester, find.byKey(const ValueKey('footer-0')));
        await press(tester, find.byKey(const ValueKey('home-new-cases')));
        expect(
            container
                .read(storyAdventureProvider(StoryLocation.home))
                .requireValue
                .id,
            'hermitage.case.postcard.home');
        expect(container.read(adventureGameProvider).events.length, 5);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  }
}
