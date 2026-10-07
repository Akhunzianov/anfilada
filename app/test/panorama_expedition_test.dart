import 'dart:math';

import 'package:anfilada/features/battles/territory/panorama/panorama_expedition.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every room appears once; answers cannot be submitted twice', () {
    var game = PanoramaExpedition.start(roomCount: 6, random: Random(1));
    expect(game.deck.toSet().length, 6);
    for (var round = 0; round < 6; round++) {
      expect(game.next(), same(game));
      final answered = game.answer(game.target);
      expect(answered.answer(0), same(answered));
      expect(answered.history.last.guess, game.target);
      game = answered.next();
    }
    expect(game.finished, isTrue);
    expect(game.correct, 6);
    expect(game.next(), same(game));
  });

  test('a wrong pin is recorded and moving on never changes history', () {
    final game = PanoramaExpedition.start(roomCount: 6, random: Random(2));
    final answered = game.answer((game.target + 1) % 6);
    expect(answered.correct, 0);
    expect(game.history, isEmpty);
    expect(answered.next().history, answered.history);
    expect(() => answered.history.clear(), throwsUnsupportedError);
    expect(() => game.answer(6), throwsRangeError);
  });
}
