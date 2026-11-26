import 'package:anfilada/core/challenge_link.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'story_flow_test.dart' show openStoryApp;
import 'expedition_game_test.dart' show press;

void main() {
  test('challenge URLs preserve only origin/path and an opaque puzzle code',
      () {
    final link = challengeLink(
        Uri.parse('https://example.org/app/?token=private&answer=0#/profile'),
        'a123456789')!;
    expect(link.toString(), 'https://example.org/app/#/challenge/a123456789');
    expect(link.query, isEmpty);
    expect(link.userInfo, isEmpty);
    expect(initialAppLocation(link), '/challenge/a123456789');
    expect(initialAppLocation(Uri.parse('https://example.org/#/profile')),
        '/where');
    expect(challengeLink(Uri.parse('file:///app'), 'a123456789'), isNull);
    expect(
        challengeLink(Uri.parse('https://example.org/'), '../answer'), isNull);
  });
  testWidgets(
      'anonymous friend solves an isolated puzzle without story or wallet changes',
      (tester) async {
    final c = await openStoryApp(tester, expeditions: true);
    addTearDown(c.dispose);
    final router = GoRouter.of(tester.element(find.byType(StoryFrame)));
    final task = c.read(adventureCatalogueProvider).task('home-changes-glove')!;
    router.go('/challenge/${task['challenge_code']}');
    await tester.pumpAndSettle();
    expect(c.read(sessionProvider), isNull);
    expect(find.text('Puzzle solved!'), findsNothing);
    await press(tester, find.byKey(const ValueKey('changes-ready')));
    await press(tester, find.byKey(const ValueKey('changes-answer-1')));
    expect(find.byKey(const ValueKey('challenge-again')), findsNothing);
    await press(tester, find.byKey(const ValueKey('changes-answer-0')));
    expect(find.byKey(const ValueKey('challenge-again')), findsOneWidget);
    expect(c.read(adventureGameProvider).events, isEmpty);
    expect(c.read(adventureGameProvider).xp, 0);
    expect(tester.takeException(), isNull);
    router.go('/challenge/0000000000');
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
    expect(find.byKey(const ValueKey('changes-ready')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
