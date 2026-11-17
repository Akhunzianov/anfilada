import 'package:anfilada/features/expeditions/case_choices.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'story_flow_test.dart' show openStoryApp;
import 'detective_case_test.dart' show findCaseDetails;
import 'expedition_game_test.dart' show press;

void main() {
  for (final mode in StoryLocation.values) {
    testWidgets(
        'objects lead changes the first level without losing progress in ${mode.name}',
        (tester) async {
      tester.view.physicalSize = const Size(900, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final c = await openStoryApp(tester, expeditions: true);
      addTearDown(c.dispose);
      await press(tester, find.byKey(ValueKey('story-location-${mode.name}')));
      await press(
          tester,
          find.byKey(ValueKey(mode == StoryLocation.home
              ? 'home-new-cases'
              : 'start-museum-case')));
      final original = c.read(storyAdventureProvider(mode)).requireValue.id;
      await press(tester, find.byKey(const ValueKey('adventure-start')));
      await press(tester, find.byKey(const ValueKey('case-lead-objects')));
      final story = c.read(storyAdventureProvider(mode)).requireValue;
      expect(story.id, original);
      expect(story.steps[1].taskId, 'postcard-${mode.name}-table');
      expect(story.steps[2].taskId, 'postcard-${mode.name}-portrait');
      expect(c.read(storyProgressProvider(mode)).step, 1);
      expect(
          await tester
              .runAsync(() => c.read(chooseCaseLeadProvider)(mode, 'people')),
          isFalse);
      expect(c.read(adventureGameProvider).events, isEmpty);
      for (final answer in [2, 1, 2]) {
        if (mode == StoryLocation.home) {
          await findCaseDetails(tester, c);
        } else {
          if (find
              .byKey(const ValueKey('field-arrived'))
              .evaluate()
              .isNotEmpty) {
            await press(tester, find.byKey(const ValueKey('field-arrived')));
          }
          await press(tester, find.byKey(ValueKey('museum-answer-$answer')));
        }
        await press(tester, find.text('Next task'));
      }
      for (final index in [0, 2]) {
        await press(tester, find.byKey(ValueKey('evidence-$index')));
      }
      await press(tester, find.byKey(const ValueKey('evidence-check')));
      await press(tester, find.text('Next task'));
      await press(tester, find.byKey(const ValueKey('museum-answer-2')));
      expect(c.read(adventureGameProvider).events.length, 5);
      expect(c.read(storyProgressProvider(mode)).solved, isTrue);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
