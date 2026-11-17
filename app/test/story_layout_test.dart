import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'story_flow_test.dart' show openStoryApp, press;

void main() {
  for (final width in [320.0, 768.0, 920.0, 948.0, 1024.0, 1440.0]) {
    for (final locale in ['ru', 'en']) {
      testWidgets(
          'opening, story and profile fit at $width in $locale with larger text',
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
        final l10n = AppL10n.of(tester.element(find.byType(StoryFrame)));
        expect(find.text('Эрмитаж'), findsNothing);
        expect(find.text('The Hermitage'), findsNothing);
        final museum = find.byKey(const ValueKey('story-location-museum'));
        final home = find.byKey(const ValueKey('story-location-home'));
        expect(tester.getRect(museum).overlaps(tester.getRect(home)), isFalse);
        expect(tester.takeException(), isNull);
        await press(tester, museum);
        expect(find.text(l10n.storyYourAdventure), findsWidgets);
        await press(tester, find.byKey(const ValueKey('adventure-start')));
        expect(tester.takeException(), isNull);
        await press(tester, find.byKey(const ValueKey('story-back')));
        await press(tester, find.byKey(const ValueKey('footer-2')));
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('footer-0')), findsOneWidget);
        expect(
            tester
                .renderObject<RenderParagraph>(
                    find.text(l10n.profileTitle).first)
                .didExceedMaxLines,
            isFalse,
            reason:
                '${tester.getSize(find.text(l10n.profileTitle).first)} ${tester.renderObject<RenderParagraph>(find.text(l10n.profileTitle).first).getMaxIntrinsicWidth(double.infinity)}');
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      });
    }
  }
}
