import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/storage/providers.dart';
import 'review_schedule.dart';
import 'review_store.dart';

final reviewClockProvider =
    Provider<DateTime Function()>((ref) => DateTime.now);

final reviewOwnerProvider = Provider<String>((ref) =>
    ref.watch(sessionProvider.select((session) => session?.userId)) ??
    (kUseStubApi ? 'demo' : 'guest'));

final reviewStoreProvider = Provider<ReviewStore>((ref) => ReviewStore(
    ref.watch(localDatabaseProvider), ref.watch(reviewOwnerProvider)));

final reviewHistoryProvider = StreamProvider<Map<String, ReviewProgress>>(
    (ref) => ref.watch(reviewStoreProvider).watch());

final reviewTimeProvider = StreamProvider.autoDispose<DateTime>((ref) {
  final clock = ref.watch(reviewClockProvider);
  final controller = StreamController<DateTime>();
  controller.add(clock());
  final timer = Timer.periodic(
      const Duration(minutes: 1), (_) => controller.add(clock()));
  ref.onDispose(() {
    timer.cancel();
    controller.close();
  });
  return controller.stream;
});

class ReviewOverview {
  const ReviewOverview({required this.cards, required this.due, this.nextDue});
  final List<ReviewCard> cards;
  final List<ReviewCard> due;
  final DateTime? nextDue;
}

final reviewOverviewProvider =
    FutureProvider.autoDispose<ReviewOverview>((ref) async {
  final now = ref.watch(reviewTimeProvider).valueOrNull ??
      ref.read(reviewClockProvider)();
  final cards = await ref.watch(reviewDeckProvider.future);
  final history = await ref.watch(reviewHistoryProvider.future);
  final due = [
    for (final card in cards)
      if (history[card.id]?.isDue(now) ?? true) card
  ];
  final future = [
    for (final card in cards)
      if (history[card.id] case final progress?)
        if (!progress.isDue(now)) progress.dueAt
  ]..sort();
  return ReviewOverview(
      cards: cards, due: due, nextDue: future.isEmpty ? null : future.first);
});

/// How far off a guessed year may be and still count. Nobody remembers an exact year
/// from one visit; the point is the era.
const int kYearTolerance = 10;

/// Cards from halls the user actually visited — including check-ins still waiting to
/// sync, so the deck is there straight after an offline visit.
final reviewDeckProvider = FutureProvider<List<ReviewCard>>((ref) async {
  final pending = ref.watch(pendingHallSlugsProvider);
  final coursesFuture = ref
      .watch(coursesProvider.future)
      .onError<ApiException>((_, __) => const <Course>[]);
  final content = ref.watch(bundledContentProvider);
  final locale = ref.watch(localeProvider);
  final store = ref.watch(reviewStoreProvider);
  final unlocked = await store.unlocked();
  final courses = unlocked.isEmpty && pending.isEmpty
      ? await coursesFuture
      : ref.read(coursesProvider).valueOrNull ?? const <Course>[];

  final visited = {
    ...pending,
    for (final course in courses)
      for (final hall in course.halls)
        if (hall.visited) hall.slug,
  };
  final cards = [
    for (final slug in content.courseSlugs)
      for (final card in content.exercises(slug, locale))
        if (visited.contains(card.hallSlug) || unlocked.contains(card.id)) card,
  ];
  await store.unlock(cards.map((card) => card.id));
  return cards;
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
    this.practice = false,
    this.saving = false,
    this.saveFailed = false,
  });

  /// Cards still to answer; the first is the current one.
  final List<ReviewCard> queue;
  final int learned;
  final bool practice;
  final bool saving;
  final bool saveFailed;

  /// The answer just given, shown as feedback until the user moves on.
  final ReviewAnswer? lastAnswer;

  bool get finished => queue.isEmpty && lastAnswer == null;
}

/// One pass through the deck. A missed card goes to the back of the queue and comes
/// round again, so the session ends only when every card has been answered correctly.
class ReviewSessionNotifier extends Notifier<ReviewSession?> {
  @override
  ReviewSession? build() {
    ref.watch(reviewOwnerProvider);
    return null;
  }

  void start(List<ReviewCard> cards, {bool practice = false}) {
    state = ReviewSession(
        queue: List.unmodifiable(cards), learned: 0, practice: practice);
    ref.read(reviewGuessProvider.notifier).state = null;
  }

  Future<void> answer(int guess) async {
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
      practice: session.practice,
      saving: !session.practice,
    );
    if (!session.practice) await _save(card, correct);
  }

  void end() {
    state = null;
    ref.invalidate(reviewOverviewProvider);
  }

  Future<void> _save(ReviewCard card, bool correct) async {
    final owner = ref.read(reviewOwnerProvider);
    try {
      await ref.read(reviewStoreProvider).record(card.id,
          correct: correct, now: ref.read(reviewClockProvider)());
      if (owner != ref.read(reviewOwnerProvider)) return;
      final current = state;
      if (current == null) return;
      state = ReviewSession(
          queue: current.queue,
          learned: current.learned,
          lastAnswer: current.lastAnswer,
          practice: current.practice);
    } catch (_) {
      if (owner != ref.read(reviewOwnerProvider)) return;
      final current = state;
      if (current == null) return;
      state = ReviewSession(
          queue: current.queue,
          learned: current.learned,
          lastAnswer: current.lastAnswer,
          practice: current.practice,
          saveFailed: true);
    }
  }

  Future<void> retrySave() async {
    final current = state;
    final answer = current?.lastAnswer;
    if (current == null || answer == null || !current.saveFailed) return;
    state = ReviewSession(
        queue: current.queue,
        learned: current.learned,
        lastAnswer: answer,
        saving: true);
    await _save(answer.card, answer.correct);
  }

  void next() {
    final session = state;
    if (session == null ||
        session.lastAnswer == null ||
        session.saving ||
        session.saveFailed) {
      return;
    }
    state = ReviewSession(
        queue: session.queue,
        learned: session.learned,
        practice: session.practice);
    ref.read(reviewGuessProvider.notifier).state = null;
  }
}

final reviewSessionProvider =
    NotifierProvider<ReviewSessionNotifier, ReviewSession?>(
  ReviewSessionNotifier.new,
);

/// The slider position for the current card; null until the user moves it.
final reviewGuessProvider = StateProvider<int?>((ref) => null);
