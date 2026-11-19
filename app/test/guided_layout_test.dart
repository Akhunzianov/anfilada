import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'story_flow_test.dart' show openStoryApp, settleVasily;
import 'expedition_game_test.dart' show press;

void main() {
  for (final width in [320.0, 390.0, 1366.0]) {
    for (final locale in ['ru', 'en']) {
      testWidgets(
          'guided room, map, hints and artwork context fit $width $locale',
          (tester) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final c = await openStoryApp(tester, expeditions: true);
        addTearDown(c.dispose);
        c.read(localeProvider.notifier).state = locale;
        c.read(themeModeProvider.notifier).state =
            locale == 'ru' ? ThemeMode.dark : ThemeMode.light;
        await tester.pumpAndSettle();
        await press(
            tester, find.byKey(const ValueKey('story-location-museum')));
        await press(tester, find.byKey(const ValueKey('start-museum-case')));
        await press(tester, find.byKey(const ValueKey('adventure-start')));
        await settleVasily(tester);
        expect(tester.takeException(), isNull);
        await press(tester, find.byKey(const ValueKey('room-plan-249')));
        expect(find.byKey(const ValueKey('map-room-249')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await press(tester, find.byKey(const ValueKey('report-other-room')));
        await press(tester, find.byKey(const ValueKey('report-room-254')));
        expect(tester.takeException(), isNull);
        await press(tester, find.byKey(const ValueKey('field-arrived')));
        await press(tester, find.byKey(const ValueKey('museum-answer-0')));
        await press(tester,
            find.byKey(const ValueKey('hint-next-postcard-museum-portrait-0')));
        expect(tester.takeException(), isNull);
        await press(tester, find.byKey(const ValueKey('museum-answer-1')));
        final router = GoRouter.of(tester.element(find.byType(StoryFrame)));
        router.go('/notebook/glove');
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('discovery-context-highlight')),
            findsOneWidget);
        await press(tester, find.byKey(const ValueKey('discovery-practice')));
        expect(tester.takeException(), isNull);
        expect(c.read(adventureGameProvider).events.length, 1);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      });
    }
  }
}
