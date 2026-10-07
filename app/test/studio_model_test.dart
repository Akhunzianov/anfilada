import 'dart:convert';

import 'package:anfilada/features/studio/domain/studio_document.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('studio round trip preserves composition, light and brush strokes', () {
    final document =
        StudioDocument.empty().copyWith(title: 'My night', light: .8, objects: [
      const StudioObject(
          id: 'pear-1',
          kind: StudioKind.pear,
          x: .4,
          y: .6,
          scale: .2,
          angle: .3,
          color: 2)
    ], strokes: [
      StudioStroke(
          points: const [StudioPoint(.1, .2), StudioPoint(.2, .3)],
          color: 1,
          width: .01)
    ]);
    final restored = StudioDocument.decode(jsonEncode(document.toJson()));
    expect(restored.title, 'My night');
    expect(restored.light, .8);
    expect(restored.objects.single.angle, .3);
    expect(restored.strokes.single.points.last.x, .2);
    expect(restored.toJson(), document.toJson());
  });

  test('malformed saved art is rejected instead of silently replaced', () {
    final json = StudioDocument.empty().toJson();
    json['version'] = 99;
    expect(
        () => StudioDocument.decode(jsonEncode(json)), throwsFormatException);
    final invalid = StudioDocument.empty().toJson();
    invalid['light'] = double.infinity;
    expect(() => StudioDocument.fromJson(invalid), throwsFormatException);
  });
}
