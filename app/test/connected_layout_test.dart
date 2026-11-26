import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'story_flow_test.dart' show openStoryApp;
import 'expedition_game_test.dart' show press;

void main() {
  for (final width in [320.0, 390.0, 1366.0]) {
    for (final locale in ['ru', 'en']) {
      testWidgets(
          'case board, leads, room and friend puzzle fit $width $locale',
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
        await press(tester, find.byKey(const ValueKey('case-clues')));
        expect(tester.takeException(), isNull);
        await press(tester, find.byKey(const ValueKey('adventure-start')));
        expect(tester.takeException(), isNull);
        await press(tester, find.byKey(const ValueKey('case-lead-objects')));
        expect(tester.takeException(), isNull);
        final router = GoRouter.of(tester.element(find.byType(StoryFrame)));
        router.go('/room');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final task =
            c.read(adventureCatalogueProvider).task('home-changes-glove')!;
        router.go('/challenge/${task['challenge_code']}');
        await tester.pumpAndSettle();
        await press(tester, find.byKey(const ValueKey('changes-ready')));
        expect(tester.takeException(), isNull);
        await press(tester, find.byKey(const ValueKey('changes-answer-0')));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      });
    }
  }
}
