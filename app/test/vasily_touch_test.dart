import 'dart:ui' as ui;

import 'package:anfilada/design/companion_interaction.dart';
import 'package:anfilada/features/pixel_trial/pixel_art.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> openCompanion(WidgetTester tester,
        {bool reducedMotion = false,
        bool animate = true,
        bool enabled = true}) =>
    tester.pumpWidget(MaterialApp(
        home: MediaQuery(
            data: MediaQueryData(disableAnimations: reducedMotion),
            child: Scaffold(
                body: InteractiveVasily(
                    size: 192,
                    skin: 'vasily.crown',
                    animate: animate,
                    loop: false,
                    enabled: enabled,
                    label: 'Vasily',
                    hint: 'Say hello',
                    reactions: const ['Wave', 'Purr', 'Wink'])))));

PixelCatPainter catPainter(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((paint) => paint.painter)
    .whereType<PixelCatPainter>()
    .single;

void main() {
  testWidgets('roaming stays inside its stage and freezes for reduced motion',
      (tester) async {
    for (final reduced in [false, true]) {
      await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: Scaffold(
            body: InteractiveVasily(
                size: 192,
                label: 'Vasily',
                hint: 'Hello',
                reactions: const ['Wave', 'Purr', 'Wink'])),
      )));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      final transform = tester.widget<Transform>(
          find.byKey(const ValueKey('vasily-roaming-offset')));
      final x = transform.transform.storage[12];
      expect(x.abs(), lessThanOrEqualTo(192 * .12 + 2));
      if (!reduced) {
        final frame = catPainter(tester).frame;
        expect(frame, lessThanOrEqualTo(24),
            reason: 'A short stroll must not cycle the paws repeatedly');
        await tester.pump(const Duration(milliseconds: 100));
        expect(catPainter(tester).frame - frame, inInclusiveRange(0, 4),
            reason:
                'Walking must not race through dozens of leg poses per frame');
      }
      if (reduced) {
        expect(x, 0);
      } else {
        expect(x, isNot(0));
      }
      final stage =
          tester.getRect(find.byKey(const ValueKey('vasily-roaming-offset')));
      expect(stage.width, lessThanOrEqualTo(192));
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    }
  });

  test('touch poses are distinct and stay inside the canvas with every outfit',
      () async {
    for (final outfit in [
      'default',
      'bow',
      'crown',
      'top_hat',
      'scarf',
      'beret',
      'detective',
      'astronaut',
      'royal'
    ]) {
      final signatures = <String>{};
      for (final reaction in VasilyTouchReaction.values) {
        final recorder = ui.PictureRecorder();
        PixelCatPainter(22, false,
                skin: 'vasily.$outfit', touchReaction: reaction)
            .paint(Canvas(recorder), const Size(256, 256));
        final picture = recorder.endRecording();
        final image = await picture.toImage(256, 256);
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        final bytes = data!.buffer.asUint8List();
        signatures.add(bytes.toString());
        for (var edge = 0; edge < 256; edge++) {
          for (final pixel in [
            edge,
            255 * 256 + edge,
            edge * 256,
            edge * 256 + 255
          ]) {
            expect(bytes[pixel * 4 + 3], 0,
                reason: '$outfit / ${reaction.name} must not clip');
          }
        }
        image.dispose();
        picture.dispose();
      }
      expect(signatures.length, 3);
    }
  });

  testWidgets(
      'touch cycles finite reactions without losing the equipped outfit',
      (tester) async {
    await openCompanion(tester);
    for (final caption in ['Wave', 'Purr', 'Wink']) {
      await tester.tap(find.byType(InteractiveVasily));
      await tester.pump();
      expect(find.text(caption), findsOneWidget);
      final before = catPainter(tester);
      expect(before.skin, 'vasily.crown');
      expect(before.touchReaction, isNotNull);
      await tester.pump(const Duration(milliseconds: 500));
      expect(catPainter(tester).frame, greaterThan(before.frame));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Say hello'), findsOneWidget);
      expect(catPainter(tester).touchReaction, isNull);
    }
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'rapid taps replace the reaction and disposal cancels its lifetime',
      (tester) async {
    await openCompanion(tester);
    await tester.tap(find.byType(InteractiveVasily));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byType(InteractiveVasily));
    await tester.pump(const Duration(milliseconds: 950));
    expect(find.text('Purr'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'switching reduced motion on stops an active reaction immediately',
      (tester) async {
    await openCompanion(tester);
    await tester.tap(find.byType(InteractiveVasily));
    await tester.pump(const Duration(milliseconds: 200));
    await openCompanion(tester, reducedMotion: true);
    final before = catPainter(tester).frame;
    await tester.pump(const Duration(milliseconds: 500));
    expect(catPainter(tester).frame, before);
    expect(find.text('Wave'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  for (final reducedMotion in [false, true]) {
    testWidgets('static feedback when animation is disabled $reducedMotion',
        (tester) async {
      await openCompanion(tester,
          reducedMotion: reducedMotion, animate: reducedMotion);
      await tester.tap(find.byType(InteractiveVasily));
      await tester.pump();
      final before = catPainter(tester);
      await tester.pump(const Duration(milliseconds: 500));
      expect(catPainter(tester).frame, before.frame);
      expect(find.text('Wave'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Say hello'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('keyboard activation and semantics expose the same hello action',
      (tester) async {
    final handle = tester.ensureSemantics();
    await openCompanion(tester);
    expect(find.bySemanticsLabel('Vasily'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.text('Wave'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(find.text('Purr'), findsOneWidget);
    final semantics = tester.getSemantics(find.bySemanticsLabel('Vasily'));
    expect(semantics.getSemanticsData().value, 'Purr');
    handle.dispose();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('noninteractive use does not expose or capture a hello action',
      (tester) async {
    await openCompanion(tester, enabled: false);
    expect(find.text('Say hello'), findsNothing);
    await tester.tap(find.byType(InteractiveVasily));
    await tester.pump();
    expect(catPainter(tester).touchReaction, isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
