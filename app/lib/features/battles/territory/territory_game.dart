import 'dart:math';

const territoryRoundMilliseconds = 15000;

int? captureWinner(
    {required int target,
    required int? playerGuess,
    required int? rivalGuess,
    required int playerMilliseconds,
    required int rivalMilliseconds}) {
  final playerCorrect = playerGuess == target &&
      playerMilliseconds >= 0 &&
      playerMilliseconds < territoryRoundMilliseconds;
  final rivalCorrect = rivalGuess == target &&
      rivalMilliseconds >= 0 &&
      rivalMilliseconds < territoryRoundMilliseconds;
  if (!playerCorrect && !rivalCorrect) return null;
  if (!playerCorrect) return 1;
  if (!rivalCorrect) return 0;
  if (playerMilliseconds == rivalMilliseconds) return null;
  return playerMilliseconds < rivalMilliseconds ? 0 : 1;
}

class TerritoryAttempt {
  const TerritoryAttempt(
      {required this.target,
      required this.guess,
      required this.rivalGuess,
      required this.elapsedMilliseconds,
      required this.capture});
  final int target;
  final int? guess;
  final int rivalGuess;
  final int elapsedMilliseconds;
  final int? capture;
}

class TerritoryGame {
  TerritoryGame._(
      {required this.deck,
      required this.rivalGuesses,
      required this.rivalTimes,
      required this.index,
      required Map<int, int> owners,
      required List<TerritoryAttempt> history})
      : owners = Map.unmodifiable(owners),
        history = List.unmodifiable(history);

  factory TerritoryGame.start(
      {required int roomCount, required Random random}) {
    final first = List.generate(roomCount, (index) => index)..shuffle(random);
    final repeat = List.generate(roomCount, (index) => index)..shuffle(random);
    final deck = List<int>.unmodifiable([...first, ...repeat.take(3)]);
    return TerritoryGame._(
        deck: deck,
        rivalGuesses: List.unmodifiable([
          for (final target in deck)
            random.nextDouble() < .65 ? target : random.nextInt(roomCount)
        ]),
        rivalTimes: List.unmodifiable(
            [for (final _ in deck) 4000 + random.nextInt(8000)]),
        index: 0,
        owners: {},
        history: []);
  }

  final List<int> deck;
  final List<int> rivalGuesses;
  final List<int> rivalTimes;
  final int index;
  final Map<int, int> owners;
  final List<TerritoryAttempt> history;
  int get target => deck[index];
  bool get resolved => history.length > index;
  bool get finished => resolved && index == deck.length - 1;
  int score(int player) =>
      owners.values.where((owner) => owner == player).length;

  TerritoryGame resolve(
      {required int? guess, required int elapsedMilliseconds}) {
    if (resolved) return this;
    final capture = captureWinner(
        target: target,
        playerGuess: guess,
        rivalGuess: rivalGuesses[index],
        playerMilliseconds: elapsedMilliseconds,
        rivalMilliseconds: rivalTimes[index]);
    return TerritoryGame._(
        deck: deck,
        rivalGuesses: rivalGuesses,
        rivalTimes: rivalTimes,
        index: index,
        owners: {
          ...owners,
          if (capture != null) target: capture
        },
        history: [
          ...history,
          TerritoryAttempt(
              target: target,
              guess: guess,
              rivalGuess: rivalGuesses[index],
              elapsedMilliseconds: elapsedMilliseconds,
              capture: capture)
        ]);
  }

  TerritoryGame next() => !resolved || finished
      ? this
      : TerritoryGame._(
          deck: deck,
          rivalGuesses: rivalGuesses,
          rivalTimes: rivalTimes,
          index: index + 1,
          owners: owners,
          history: history);
}
