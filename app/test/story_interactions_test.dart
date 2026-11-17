import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'story_flow_test.dart' show openStoryApp, press;

void main() {
  for (final width in [320.0, 1366.0]) {
    for (final locale in ['ru', 'en']) {
      testWidgets(
          'new story interactions fit $width in $locale and review without rewards',
          (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final container = await openStoryApp(tester);
        addTearDown(container.dispose);
        container.read(localeProvider.notifier).state = locale;
        await tester.pumpAndSettle();
        await press(tester, find.byKey(const ValueKey('story-location-home')));
        final router = GoRouter.of(tester.element(find.byType(StoryFrame)));
        final story = container
            .read(storyAdventureProvider(StoryLocation.home))
            .requireValue;
        for (final (index, step) in story.steps.indexed) {
          if (step.interaction == null) continue;
          await container
              .read(storyProgressProvider(StoryLocation.home).notifier)
              .write(StoryCheckpoint(step: index));
          router.go('/story/home?map=1');
          await tester.pumpAndSettle();
          expect(find.text(step.title), findsOneWidget);
          expect(tester.takeException(), isNull);
          if (step.kind == StoryTaskKind.mosaic) {
            await press(tester, find.byKey(const ValueKey('mosaic-tile-0')));
            await press(tester, find.byKey(const ValueKey('mosaic-tile-1')));
            final partial =
                container.read(storyProgressProvider(StoryLocation.home));
            await press(tester, find.byKey(const ValueKey('story-back')));
            await press(tester, find.byKey(const ValueKey('adventure-start')));
            expect(
                container
                    .read(storyProgressProvider(StoryLocation.home))
                    .puzzle,
                partial.puzzle);
          }
          if (step.kind == StoryTaskKind.pattern) {
            await press(tester, find.byKey(const ValueKey('pattern-ready')));
            expect(
                find.byKey(const ValueKey('pattern-symbol-0')), findsOneWidget);
          }
          final checkpoint = StoryCheckpoint(step: index, solved: true);
          await container
              .read(storyProgressProvider(StoryLocation.home).notifier)
              .write(checkpoint);
          final level = story
              .levels(checkpoint)
              .firstWhere((level) => level.step.id == step.id);
          router.go('/solutions/home/${level.number}');
          await tester.pumpAndSettle();
          expect(find.text(step.discovery), findsOneWidget);
          expect(container.read(outboxProvider).pending, isEmpty);
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      });
    }
  }
}
