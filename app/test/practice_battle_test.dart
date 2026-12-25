import 'dart:math';
import 'dart:io';
import 'package:anfilada/core/models.dart';
import 'package:anfilada/core/bundled_content.dart';

import 'package:anfilada/features/battles/practice_battle.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

void main() {
  for (final locale in ['ru', 'en']) {
    test('all focused games use playable bundled artwork in $locale', () {
      final content = BundledContent.fromJsonString(
          File(BundledContent.bundlePath).readAsStringSync());
      final slug = content.courseSlugs.first;
      final cards = {
        for (final card in content.exercises(slug, locale)) card.id: card
      };
      for (final format in [
        BattleFormat.detail,
        BattleFormat.restore,
        BattleFormat.flash,
        BattleFormat.dates,
        BattleFormat.compare
      ]) {
        final questions = practiceQuestions(content, slug, locale,
            format: format, random: Random(42));
        expect(questions, hasLength(5));
        expect(questions.map((q) => q.id).toSet(), hasLength(5));
        for (final q in questions) {
          expect(q.round.isYear, format == BattleFormat.dates);
          expect(q.round.format, format);
          if (format == BattleFormat.restore) {
            expect(q.round.tiles.toSet(), hasLength(3));
            expect(q.round.tiles[q.answer], q.round.gap);
            expect(q.round.tiles.every((i) => i >= 0 && i < 9), isTrue);
          } else if (format == BattleFormat.detail ||
              format == BattleFormat.flash) {
            expect(q.round.pictureChoices.toSet(), hasLength(3));
            expect(q.round.pictureChoices[q.answer],
                q.picture!.asset.split('/').last);
            for (final file in q.round.pictureChoices) {
              expect(
                  File(content.pictureByFile(file, locale)!.asset).existsSync(),
                  isTrue);
            }
          } else if (format == BattleFormat.compare) {
            final year = cards[q.id]!.answerYear;
            expect(q.round.prompt, cards[q.id]!.prompt);
            expect(q.story, '$year');
            final pivot = int.parse(
                RegExp(r'[0-9]+').firstMatch(q.round.options.first)!.group(0)!);
            expect(year, isNot(pivot));
            expect(q.answer, year < pivot ? 0 : 1);
          } else {
            expect(q.answer, cards[q.id]!.answerYear);
          }
        }
      }
    });
  }

  test('practice draws distinct questions and excludes hall-only quests', () {
    final questions = practiceQuestions(fixtureContent(), 'demo.course', 'en',
        random: Random(1));
    expect(questions, hasLength(4));
    expect(questions.map((q) => q.id).toSet(), hasLength(4));
    expect(questions.map((q) => q.id), isNot(contains('find-the-crab')));
    expect(questions.map((q) => q.id), contains('spot-the-glasses'));
    expect(questions.first.round.resolved, isFalse);
    expect(questions.first.round.answer, isNull);
    expect(questions.map((q) => q.round.index), [0, 1, 2, 3]);
  });

  test('an unknown or empty theme has no practice questions', () {
    expect(practiceQuestions(fixtureContent(), 'missing', 'en'), isEmpty);
  });

  test('a fast exact year earns points, a repeat answer changes nothing', () {
    final match = PracticeMatch(
      questions: practiceQuestions(fixtureContent(), 'demo.course', 'en',
          random: Random(2)),
    );
    final answered = match.answer(match.current.answer,
        secondsLeft: 20, rivalValue: match.current.answer);
    expect(answered.myScore, 150);
    expect(answered.lastResult?.correct, isTrue);
    expect(answered.answer(0, secondsLeft: 20, rivalValue: 0), same(answered));
  });

  test('a timeout scores zero even when zero is the correct choice', () {
    final question = PracticeQuestion(
      id: 'choice',
      answer: 0,
      round: practiceQuestions(fixtureContent(), 'demo.course', 'en')
          .firstWhere((q) => !q.round.isYear)
          .round,
    );
    final answered = PracticeMatch(questions: [question])
        .answer(null, secondsLeft: 0, rivalValue: 0);
    expect(answered.myScore, 0);
    expect(answered.lastResult?.value, isNull);
    expect(answered.lastResult?.correct, isFalse);
    expect(answered.finished, isFalse);
    expect(answered.next().finished, isTrue);
  });

  test('all rounds can be reviewed after finishing, and next cannot skip', () {
    var match = PracticeMatch(
      questions: practiceQuestions(fixtureContent(), 'demo.course', 'en'),
    );
    expect(match.next(), same(match));
    while (!match.finished) {
      match = match
          .answer(match.current.answer,
              secondsLeft: 10, rivalValue: match.current.answer)
          .next();
    }
    expect(match.results, hasLength(4));
    expect(match.results.every((r) => r.correct), isTrue);
    expect(match.myScore, 500);
    expect(match.next(), same(match));
  });
}
