import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models.dart';
import '../../core/providers.dart';

/// How far off a guessed year may be and still count. Nobody remembers an exact year
/// from one visit; the point is the era.
const int kYearTolerance = 10;

/// Cards from halls the user actually visited — including check-ins still waiting to
/// sync, so the deck is there straight after an offline visit.
final reviewDeckProvider = FutureProvider<List<ReviewCard>>((ref) async {
  final pending = ref.watch(pendingHallSlugsProvider);
  final courses = await ref.watch(coursesProvider.future);
  final api = ref.watch(apiClientProvider);

  final visited = {
    ...pending,
    for (final course in courses)
      for (final hall in course.halls)
        if (hall.visited) hall.slug,
  };
  return [
    for (final course in courses)
      for (final card in await api.getExercises(course.slug))
        if (visited.contains(card.hallSlug)) card,
  ];
});

class ReviewAnswer {
  const ReviewAnswer({
    required this.card,
    required this.guess,
    required this.correct,
  });

  final ReviewCard card;
  final int guess;
  final bool correct;
}

class ReviewSession {
  const ReviewSession({
    required this.queue,
    required this.learned,
    this.lastAnswer,
  });

  /// Cards still to answer; the first is the current one.
  final List<ReviewCard> queue;
  final int learned;

  /// The answer just given, shown as feedback until the user moves on.
  final ReviewAnswer? lastAnswer;

  bool get finished => queue.isEmpty && lastAnswer == null;
}

/// One pass through the deck. A missed card goes to the back of the queue and comes
/// round again, so the session ends only when every card has been answered correctly.
class ReviewSessionNotifier extends Notifier<ReviewSession?> {
  @override
  ReviewSession? build() => null;

  void start(List<ReviewCard> cards) {
    state = ReviewSession(queue: cards, learned: 0);
    ref.read(reviewGuessProvider.notifier).state = null;
  }

  void answer(int guess) {
    final session = state;
    if (session == null || session.queue.isEmpty) return;
    if (session.lastAnswer != null) return;

    final card = session.queue.first;
    final correct = (guess - card.answerYear).abs() <= kYearTolerance;
    final rest = session.queue.sublist(1);
    state = ReviewSession(
      queue: correct ? rest : [...rest, card],
      learned: session.learned + (correct ? 1 : 0),
      lastAnswer: ReviewAnswer(card: card, guess: guess, correct: correct),
    );
  }

  void next() {
    final session = state;
    if (session == null) return;
    state = ReviewSession(queue: session.queue, learned: session.learned);
    ref.read(reviewGuessProvider.notifier).state = null;
  }
}

final reviewSessionProvider =
    NotifierProvider<ReviewSessionNotifier, ReviewSession?>(
  ReviewSessionNotifier.new,
);

/// The slider position for the current card; null until the user moves it.
final reviewGuessProvider = StateProvider<int?>((ref) => null);
