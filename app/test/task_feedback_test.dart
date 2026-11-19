import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'story_flow_test.dart' show openStoryApp, settleVasily;
import 'expedition_game_test.dart' show press;

void main() {
  testWidgets(
      'wrong observation gives gentle feedback before a specific hint; success explains the clue',
      (tester) async {
    final c = await openStoryApp(tester, expeditions: true);
    addTearDown(c.dispose);
    await press(tester, find.byKey(const ValueKey('story-location-museum')));
    await press(tester, find.byKey(const ValueKey('start-museum-case')));
    await press(tester, find.byKey(const ValueKey('adventure-start')));
    await settleVasily(tester);
    await press(tester, find.byKey(const ValueKey('field-arrived')));
    final task =
        c.read(adventureCatalogueProvider).task('postcard-museum-portrait')!;
    final question =
        (task['questions']! as List<Object?>).first! as Map<String, Object?>;
    final specific =
        c.read(adventureCatalogueProvider).text(question['hint'], 'en');
    await press(tester, find.byKey(const ValueKey('museum-answer-0')));
    expect(find.text(specific), findsNothing);
    final responseHints = question['response_hints']! as Map<String, Object?>;
    final tailored =
        c.read(adventureCatalogueProvider).text(responseHints['0'], 'en');
    expect(find.text(tailored), findsOneWidget);
    expect(c.read(adventureGameProvider).events, isEmpty);
    await press(tester,
        find.byKey(const ValueKey('hint-next-postcard-museum-portrait-0')));
    expect(find.text(specific), findsOneWidget);
    expect(c.read(adventureGameProvider).events, isEmpty);
    await press(tester, find.byKey(const ValueKey('museum-answer-2')));
    final second =
        c.read(adventureCatalogueProvider).text(responseHints['2'], 'en');
    expect(find.text(second), findsOneWidget);
    expect(find.text(tailored), findsNothing);
    expect(c.read(adventureGameProvider).events, isEmpty);
    await press(tester, find.byKey(const ValueKey('museum-answer-1')));
    expect(find.text('Why this fits'), findsOneWidget);
    expect(c.read(storyProgressProvider(StoryLocation.museum)).solved, isTrue);
    expect(c.read(adventureGameProvider).events.length, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
