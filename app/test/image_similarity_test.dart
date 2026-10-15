import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/features/activities/image_similarity.dart';

void main() {
  final painting = Uint8List.fromList(
    List.generate(
      24 * 24 * 4,
      (i) => i % 4 == 3 ? 255 : ((i ~/ 4 + (i % 4) * 91) % 256),
    ),
  );
  test('identical images score 100', () {
    expect(imageSimilarity(painting, painting), 100);
  });
  test('blank canvas cannot get a successful score', () {
    final blank = Uint8List.fromList(List.filled(24 * 24 * 4, 255));
    expect(imageSimilarity(painting, blank), 0);
  });
  test('different compositions score lower than identical', () {
    final shifted = Uint8List.fromList(
      List.generate(
        painting.length,
        (i) => i % 4 == 3 ? 255 : 255 - painting[i],
      ),
    );
    expect(imageSimilarity(painting, shifted), lessThan(70));
  });
}
