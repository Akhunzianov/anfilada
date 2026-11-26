import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/features/expeditions/postcards.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'story_flow_test.dart' show openStoryApp, settleVasily;
import 'expedition_game_test.dart' show press;

void main() {
  for (final width in [320.0, 390.0, 1366.0]) {
    for (final locale in ['ru', 'en']) {
      testWidgets(
          'new collections, copies and finale fit $width $locale with large text',
          (tester) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final container = await openStoryApp(tester, expeditions: true);
        addTearDown(container.dispose);
        container.read(localeProvider.notifier).state = locale;
        await tester.pumpAndSettle();
        await press(tester, find.byKey(const ValueKey('story-location-home')));
        final router = GoRouter.of(tester.element(find.byType(StoryFrame)));
        await press(tester, find.byKey(const ValueKey('home-changes')));
        await press(tester, find.byKey(const ValueKey('adventure-start')));
        await settleVasily(tester);
        await press(tester, find.byKey(const ValueKey('changes-ready')));
        expect(tester.takeException(), isNull);
        router.go('/notebook');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(Image), findsNothing,
            reason: 'locked entries must not show artwork answers');
        await tester.runAsync(() => container
            .read(adventureGameProvider.notifier)
            .record('postcard-museum-table', [2]));
        await tester.pumpAndSettle();
        await press(tester, find.byKey(const ValueKey('notebook-cup')));
        expect(tester.takeException(), isNull);
        router.pop();
        await tester.pumpAndSettle();
        router.go('/where');
        await tester.pumpAndSettle();
        await press(
            tester, find.byKey(const ValueKey('story-location-museum')));
        await press(tester, find.byKey(const ValueKey('start-museum-case')));
        final story = container
            .read(storyAdventureProvider(StoryLocation.museum))
            .requireValue;
        await tester.runAsync(() => container
            .read(storyProgressProvider(StoryLocation.museum).notifier)
            .write(StoryCheckpoint(step: story.steps.length)));
        router.go('/story/museum?map=1');
        await tester.pumpAndSettle();
        expect(find.byType(MuseumVisitFinale), findsOneWidget);
        expect(tester.takeException(), isNull);
        await press(
            tester, find.byKey(const ValueKey('postcard-favourite-cup')));
        await press(tester, find.byKey(const ValueKey('postcard-save')));
        expect(tester.takeException(), isNull);
        router.go('/notebook?tab=postcards');
        await tester.pumpAndSettle();
        expect(find.byType(VisitPostcard), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      });
    }
  }
}
