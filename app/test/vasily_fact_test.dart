import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:anfilada/features/expeditions/vasily_fact.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'story_flow_test.dart' show openStoryApp, settleVasily;
import 'expedition_game_test.dart' show press;

void main() {
  for (final locale in ['en', 'ru']) {
    testWidgets(
        'facts follow solved levels, remain optional and never award rewards in $locale',
        (tester) async {
      tester.view.physicalSize = const Size(320, 1000);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final c = await openStoryApp(tester, expeditions: true);
      addTearDown(c.dispose);
      c.read(localeProvider.notifier).state = locale;
      await tester.pumpAndSettle();
      await press(tester, find.byKey(const ValueKey('story-location-museum')));
      await press(tester, find.byKey(const ValueKey('start-museum-case')));
      await press(tester, find.byKey(const ValueKey('adventure-start')));
      await settleVasily(tester);
      expect(find.byType(VasilyFact), findsNothing);
      await press(tester, find.byKey(const ValueKey('field-arrived')));
      await press(tester, find.byKey(const ValueKey('museum-answer-0')));
      expect(find.byType(VasilyFact), findsNothing);
      await press(tester, find.byKey(const ValueKey('museum-answer-1')));
      expect(find.byKey(const ValueKey('vasily-fact-postcard-museum-portrait')),
          findsOneWidget);
      final fact = c.read(taskFactProvider('postcard-museum-portrait'))!;
      expect(fact['id'], 'hals-brush');
      final journal = c.read(adventureGameProvider);
      await press(tester,
          find.byKey(const ValueKey('fact-source-postcard-museum-portrait')));
      expect(find.text(fact['source_url']! as String), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(c.read(adventureGameProvider).xp, journal.xp);
      expect(c.read(adventureGameProvider).events, journal.events);
      await press(
          tester,
          find.text(
              c.read(adventureCatalogueProvider).text(fact['title'], locale)));
      expect(c.read(storyProgressProvider(StoryLocation.museum)).step, 1);
      await press(tester,
          find.text(locale == 'en' ? 'Next task' : 'Следующее задание'));
      expect(c.read(storyProgressProvider(StoryLocation.museum)).step, 2);
      expect(find.byType(VasilyFact), findsNothing);
      final router = GoRouter.of(tester.element(find.byType(StoryFrame)));
      router.go('/solutions/museum/1');
      await tester.pumpAndSettle();
      expect(find.byType(VasilyFact), findsOneWidget);
      expect(c.read(adventureGameProvider).events, journal.events);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  }
}
