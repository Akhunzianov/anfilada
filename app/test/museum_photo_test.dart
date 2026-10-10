import 'dart:io';
import 'dart:ui' as ui;
import 'package:anfilada/features/activities/image_similarity.dart';
import 'package:anfilada/features/activities/photo_similarity.dart';
import 'package:anfilada/features/quests/photo_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('real museum photograph matches the painting after cropping', () async {
    final source = await decodeComparisonImage(
        await File('test/fixtures/museum-prodigal-son.jpg').readAsBytes());
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawImageRect(
        source,
        ui.Rect.fromLTWH(source.width * .14, source.height * .15,
            source.width * .78, source.height * .75),
        const ui.Rect.fromLTWH(0, 0, 240, 240),
        ui.Paint());
    final picture = recorder.endRecording();
    final crop = await picture.toImage(240, 240);
    final scores = <String, double>{};
    for (final name in [
      'rembrandt-prodigal-son',
      'rembrandt-flora',
      'steen-idlers',
      'goltzius-adam-and-eve',
      'heda-breakfast-with-a-crab'
    ]) {
      final bytes = await rootBundle.load('assets/pictures/$name.jpg');
      final reference = await decodeComparisonImage(bytes.buffer.asUint8List());
      scores[name] = photoSimilarity(
          await imageSamples(reference), await imageSamples(crop));
      reference.dispose();
    }
    source.dispose();
    crop.dispose();
    picture.dispose();
    expect(classifyPhoto(scores, 'rembrandt-prodigal-son').correct, isTrue,
        reason: scores.toString());
    expect(classifyPhoto(scores, 'rembrandt-flora').correct, isFalse);
  });
}
