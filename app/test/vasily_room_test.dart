import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/features/expeditions/room_layout.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'story_flow_test.dart' show openStoryApp;
import 'expedition_game_test.dart' show press;

void main() {
  testWidgets(
      'room displays only earned details and returns from a framed discovery',
      (tester) async {
    final c = await openStoryApp(tester, expeditions: true);
    addTearDown(c.dispose);
    final router = GoRouter.of(tester.element(find.byType(StoryFrame)));
    router.go('/room');
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
    await tester.runAsync(() => c
        .read(adventureGameProvider.notifier)
        .record('postcard-museum-portrait', [1]));
    await tester.pumpAndSettle();
    await press(tester, find.byKey(const ValueKey('room-discovery-glove')));
    expect(find.byKey(const ValueKey('discovery-context-highlight')),
        findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('room-discovery-glove')), findsOneWidget);
    final layout = c.read(roomLayoutProvider.notifier);
    expect(await tester.runAsync(() => layout.display(1, 'unknown')), isFalse);
    expect(await tester.runAsync(() => layout.display(3, 'glove')), isFalse);
    expect(
        await tester.runAsync(() => layout.pin('someone-elses-card')), isFalse);
    expect(await tester.runAsync(() => layout.display(2, 'glove')), isTrue);
    c.invalidate(roomLayoutProvider);
    expect(c.read(roomLayoutProvider.notifier).slots(), [null, null, 'glove']);
    await tester.pumpAndSettle();
    await press(tester, find.byKey(const ValueKey('room-arrange-0')));
    expect(find.byKey(const ValueKey('display-choice-glove')), findsOneWidget);
    expect(find.byKey(const ValueKey('display-choice-cup')), findsNothing);
    await press(tester, find.byKey(const ValueKey('display-choice-glove')));
    expect(c.read(roomLayoutProvider.notifier).slots(), ['glove', null, null]);
    expect(c.read(adventureGameProvider).events.length, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
