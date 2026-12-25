import 'package:anfilada/design/pixel_navigation.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/battles/practice_providers.dart';
import 'package:anfilada/features/story/presentation/story_road.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'story_flow_test.dart' show openStoryApp, press;

void main() {
  for (final locale in ['ru', 'en']) {
    for (final kind in ['detail', 'restore', 'flash']) {
      testWidgets(
          'small phone can answer a $kind battle with larger type in $locale',
          (tester) async {
        tester.view.physicalSize = const Size(320, 680);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final container = await openStoryApp(tester);
        addTearDown(container.dispose);
        container.read(localeProvider.notifier).state = locale;
        await tester.pumpAndSettle();
        await press(tester, find.byKey(const ValueKey('story-location-home')));
        await press(tester, find.byKey(const ValueKey('footer-3')));
        for (final format in ['compare', 'dates', kind]) {
          await press(tester, find.byKey(ValueKey('arena-$format')));
        }
        await press(tester, find.byKey(const ValueKey('battle-solo')));
        final start = find
            .text(locale == 'ru' ? 'Бросить вызов коту' : 'Challenge the cat');
        await tester.ensureVisible(start);
        await tester.pumpAndSettle();
        await tester.tap(start);
        await tester.pumpAndSettle();
        if (kind == 'flash') {
          await tester.pump(const Duration(milliseconds: 3100));
          await tester.pumpAndSettle();
        }
        final correct = container.read(practiceProvider).match!.current.answer;
        final option = find.byKey(ValueKey('picture-choice-$correct'));
        await tester.ensureVisible(option);
        await tester.pumpAndSettle();
        await tester.tap(option);
        await tester.pumpAndSettle();
        expect(container.read(practiceProvider).match!.lastResult!.correct,
            isTrue);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      });
    }
  }

  testWidgets('Battles has its own persistent footer tab and format picker',
      (tester) async {
    final container = await openStoryApp(tester);
    addTearDown(container.dispose);
    await press(tester, find.byKey(const ValueKey('story-location-home')));
    await press(tester, find.byKey(const ValueKey('footer-3')));
    await press(tester, find.byKey(const ValueKey('arena-detail')));
    expect(find.textContaining('Match a tiny detail'), findsOneWidget);
    await press(tester, find.byKey(const ValueKey('battle-solo')));
    expect(find.text('Art detective'), findsOneWidget);
    await press(tester, find.byKey(const ValueKey('footer-2')));
    expect(find.byType(PixelNavigation), findsOneWidget);
    await press(tester, find.byKey(const ValueKey('footer-3')));
    expect(find.textContaining('Match a tiny detail'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('play location replaces Pause and activities live in Profile',
      (tester) async {
    final container = await openStoryApp(tester);
    addTearDown(container.dispose);
    await press(tester, find.byKey(const ValueKey('story-location-home')));
    await press(tester, find.byKey(const ValueKey('adventure-start')));
    final home = container.read(storyProgressProvider(StoryLocation.home));
    await press(tester, find.byKey(const ValueKey('footer-1')));
    expect(find.text('Where shall we play?'), findsOneWidget);
    expect(find.text('A little pause?'), findsNothing);
    expect(find.text('More activities'), findsNothing);
    expect(find.byKey(const ValueKey('story-location-home')), findsOneWidget);
    await press(tester, find.byKey(const ValueKey('story-location-museum')));
    expect(container.read(lastStoryLocationProvider), StoryLocation.museum);
    await press(tester, find.byTooltip('Choose where to play'));
    expect(find.text('Where shall we play?'), findsOneWidget);
    expect(find.byType(PixelNavigation), findsOneWidget);
    await press(tester, find.byKey(const ValueKey('story-location-museum')));
    expect(
        container.read(storyProgressProvider(StoryLocation.home)), same(home));
    await press(tester, find.byKey(const ValueKey('footer-1')));
    await press(tester, find.byKey(const ValueKey('story-location-home')));
    expect(
        container.read(storyProgressProvider(StoryLocation.home)), same(home));
    await press(tester, find.byKey(const ValueKey('footer-2')));
    await press(tester, find.text('More activities'));
    expect(find.text("Vasily's missions"), findsOneWidget);
    expect(find.byKey(const ValueKey('story-location-home')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets('footer remembers museum selection before a level is started',
      (tester) async {
    final container = await openStoryApp(tester);
    addTearDown(container.dispose);
    await press(tester, find.byKey(const ValueKey('story-location-museum')));
    await press(tester, find.byKey(const ValueKey('footer-2')));
    await press(tester, find.byKey(const ValueKey('footer-0')));
    expect(container.read(lastStoryLocationProvider), StoryLocation.museum);
    expect(find.byKey(const ValueKey('adventure-start')), findsOneWidget);
    expect(container.read(storyProgressProvider(StoryLocation.museum)).step, 0);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets('footer keeps story details confined and preserves the task',
      (tester) async {
    final container = await openStoryApp(tester);
    addTearDown(container.dispose);
    expect(find.byType(PixelNavigation), findsNothing);
    await press(tester, find.byKey(const ValueKey('story-location-home')));
    expect(find.byType(PixelNavigation), findsOneWidget);
    await press(tester, find.byKey(const ValueKey('adventure-start')));
    final checkpoint =
        container.read(storyProgressProvider(StoryLocation.home));
    expect(find.byType(StoryRoad), findsNothing);
    final footer = tester.element(find.byType(PixelNavigation));
    final footerRect = tester.getRect(find.byType(PixelNavigation));
    await tester.tap(find.byKey(const ValueKey('footer-1')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.element(find.byType(PixelNavigation)), same(footer));
    expect(tester.getRect(find.byType(PixelNavigation)), footerRect);
    await tester.pumpAndSettle();
    expect(find.byType(StoryRoad), findsNothing);
    expect(find.text('Vasily’s secret stash'), findsNothing);
    await press(tester, find.byKey(const ValueKey('footer-2')));
    expect(find.byType(StoryRoad), findsNothing);
    expect(find.byKey(const ValueKey('footer-0')), findsOneWidget);
    await press(tester, find.byKey(const ValueKey('footer-0')));
    expect(find.byKey(const ValueKey('adventure-start')), findsOneWidget);
    expect(container.read(storyProgressProvider(StoryLocation.home)).step,
        checkpoint.step);
    expect(container.read(storyProgressProvider(StoryLocation.home)).solved,
        checkpoint.solved);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
