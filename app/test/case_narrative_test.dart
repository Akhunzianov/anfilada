import 'package:anfilada/l10n/localization_delegates.dart';
import 'package:anfilada/design/widgets.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/expeditions/case_narrative.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'story_flow_test.dart' show openStoryApp;
import 'expedition_game_test.dart' show press;

void main() {
  for (final locale in ['en', 'ru']) {
    testWidgets(
        'case context is earned; reduced-motion finale fits a small screen in $locale',
        (tester) async {
      tester.view.physicalSize = const Size(320, 844);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final c = await openStoryApp(tester, expeditions: true);
      addTearDown(c.dispose);
      await press(tester, find.byKey(const ValueKey('story-location-museum')));
      await press(tester, find.byKey(const ValueKey('start-museum-case')));
      final story =
          c.read(storyAdventureProvider(StoryLocation.museum)).requireValue;
      c.read(localeProvider.notifier).state = locale;
      Future<void> show(StoryCheckpoint checkpoint) async {
        final content = Column(children: [
          CaseConnection(story: story, checkpoint: checkpoint),
          CaseFinale(
              key: ValueKey(checkpoint.step),
              story: story,
              checkpoint: checkpoint),
        ]);
        final page = MediaQuery(
          data: const MediaQueryData(
              disableAnimations: true, textScaler: TextScaler.linear(1.5)),
          child: Scaffold(body: SingleChildScrollView(child: content)),
        );
        await tester.pumpWidget(UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
              localizationsDelegates: appLocalizationDelegates,
              supportedLocales: AppL10n.supportedLocales,
              locale: Locale(locale),
              home: page),
        ));
        await tester.pumpAndSettle();
      }

      await show(const StoryCheckpoint(step: 1));
      expect(find.byKey(const ValueKey('case-finale')), findsNothing);
      expect(
          find.byKey(const ValueKey('case-connection-portrait')), findsNothing);
      await show(const StoryCheckpoint(step: 2));
      expect(find.byKey(const ValueKey('case-connection-portrait')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('case-connection-table')), findsNothing);
      expect(find.byType(PictureBanner), findsNothing);
      await show(StoryCheckpoint(step: story.steps.length - 1));
      expect(
          find.byKey(const ValueKey('case-reveal-evidence')), findsOneWidget);
      expect(find.byType(PictureBanner), findsWidgets);
      await press(tester, find.byKey(const ValueKey('case-reveal-control')));
      expect(
          find.byKey(const ValueKey('case-reveal-evidence')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  }
}
