import 'dart:math';
import 'dart:ui' show Locale;

import '../../core/bundled_content.dart';
import '../../core/models.dart';
import '../../l10n/app_localizations.dart';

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
    {Random? random, BattleFormat format = BattleFormat.classic}) {
  final rng = random ?? Random();
  final cards = content.exercises(courseSlug, locale);
  final pictures = {
    for (final card in cards)
      if (card.picture case final picture?)
        picture.asset.split('/').last: picture
  };
  final l10n = lookupAppL10n(Locale(locale));
  PracticeQuestion choice(String id, Picture picture, String prompt,
          List<String> options, int answer,
          {List<String> files = const [],
          String? explanation,
          List<int> tiles = const []}) =>
      PracticeQuestion(
          id: id,
          answer: answer,
          picture: picture,
          story: explanation ?? picture.caption,
          round: BattleRound(
              index: 0,
              isYear: false,
              prompt: prompt,
              options: options,
              pictureChoices: files,
              format: format,
              gap: tiles.isEmpty ? null : tiles[answer],
              tiles: tiles,
              resolved: false,
              answeredBy: const {},
              answers: const []));
  final pool = <PracticeQuestion>[
    if (format == BattleFormat.classic || format == BattleFormat.dates)
      for (final card in cards)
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
    if (format == BattleFormat.classic)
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
  ];
  if (format == BattleFormat.restore) {
    for (final entry in pictures.entries) {
      final tiles = List.generate(9, (i) => i)..shuffle(rng);
      pool.add(choice(entry.key, entry.value, l10n.arenaRestorePrompt,
          const ['A', 'B', 'C'], rng.nextInt(3),
          tiles: tiles.take(3).toList()));
    }
  }
  if ((format == BattleFormat.detail || format == BattleFormat.flash) &&
      pictures.length >= 3) {
    for (final entry in pictures.entries) {
      final distractors = pictures.keys
          .where((file) => file != entry.key)
          .toList()
        ..shuffle(rng);
      final files = [entry.key, ...distractors.take(2)]..shuffle(rng);
      pool.add(choice(
          entry.key,
          entry.value,
          format == BattleFormat.flash
              ? l10n.arenaFlashPrompt
              : l10n.arenaFragment,
          const ['A', 'B', 'C'],
          files.indexOf(entry.key),
          files: files));
    }
  }
  if (format == BattleFormat.compare) {
    for (final card in cards) {
      final picture = card.picture;
      if (picture == null) continue;
      final pivot =
          card.answerYear + (rng.nextBool() ? 1 : -1) * (6 + rng.nextInt(19));
      pool.add(choice(
          card.id,
          picture,
          card.prompt,
          [l10n.arenaBefore(pivot), l10n.arenaAfter(pivot)],
          card.answerYear < pivot ? 0 : 1,
          explanation: '${card.answerYear}'));
    }
  }
  pool.shuffle(rng);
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
              pictureChoices: question.round.pictureChoices,
              format: format,
              tiles: question.round.tiles,
              gap: question.round.gap,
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
