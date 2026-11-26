import 'package:anfilada/core/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'story_flow_test.dart' show openStoryApp, press;

void main() {
  for (final locale in ['ru', 'en']) {
    for (final width in [320.0, 390.0]) {
      testWidgets(
          'phone controls remain reachable with bundled fonts $width $locale',
          (tester) async {
        final body = FontLoader('Rubik')
          ..addFont(rootBundle.load('assets/fonts/Rubik-400.ttf'));
        final pixel = FontLoader('Handjet')
          ..addFont(rootBundle.load('assets/fonts/Handjet-600.ttf'));
        await body.load();
        await pixel.load();
        tester.view.physicalSize = Size(width, 640);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final c = await openStoryApp(tester);
        addTearDown(c.dispose);
        c.read(localeProvider.notifier).state = locale;
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('story-location-home')).hitTestable(),
            findsOneWidget);
        expect(tester.takeException(), isNull);
        await press(tester, find.byKey(const ValueKey('story-location-home')));
        final footer = find.byKey(const ValueKey('footer-1'));
        expect(tester.getSize(footer).height, greaterThanOrEqualTo(48));
        final bottom = tester.getRect(footer).bottom;
        await press(tester, footer);
        expect(tester.takeException(), isNull);
        expect(tester.getRect(footer).bottom, bottom);
        await press(tester, find.byKey(const ValueKey('footer-2')));
        expect(tester.takeException(), isNull);
        expect(tester.getRect(footer).bottom, bottom);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      });
    }
  }
}
