import 'package:anfilada/features/quests/photo_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'right picture needs both similarity and separation from other pictures',
    () {
      expect(
        classifyPhoto({'target': 93, 'other': 63}, 'target').correct,
        isTrue,
      );
      expect(
        classifyPhoto({'target': 93, 'other': 90}, 'target').correct,
        isFalse,
      );
      expect(
        classifyPhoto({'target': 55, 'other': 30}, 'target').correct,
        isFalse,
      );
      expect(
        classifyPhoto({'target': 80, 'other': 100}, 'target').correct,
        isFalse,
      );
    },
  );
}
