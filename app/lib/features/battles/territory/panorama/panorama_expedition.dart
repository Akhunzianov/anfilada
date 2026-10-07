import 'dart:math';

class PanoramaAttempt {
  const PanoramaAttempt(this.target, this.guess);
  final int target;
  final int guess;
  bool get correct => target == guess;
}

class PanoramaExpedition {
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
