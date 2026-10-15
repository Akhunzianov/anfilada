import 'dart:io';
import 'package:anfilada/core/bundled_content.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/activities/image_similarity.dart';
import 'package:anfilada/features/quests/photo_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'actual bundled painting is accepted and a different target is refused',
      (tester) async {
    final container = ProviderContainer(overrides: [
      bundledContentProvider.overrideWithValue(BundledContent.fromJsonString(
          File('assets/content.json').readAsStringSync())),
      localeProvider.overrideWith((ref) => 'en'),
    ]);
    addTearDown(container.dispose);
    final targets =
        container.read(photoTargetsProvider('hermitage.dutch-golden-age'));
    expect(targets.length, greaterThan(1));
    await tester.runAsync(() async {
      final bytes = await rootBundle.load(targets.first.picture.asset);
      final image = await decodeComparisonImage(
          bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
      final samples = await imageSamples(image);
      image.dispose();
      final correct = await compareQuestPhoto(
          samples, targets, targets.first.picture.asset);
      final wrong =
          await compareQuestPhoto(samples, targets, targets.last.picture.asset);
      expect(correct.correct, isTrue);
      expect(correct.score, closeTo(100, .01));
      expect(wrong.correct, isFalse);
    });
  });
}
