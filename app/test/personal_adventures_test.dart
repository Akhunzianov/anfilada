import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:anfilada/features/expeditions/expedition_plan.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'story_flow_test.dart' show openStoryApp;
import 'expedition_game_test.dart' show press;

void main() {
  testWidgets('quick and long museum plans both end after their selected tasks',
      (tester) async {
    final c = await openStoryApp(tester, expeditions: true);
    addTearDown(c.dispose);
    await press(tester, find.byKey(const ValueKey('story-location-museum')));
    final planner = c.read(expeditionPlanProvider('hermitage').notifier);
    expect(await tester.runAsync(() => planner.create('details', '249', 1)),
        isTrue);
    await tester.pumpAndSettle();
    await tester.runAsync(() => c.read(storyDocumentProvider.future));
    await tester.pumpAndSettle();
    final short =
        c.read(storyAdventureProvider(StoryLocation.museum)).requireValue;
    expect(short.steps.where((step) => step.taskId != null).length, 1);
    expect(short.steps.last.kind, StoryTaskKind.ending);
    expect(short.steps.first.text, contains('one discovery'));
    expect(short.steps.last.text, contains('stop here'));
    expect(short.steps.first.text, isNot(contains('three pages')));
    expect(await tester.runAsync(() => planner.create('details', '249', 6)),
        isTrue);
    await tester.pumpAndSettle();
    await tester.runAsync(() => c.read(storyDocumentProvider.future));
    await tester.pumpAndSettle();
    final long =
        c.read(storyAdventureProvider(StoryLocation.museum)).requireValue;
    expect(long.steps.where((step) => step.taskId != null).length,
        inInclusiveRange(2, 6));
    expect(long.steps.last.kind, StoryTaskKind.ending);
    expect(short.id, isNot(long.id));
    expect(c.read(adventureGameProvider).events, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
      'one home puzzle finishes without changing the main case or wallet',
      (tester) async {
    final c = await openStoryApp(tester, expeditions: true);
    addTearDown(c.dispose);
    final before = c.read(storyProgressProvider(StoryLocation.home));
    final router = GoRouter.of(tester.element(find.byType(StoryFrame)));
    final task = c.read(adventureCatalogueProvider).task('home-changes-glove')!;
    router.go('/quick/${task['challenge_code']}');
    await tester.pumpAndSettle();
    expect(find.text('Just one discovery'), findsOneWidget);
    await press(tester, find.byKey(const ValueKey('changes-ready')));
    await press(tester, find.byKey(const ValueKey('changes-answer-0')));
    expect(find.text('Your little adventure is complete!'), findsOneWidget);
    expect(c.read(adventureGameProvider).events, isEmpty);
    expect(c.read(storyProgressProvider(StoryLocation.home)).step, before.step);
    await press(tester, find.text('Back to my adventure'));
    expect(router.routeInformationProvider.value.uri.path, '/adventures/home');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
