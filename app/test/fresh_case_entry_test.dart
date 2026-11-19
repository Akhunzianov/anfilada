import 'package:anfilada/core/progress_sync.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/expeditions/expedition_plan.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'story_flow_test.dart' show openStoryApp, settleVasily;
import 'expedition_game_test.dart' show press;

void main() {
  testWidgets(
      'fresh home player starts the five-clue case without chapter hunting',
      (tester) async {
    final c = await openStoryApp(tester, expeditions: true, freshHome: true);
    addTearDown(c.dispose);
    await press(tester, find.byKey(const ValueKey('story-location-home')));
    expect(find.text('The postcard with no caption'), findsOneWidget);
    expect(find.text('Discovered 0 of 5'), findsOneWidget);
    expect(find.text('Vasily’s secret cabinet'), findsNothing);
    await press(tester, find.byKey(const ValueKey('adventure-start')));
    await settleVasily(tester);
    expect(
        c.read(storyAdventureProvider(StoryLocation.home)).requireValue.caseId,
        'postcard');
    expect(find.byKey(const ValueKey('detail-hunt-image')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
      'existing legacy checkpoint and explicit chapter preference are preserved',
      (tester) async {
    final c = await openStoryApp(tester, expeditions: true, freshHome: true);
    addTearDown(c.dispose);
    final prefs = c.read(preferencesProvider)!,
        owner = c.read(progressOwnerProvider);
    await prefs.setString(
        'anfilada.story.v2.$owner.hermitage.hermitage.home.4', '{"step": 2}');
    c.invalidate(homeBonusRunProvider);
    expect(c.read(homeBonusRunProvider), isFalse);
    await prefs.setBool('anfilada.home.bonus.$owner', true);
    c.invalidate(homeBonusRunProvider);
    expect(c.read(homeBonusRunProvider), isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
