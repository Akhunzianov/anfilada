import 'dart:math';

import '../../core/bundled_content.dart';
import '../../core/models.dart';

const practiceRoundSeconds = 20;

class PracticeQuestion {
  const PracticeQuestion(
      {required this.id,
      required this.round,
      required this.answer,
      this.picture,
      this.story});

  final String id;
  final BattleRound round;
  final int answer;
  final Picture? picture;
  final String? story;

  String shownAnswer(int? value) {
    if (value == null) return '—';
    return round.isYear ? '$value' : round.options[value];
  }
}

List<PracticeQuestion> practiceQuestions(
    BundledContent content, String courseSlug, String locale,
    {Random? random}) {
  final pool = <PracticeQuestion>[
    for (final card in content.exercises(courseSlug, locale))
      PracticeQuestion(
        id: card.id,
        answer: card.answerYear,
        picture: card.picture,
        round: BattleRound(
            index: 0,
            isYear: true,
            prompt: card.prompt,
            options: const [],
            resolved: false,
            answeredBy: const {},
            answers: const [],
            rangeStart: card.rangeStart,
            rangeEnd: card.rangeEnd),
      ),
    for (final quest in content.quests(courseSlug, locale))
      if (quest.mode == QuestMode.anywhere)
        PracticeQuestion(
          id: quest.id,
          answer: quest.answerIndex,
          picture: quest.picture,
          story: quest.story,
          round: BattleRound(
              index: 0,
              isYear: false,
              prompt: quest.prompt,
              options: quest.options,
              resolved: false,
              answeredBy: const {},
              answers: const []),
        ),
  ]..shuffle(random ?? Random());
  return List.unmodifiable([
    for (final (index, question) in pool.take(5).indexed)
      PracticeQuestion(
          id: question.id,
          answer: question.answer,
          picture: question.picture,
          story: question.story,
          round: BattleRound(
              index: index,
              isYear: question.round.isYear,
              prompt: question.round.prompt,
              options: question.round.options,
              rangeStart: question.round.rangeStart,
              rangeEnd: question.round.rangeEnd,
              resolved: false,
              answeredBy: const {},
              answers: const [])),
  ]);
}

class PracticeResult {
  const PracticeResult(
      {required this.question,
      required this.value,
      required this.rivalValue,
      required this.points,
      required this.rivalPoints,
      required this.correct});

  final PracticeQuestion question;
  final int? value;
  final int rivalValue;
  final int points;
  final int rivalPoints;
  final bool correct;
}

class PracticeMatch {
  PracticeMatch(
      {required List<PracticeQuestion> questions,
      List<PracticeResult> results = const [],
      this.index = 0})
      : questions = List.unmodifiable(questions),
        results = List.unmodifiable(results);

  final List<PracticeQuestion> questions;
  final List<PracticeResult> results;
  final int index;

  bool get finished => index >= questions.length;
  PracticeQuestion get current => questions[index];
  PracticeResult? get lastResult =>
      results.length > index ? results[index] : null;
  int get myScore => results.fold(0, (total, r) => total + r.points);
  int get rivalScore => results.fold(0, (total, r) => total + r.rivalPoints);

  PracticeMatch answer(int? value,
      {required int secondsLeft, required int rivalValue}) {
    if (finished || lastResult != null) return this;
    final question = current;
    int points(int? guess, int remaining) {
      if (guess == null) return 0;
      final base = question.round.isYear
          ? max(0, 100 - 2 * (guess - question.answer).abs())
          : (guess == question.answer ? 100 : 0);
      return base == 0
          ? 0
          : base +
              (50 *
                      remaining.clamp(0, practiceRoundSeconds) /
                      practiceRoundSeconds)
                  .round();
    }

    return PracticeMatch(questions: questions, index: index, results: [
      ...results,
      PracticeResult(
          question: question,
          value: value,
          rivalValue: rivalValue,
          points: points(value, secondsLeft),
          rivalPoints: points(rivalValue, 10),
          correct: value != null &&
              (question.round.isYear
                  ? (value - question.answer).abs() <= 10
                  : value == question.answer)),
    ]);
  }

  PracticeMatch next() => finished || lastResult == null
      ? this
      : PracticeMatch(questions: questions, results: results, index: index + 1);
}
