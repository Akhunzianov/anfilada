import 'dart:math';

class PanoramaAttempt {
  const PanoramaAttempt(this.target, this.guess);
  final int target;
  final int guess;
  bool get correct => target == guess;
}

class PanoramaExpedition {
  Map<String, Object?> toJson() => {
        'deck': deck,
        'index': index,
        'finished': finished,
        'history': [
          for (final attempt in history)
            {'target': attempt.target, 'guess': attempt.guess}
        ],
      };

  factory PanoramaExpedition.fromJson(Map<String, Object?> json,
      {required int roomCount}) {
    final deck = (json['deck'] as List<Object?>).cast<int>();
    final index = json['index'] as int;
    final history = [
      for (final item in json['history'] as List<Object?>)
        PanoramaAttempt((item as Map<String, Object?>)['target'] as int,
            item['guess'] as int)
    ];
    final finished = json['finished'] as bool;
    if (deck.length != roomCount ||
        deck.toSet().length != roomCount ||
        deck.any((room) => room < 0 || room >= roomCount) ||
        index < 0 ||
        index >= roomCount ||
        (history.length != index && history.length != index + 1) ||
        (finished && (index != roomCount - 1 || history.length != roomCount))) {
      throw const FormatException('Invalid expedition');
    }
    for (var round = 0; round < history.length; round++) {
      if (history[round].target != deck[round] ||
          history[round].guess < 0 ||
          history[round].guess >= roomCount) {
        throw const FormatException('Invalid expedition guess');
      }
    }
    return PanoramaExpedition._(List.unmodifiable(deck), index, history,
        finished: finished);
  }
  PanoramaExpedition._(this.deck, this.index, List<PanoramaAttempt> history,
      {this.finished = false})
      : history = List.unmodifiable(history);

  factory PanoramaExpedition.start(
      {required int roomCount, required Random random}) {
    final deck = List.generate(roomCount, (index) => index)..shuffle(random);
    return PanoramaExpedition._(List.unmodifiable(deck), 0, []);
  }

  final List<int> deck;
  final int index;
  final List<PanoramaAttempt> history;
  int get target => deck[index];
  bool get resolved => history.length > index;
  final bool finished;
  int get correct => history.where((attempt) => attempt.correct).length;

  PanoramaExpedition answer(int guess) {
    if (resolved) return this;
    RangeError.checkValidIndex(guess, deck);
    return PanoramaExpedition._(
        deck, index, [...history, PanoramaAttempt(target, guess)]);
  }

  PanoramaExpedition next() => !resolved || finished
      ? this
      : index == deck.length - 1
          ? PanoramaExpedition._(deck, index, history, finished: true)
          : PanoramaExpedition._(deck, index + 1, history);
}
