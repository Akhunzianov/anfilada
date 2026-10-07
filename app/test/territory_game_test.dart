import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/features/battles/territory/territory_game.dart';

void main() {
  test('deck visits all six rooms then offers three recaptures', () {
    final game = TerritoryGame.start(roomCount: 6, random: Random(42));
    expect(game.deck.length, 9);
    expect(game.deck.take(6).toSet().length, 6);
    expect(game.deck.skip(6).toSet().length, 3);
    expect(game.owners, isEmpty);
  });

  test('fastest correct captures, equal times preserve territory', () {
    expect(
        captureWinner(
            target: 2,
            playerGuess: 2,
            rivalGuess: 2,
            playerMilliseconds: 2000,
            rivalMilliseconds: 5000),
        0);
    expect(
        captureWinner(
            target: 2,
            playerGuess: 1,
            rivalGuess: 2,
            playerMilliseconds: 1000,
            rivalMilliseconds: 5000),
        1);
    expect(
        captureWinner(
            target: 2,
            playerGuess: 2,
            rivalGuess: 2,
            playerMilliseconds: 2000,
            rivalMilliseconds: 2000),
        isNull);
    expect(
        captureWinner(
            target: 2,
            playerGuess: 2,
            rivalGuess: 2,
            playerMilliseconds: 15000,
            rivalMilliseconds: 15000),
        isNull);
  });

  test('resolution is immutable and cannot run twice or submit after finish',
      () {
    var game = TerritoryGame.start(roomCount: 6, random: Random(8));
    final initial = game;
    game = game.resolve(guess: game.target, elapsedMilliseconds: 0);
    expect(initial.owners, isEmpty);
    expect(game.owners[game.target], 0);
    expect(game.resolve(guess: null, elapsedMilliseconds: 15000), same(game));
    for (var i = 1; i < 9; i++) {
      game = game.next().resolve(guess: null, elapsedMilliseconds: 15000);
    }
    expect(game.finished, isTrue);
    expect(game.history.length, 9);
    expect(game.next(), same(game));
    expect(() => game.owners[0] = 0, throwsUnsupportedError);
  });
}
