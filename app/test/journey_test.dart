import 'package:anfilada/app.dart';
import 'package:anfilada/features/journey/domain/journey.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

JourneyStepStatus statusOf(List<JourneyStep> steps, JourneyStepId id) =>
    steps.firstWhere((step) => step.id == id).status;

void main() {
  group('buildJourney', () {
    test('a new user starts at the first step with the rest locked', () {
      final steps = buildJourney(const JourneyFacts());
      expect(steps, hasLength(JourneyStepId.values.length));
      expect(statusOf(steps, JourneyStepId.meet), JourneyStepStatus.current);
      expect(steps.skip(1).map((step) => step.status),
          everyElement(JourneyStepStatus.locked));
    });

    test('the current step is the first one not yet done', () {
      final steps = buildJourney(const JourneyFacts(
        hasName: true,
        opened: {JourneyStepId.intro},
        hallsVisited: 1,
        hallsInCourse: 6,
      ));
      expect(statusOf(steps, JourneyStepId.firstHall), JourneyStepStatus.done);
      expect(
          statusOf(steps, JourneyStepId.firstQuest), JourneyStepStatus.current);
      expect(statusOf(steps, JourneyStepId.review), JourneyStepStatus.locked);
    });

    test('work done while exploring counts even ahead of the current step', () {
      final steps =
          buildJourney(const JourneyFacts(hasPanorama: true, hasCopy: true));
      expect(statusOf(steps, JourneyStepId.meet), JourneyStepStatus.current);
      expect(statusOf(steps, JourneyStepId.panorama), JourneyStepStatus.done);
      expect(statusOf(steps, JourneyStepId.copy), JourneyStepStatus.done);
    });

    test('the whole course needs every hall, and a course to exist', () {
      expect(const JourneyFacts().isDone(JourneyStepId.wholeCourse), isFalse);
      expect(
          const JourneyFacts(hallsVisited: 5, hallsInCourse: 6)
              .isDone(JourneyStepId.wholeCourse),
          isFalse);
      expect(
          const JourneyFacts(hallsVisited: 6, hallsInCourse: 6)
              .isDone(JourneyStepId.wholeCourse),
          isTrue);
    });

    test('every step belongs to one of the three chapters in order', () {
      final chapters = [
        for (final step in buildJourney(const JourneyFacts())) step.chapter
      ];
      final sorted = [...chapters]..sort((a, b) => a.index.compareTo(b.index));
      expect(chapters, sorted);
      expect(chapters.toSet(), JourneyChapter.values.toSet());
    });
  });

  testWidgets('the app opens on the path, which leads step by step',
      (tester) async {
    await tester.pumpWidget(
        ProviderScope(overrides: fixtureOverrides, child: const AnfiladaApp()));
    await tester.pumpAndSettle();

    expect(find.text('Путь с Василием'), findsOneWidget);
    expect(find.text('Пройдено 0 из 13'), findsOneWidget);
    expect(find.text('Представьтесь Василию'), findsWidgets);

    await tester.tap(find.text('Представиться'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Nina');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(find.text('Nina, ваш путь'), findsOneWidget);
    expect(find.text('Пройдено 1 из 13'), findsOneWidget);
    expect(find.text('Поехали'), findsOneWidget);

    await tester.tap(find.text('Поехали'));
    await tester.pumpAndSettle();
    expect(find.text('Demo intro, part one'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Пройдено 2 из 13'), findsOneWidget);
    await closeApp(tester);
  });

  testWidgets('every mode stays reachable from the Explore tab',
      (tester) async {
    await tester.pumpWidget(
        ProviderScope(overrides: fixtureOverrides, child: const AnfiladaApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Исследовать'));
    await tester.pumpAndSettle();
    expect(find.text('Эрмитаж'), findsOneWidget);
    expect(find.text('Игры с Василием'), findsOneWidget);
    await closeApp(tester);
  });
}
