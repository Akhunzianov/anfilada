import 'package:anfilada/features/expeditions/case_board.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'story_flow_test.dart' show openStoryApp, settleVasily;
import 'expedition_game_test.dart' show press;

void main() {
  testWidgets(
      'case board reveals pieces and rules out candidates only after their clue',
      (tester) async {
    final c = await openStoryApp(tester, expeditions: true);
    addTearDown(c.dispose);
    await press(tester, find.byKey(const ValueKey('story-location-museum')));
    await press(tester, find.byKey(const ValueKey('start-museum-case')));
    await press(tester, find.byKey(const ValueKey('case-clues')));
    expect(find.byType(CaseBoard), findsWidgets);
    expect(find.text('Pieces found: 0 of 4'), findsOneWidget);
    expect(find.text('Ruled out for our breakfast story'), findsNothing);
    await press(tester, find.byKey(const ValueKey('adventure-start')));
    await settleVasily(tester);
    await press(tester, find.byKey(const ValueKey('field-arrived')));
    await press(tester, find.byKey(const ValueKey('museum-answer-1')));
    await press(tester, find.byKey(const ValueKey('case-clues')));
    expect(find.text('Pieces found: 1 of 4'), findsOneWidget);
    expect(find.text('Ruled out for our breakfast story'), findsOneWidget);
    expect(find.byKey(const ValueKey('board-restored')), findsNothing);
    expect(c.read(storyProgressProvider(StoryLocation.museum)).solved, isTrue);
    await tester.pumpWidget(const SizedBox());
  });
}
