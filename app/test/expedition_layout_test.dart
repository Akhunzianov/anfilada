import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'story_flow_test.dart' show openStoryApp;
import 'expedition_game_test.dart' show press;

void main() {
  for (final width in [320.0, 390.0, 1366.0]) {
    for (final locale in ['ru', 'en']) {
      testWidgets(
          'new expedition screens fit $width in $locale with larger text',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final container = await openStoryApp(tester, expeditions: true);
        addTearDown(container.dispose);
        container.read(localeProvider.notifier).state = locale;
        await tester.pumpAndSettle();
        await press(
            tester, find.byKey(const ValueKey('story-location-museum')));
        expect(tester.takeException(), isNull);
        await press(tester, find.byKey(const ValueKey('route-palace')));
        expect(tester.takeException(), isNull);
        await press(tester, find.byKey(const ValueKey('room-entrance')));
        expect(tester.takeException(), isNull);
        await press(tester, find.byKey(const ValueKey('build-expedition')));
        expect(tester.takeException(), isNull);
        await press(tester, find.byKey(const ValueKey('adventure-start')));
        expect(tester.takeException(), isNull);
        await press(tester, find.byKey(const ValueKey('field-arrived')));
        expect(tester.takeException(), isNull);
        GoRouter.of(tester.element(find.byType(StoryFrame)))
            .go('/adventures/home');
        await tester.pumpAndSettle();
        final story = container
            .read(storyAdventureProvider(StoryLocation.home))
            .requireValue;
        for (final task in [
          'home-vasily-duel',
          'home-palette',
          'home-curator',
          'home-genre-match',
          'home-breakfast-hunt',
          'home-table-evidence'
        ]) {
          await container
              .read(storyProgressProvider(StoryLocation.home).notifier)
              .write(StoryCheckpoint(
                  step: story.steps.indexWhere((step) => step.taskId == task)));
          GoRouter.of(tester.element(find.byType(StoryFrame)))
              .go('/story/home?map=1');
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: task);
          GoRouter.of(tester.element(find.byType(StoryFrame)))
              .go('/adventures/home');
          await tester.pumpAndSettle();
        }
        await press(tester, find.byKey(const ValueKey('footer-2')));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      });
    }
  }
}
