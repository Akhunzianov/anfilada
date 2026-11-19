import 'dart:ui' as ui;
import 'package:anfilada/features/pixel_trial/pixel_art.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
      'contextual reactions differ, animate, and stay within every outfit canvas',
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
      for (final motion in [
        VasilyMotion.inspecting,
        VasilyMotion.sheepish,
        VasilyMotion.presenting
      ]) {
        for (final frame in [0, 22]) {
          final recorder = ui.PictureRecorder();
          PixelCatPainter(frame, false, skin: 'vasily.$outfit', motion: motion)
              .paint(Canvas(recorder), const Size(256, 256));
          final picture = recorder.endRecording(),
              image = await picture.toImage(256, 256);
          final bytes =
              (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!
                  .buffer
                  .asUint8List();
          signatures.add(bytes.toString());
          for (var x = 0; x < 256; x++) {
            expect(bytes[x * 4 + 3], 0);
            expect(bytes[((255 * 256) + x) * 4 + 3], 0);
            expect(bytes[(x * 256) * 4 + 3], 0);
            expect(bytes[(x * 256 + 255) * 4 + 3], 0);
          }
          picture.dispose();
          image.dispose();
        }
      }
      expect(signatures.length, 6);
    }
  });
  testWidgets('all contextual reactions obey reduced motion', (tester) async {
    for (final motion in VasilyMotion.values) {
      await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
              data: const MediaQueryData(disableAnimations: true),
              child: PixelVasily(motion: motion))));
      await tester.pump(const Duration(seconds: 10));
      final painters = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((widget) => widget.painter)
          .whereType<PixelCatPainter>();
      expect(painters.single.frame, 0);
    }
    await tester.pumpWidget(const SizedBox());
  });
}
