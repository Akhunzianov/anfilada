import 'package:anfilada/l10n/localization_delegates.dart';
import 'dart:ui' as ui;
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/tokens.dart';
import 'package:anfilada/design/vasily_dialogue.dart';
import 'package:anfilada/features/pixel_trial/pixel_art.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'story_flow_test.dart' show openStoryApp;

Future<void> tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.runAsync(() async {
    await tester.tap(target);
    await Future<void>.delayed(const Duration(milliseconds: 80));
  });
  await tester.pumpAndSettle();
  await tester
      .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
  await tester.pumpAndSettle();
}

void main() {
  for (final width in [320.0, 390.0, 1366.0]) {
    for (final locale in ['ru', 'en']) {
      testWidgets('Vasily dialogue fits $width in $locale with large text',
          (tester) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        VasilyChoice? result;
        await tester.pumpWidget(MaterialApp(
            theme: buildAppTheme(),
            locale: Locale(locale),
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppL10n.supportedLocales,
            home: Builder(
                builder: (context) => Scaffold(
                    body: TextButton(
                        onPressed: () async {
                          final l10n = AppL10n.of(context);
                          result = await showVasilyDialogue(context,
                              id: 'layout',
                              title: l10n.pixelVasily,
                              message:
                                  '${l10n.storyGuestInfo}\n${l10n.storyGuestInfo}\n${l10n.storyGuestInfo}',
                              primary: l10n.storyContinue,
                              secondary: l10n.pixelStayOnMap);
                        },
                        child: const Text('Open'))))));
        await tap(tester, find.text('Open'));
        expect(tester.takeException(), isNull);
        final button = find.byKey(const ValueKey('vasily-layout-stay'));
        final rect = tester.getRect(button);
        expect(rect.bottom, lessThanOrEqualTo(844));
        await tap(tester, button);
        expect(result, VasilyChoice.stay);
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets('intro can be declined and a discovery can advance exactly once',
      (tester) async {
    final container = await openStoryApp(tester);
    addTearDown(container.dispose);
    await tap(tester, find.byKey(const ValueKey('story-location-museum')));
    await tap(tester, find.byKey(const ValueKey('adventure-start')));
    expect(find.byKey(const ValueKey('vasily-intro-message')), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('vasily-intro-stay')));
    expect(container.read(storyProgressProvider(StoryLocation.museum)).step, 0);
    expect(container.read(outboxProvider).pending, isEmpty);
    await tap(tester, find.byKey(const ValueKey('adventure-start')));
    await tap(tester, find.byKey(const ValueKey('vasily-intro-proceed')));
    final story = container
        .read(storyAdventureProvider(StoryLocation.museum))
        .requireValue;
    final quest = container.read(bundledContentProvider).quest(
        story.levels(const StoryCheckpoint()).first.step.questId!, 'en')!;
    await tap(
        tester, find.byKey(ValueKey('story-answer-${quest.answerIndex}')));
    expect(container.read(storyProgressProvider(StoryLocation.museum)).solved,
        isTrue);
    expect(find.byKey(const ValueKey('vasily-success-message')), findsNothing);
    expect(find.text('Next task'), findsOneWidget);
    expect(container.read(outboxProvider).pending.length, 1);
    await tap(tester, find.text('Next task'));
    await tap(tester, find.byKey(const ValueKey('footer-0')));
    expect(find.byKey(const ValueKey('map-level-1-done')), findsOneWidget);
    expect(container.read(storyProgressProvider(StoryLocation.museum)).step, 2);
    expect(container.read(outboxProvider).pending.length, 1);
    await tap(tester, find.byKey(const ValueKey('map-level-1-done')));
    expect(find.byKey(const ValueKey('solution-answer')), findsOneWidget);
    expect(container.read(outboxProvider).pending.length, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  test('every equipped pixel outfit has its own frame', () async {
    Future<List<int>> frame(String skin) async {
      final recording = ui.PictureRecorder();
      PixelCatPainter(0, false, skin: skin)
          .paint(Canvas(recording), const Size(256, 256));
      final picture = recording.endRecording();
      final image = await picture.toImage(256, 256);
      final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
      image.dispose();
      picture.dispose();
      return bytes;
    }

    final plain = await frame('vasily.default');
    for (final skin in ['vasily.bow', 'vasily.crown', 'vasily.top_hat']) {
      expect(await frame(skin), isNot(equals(plain)));
    }
  });
}
