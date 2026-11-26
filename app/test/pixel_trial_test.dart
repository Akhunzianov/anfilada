import 'package:anfilada/l10n/localization_delegates.dart';
import 'dart:ui' as ui;
import 'dart:io';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/pixel_trial/pixel_trial_screen.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:anfilada/design/tokens.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'story_flow_test.dart' show openStoryApp;
import 'package:anfilada/features/pixel_trial/pixel_art.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('idle cycles vary and disabled animation cancels future movement',
      (tester) async {
    Widget view(bool animate) =>
        MaterialApp(home: PixelVasily(animate: animate));
    PixelCatPainter painter() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<PixelCatPainter>()
        .single;
    await tester.pumpWidget(view(true));
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 4200));
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pump(const Duration(milliseconds: 300));
    expect(painter().idleVariant, 1);
    expect(painter().frame, greaterThan(0));
    await tester.pumpWidget(view(false));
    expect(painter().frame, 0);
    await tester.pump(const Duration(seconds: 20));
    expect(painter().frame, 0);
    await tester.pumpWidget(const SizedBox());
  });
  test('motion poses fit the sprite canvas with every outfit', () async {
    final recording = ui.PictureRecorder();
    final canvas = Canvas(recording);
    final signatures = <List<int>>[];
    final outfits = [
      'vasily.default',
      'vasily.bow',
      'vasily.crown',
      'vasily.top_hat',
      'vasily.scarf',
      'vasily.beret',
      'vasily.detective',
      'vasily.astronaut',
      'vasily.royal'
    ];
    for (var row = 0; row < outfits.length; row++) {
      for (var column = 0; column < 4; column++) {
        final recorder = ui.PictureRecorder();
        PixelCatPainter(22, column == 3,
                skin: outfits[row], idleVariant: column % 3)
            .paint(Canvas(recorder), const Size(256, 256));
        final picture = recorder.endRecording();
        final sprite = await picture.toImage(256, 256);
        final bytes =
            (await sprite.toByteData(format: ui.ImageByteFormat.rawRgba))!
                .buffer
                .asUint8List();
        for (var coordinate = 0; coordinate < 256; coordinate++) {
          expect(bytes[(coordinate * 256) * 4 + 3], 0);
          expect(bytes[(coordinate * 256 + 255) * 4 + 3], 0);
        }
        if (row == 0) signatures.add(bytes.toList());
        canvas.drawImage(sprite, Offset(column * 256.0, row * 256.0), Paint());
        sprite.dispose();
        picture.dispose();
      }
    }
    expect(signatures[1], isNot(equals(signatures[0])));
    expect(signatures[2], isNot(equals(signatures[0])));
    final picture = recording.endRecording();
    final image = await picture.toImage(1024, outfits.length * 256);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    await Directory('${Directory.systemTemp.path}/anfilada-preview')
        .create(recursive: true);
    await File(
            '${Directory.systemTemp.path}/anfilada-preview/vasily-motion-poses.png')
        .writeAsBytes(png!.buffer.asUint8List());
    image.dispose();
    picture.dispose();
  });
  testWidgets('idle sprite advances and reduced motion freezes it',
      (tester) async {
    Widget view(bool reduced) => MaterialApp(
        home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: const PixelVasily()));
    await tester.pumpWidget(view(false));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    PixelCatPainter painter() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<PixelCatPainter>()
        .single;
    expect(painter().frame, greaterThan(0));
    await tester.pumpWidget(view(true));
    final frozen = painter().frame;
    await tester.pump(const Duration(seconds: 3));
    expect(painter().frame, frozen);
    expect(tester.takeException(), isNull);
  });
  testWidgets('trial answers celebrate without advancing the real story',
      (tester) async {
    final container = await openStoryApp(tester);
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
            theme: buildAppTheme(),
            locale: const Locale('en'),
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppL10n.supportedLocales,
            home: const MediaQuery(
                data: MediaQueryData(disableAnimations: true),
                child: PixelTrialScreen()))));
    await tester.pumpAndSettle();
    await tester
        .ensureVisible(find.byKey(const ValueKey('pixel-location-home')));
    await tester.tap(find.byKey(const ValueKey('pixel-location-home')));
    await tester.pumpAndSettle();
    final doc = container.read(bundledContentProvider).storyDocuments.first;
    final step = (doc['steps']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .firstWhere((s) => s['kind'] == 'quest');
    final quest = container
        .read(bundledContentProvider)
        .quest(step['quest_id']! as String, 'en')!;
    final wrong = (quest.answerIndex + 1) % quest.options.length;
    await tester.ensureVisible(find.byKey(ValueKey('pixel-answer-$wrong')));
    await tester.tap(find.byKey(ValueKey('pixel-answer-$wrong')));
    await tester.pumpAndSettle();
    expect(find.text('Not quite. Take another look—I’m with you.'),
        findsOneWidget);
    await tester.ensureVisible(
        find.byKey(ValueKey('pixel-answer-${quest.answerIndex}')));
    await tester.tap(find.byKey(ValueKey('pixel-answer-${quest.answerIndex}')));
    await tester.pumpAndSettle();
    expect(tester.widget<PixelVasily>(find.byType(PixelVasily)).celebrating,
        isTrue);
    expect(container.read(storyProgressProvider(StoryLocation.museum)).step, 0);
    expect(container.read(storyProgressProvider(StoryLocation.home)).step, 0);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  test('blink and celebration have distinct native pixel frames', () async {
    Future<List<int>> render(int frame, bool happy) async {
      final recorder = ui.PictureRecorder();
      PixelCatPainter(frame, happy)
          .paint(Canvas(recorder), const Size(256, 256));
      final picture = recorder.endRecording();
      final image = await picture.toImage(256, 256);
      final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
      if (frame == 0 && !happy) {
        File('${Directory.systemTemp.path}/anfilada-pixel-cat.png')
            .writeAsBytesSync(bytes);
      }
      image.dispose();
      picture.dispose();
      return bytes;
    }

    final idle = await render(0, false);
    expect(await render(43, false), isNot(equals(idle)));
    expect(await render(12, true), isNot(equals(idle)));
  });
}
