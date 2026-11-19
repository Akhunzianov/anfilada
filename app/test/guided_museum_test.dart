import 'package:anfilada/features/expeditions/expedition_plan.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'story_flow_test.dart' show openStoryApp, settleVasily;
import 'expedition_game_test.dart' show press;

void main() {
  testWidgets(
      'closed-room detour preserves the original case and never awards a skipped clue',
      (tester) async {
    final container = await openStoryApp(tester, expeditions: true);
    addTearDown(container.dispose);
    await press(tester, find.byKey(const ValueKey('story-location-museum')));
    await press(tester, find.byKey(const ValueKey('start-museum-case')));
    final original = container
        .read(storyAdventureProvider(StoryLocation.museum))
        .requireValue;
    await press(tester, find.byKey(const ValueKey('adventure-start')));
    await settleVasily(tester);
    expect(
        find.byKey(const ValueKey('museum-destination-249')), findsOneWidget);
    expect(find.text('1 · Find this room'), findsOneWidget);
    expect(find.text('Then · What to look for'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
    await press(tester, find.byKey(const ValueKey('room-unavailable')));
    await press(tester, find.byKey(const ValueKey('detour-room-204')));
    await tester.pumpAndSettle();
    expect(
        container
            .read(storyAdventureProvider(StoryLocation.museum))
            .requireValue
            .id,
        contains('.detour.'));
    expect(container.read(adventureGameProvider).events, isEmpty);
    container.invalidate(museumDetourProvider);
    await tester.pumpAndSettle();
    expect(
        container
            .read(storyAdventureProvider(StoryLocation.museum))
            .requireValue
            .id,
        contains('.detour.'));
    await press(tester, find.byKey(const ValueKey('resume-museum-visit')));
    expect(
        container
            .read(storyAdventureProvider(StoryLocation.museum))
            .requireValue
            .id,
        original.id);
    expect(container.read(storyProgressProvider(StoryLocation.museum)).step, 1);
    expect(container.read(adventureGameProvider).events, isEmpty);
    await press(tester, find.byKey(const ValueKey('footer-1')));
    await press(tester, find.byKey(const ValueKey('story-location-museum')));
    expect(find.byKey(const ValueKey('adventure-start')), findsOneWidget);
    expect(find.byKey(const ValueKey('start-museum-case')), findsNothing);
    expect(
        container
            .read(storyAdventureProvider(StoryLocation.museum))
            .requireValue
            .id,
        original.id);
    await tester.pumpWidget(const SizedBox());
  });
}
