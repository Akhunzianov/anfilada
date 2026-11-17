import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'story_flow_test.dart' show openStoryApp, press;

void main() {
  test('appearance survives a new provider container', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final first = ProviderContainer(
        overrides: [preferencesProvider.overrideWithValue(prefs)]);
    expect(await first.read(setThemeModeProvider)(ThemeMode.dark), isTrue);
    first.dispose();
    final next = ProviderContainer(
        overrides: [preferencesProvider.overrideWithValue(prefs)]);
    addTearDown(next.dispose);
    expect(next.read(themeModeProvider), ThemeMode.dark);
  });

  testWidgets('location selection opens a themed adventure page before play',
      (tester) async {
    final container = await openStoryApp(tester);
    addTearDown(container.dispose);
    expect(find.text('The Hermitage'), findsNothing);
    final themeRight =
        tester.getRect(find.byKey(const ValueKey('theme-toggle'))).right;
    await press(tester, find.byTooltip('Appearance'));
    expect(Theme.of(tester.element(find.byType(StoryFrame))).brightness,
        Brightness.dark);
    await press(tester, find.byKey(const ValueKey('story-location-home')));
    expect(find.text('Your adventure'), findsWidgets);
    expect(find.text('The Hermitage'), findsOneWidget);
    expect(container.read(storyProgressProvider(StoryLocation.home)).step, 0);
    expect(Theme.of(tester.element(find.byType(StoryFrame))).brightness,
        Brightness.dark);
    await press(tester, find.byKey(const ValueKey('adventure-start')));
    expect(find.byKey(const ValueKey('story-back')), findsOneWidget);
    expect(find.byType(PopupMenuButton<ThemeMode>), findsNothing);
    expect(tester.getRect(find.byKey(const ValueKey('theme-toggle'))).right,
        themeRight);
    expect(Theme.of(tester.element(find.byType(StoryFrame))).brightness,
        Brightness.dark);
    await press(tester, find.byKey(const ValueKey('story-back')));
    expect(Theme.of(tester.element(find.byType(StoryFrame))).brightness,
        Brightness.dark);
    await press(tester, find.byKey(const ValueKey('footer-2')));
    expect(tester.getRect(find.byKey(const ValueKey('theme-toggle'))).right,
        themeRight);
    expect(
        Theme.of(tester.element(find.byKey(const ValueKey('footer-2'))))
            .brightness,
        Brightness.dark);
    await press(tester, find.byTooltip('Appearance'));
    expect(
        Theme.of(tester.element(find.byKey(const ValueKey('footer-2'))))
            .brightness,
        Brightness.light);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
