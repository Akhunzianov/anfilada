import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/features/expeditions/discovery_detail.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'story_flow_test.dart' show openStoryApp;
import 'expedition_game_test.dart' show press;

void main() {
  testWidgets(
      'notebook context and completed practice never change rewards or story progress',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c = await openStoryApp(tester, expeditions: true);
    addTearDown(c.dispose);
    final router = GoRouter.of(tester.element(find.byType(StoryFrame)));
    router.go('/notebook/glove');
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
    expect(find.byKey(const ValueKey('discovery-practice')), findsNothing);
    await tester.runAsync(() => c
        .read(adventureGameProvider.notifier)
        .record('postcard-museum-portrait', [1]));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('discovery-context-highlight')),
        findsOneWidget);
    final before = c.read(adventureGameProvider),
        story = c.read(storyProgressProvider(StoryLocation.home));
    final journal =
        c.read(preferencesProvider)!.getString('anfilada.adventure.game.demo');
    await press(tester, find.byKey(const ValueKey('discovery-practice')));
    final task = c.read(discoveryPracticeTaskProvider('glove'))!;
    for (final target
        in (task['targets']! as List<Object?>).cast<Map<String, Object?>>()) {
      final rect = (target['rect']! as List<Object?>).cast<num>();
      final image = find.byKey(const ValueKey('detail-hunt-image'));
      await tester.ensureVisible(image);
      final origin = tester.getTopLeft(image), size = tester.getSize(image);
      await tester.tapAt(origin +
          Offset(size.width * (rect[0] + rect[2]) / 2,
              size.height * (rect[1] + rect[3]) / 2));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const ValueKey('practice-again')), findsOneWidget);
    expect(c.read(adventureGameProvider).xp, before.xp);
    expect(c.read(adventureGameProvider).coins, before.coins);
    expect(c.read(adventureGameProvider).events, before.events);
    expect(c.read(storyProgressProvider(StoryLocation.home)).toJson(),
        story.toJson());
    expect(
        c.read(preferencesProvider)!.getString('anfilada.adventure.game.demo'),
        journal);
    await press(tester, find.byKey(const ValueKey('practice-again')));
    expect(find.byKey(const ValueKey('detail-hunt-image')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
