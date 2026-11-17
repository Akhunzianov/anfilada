import 'package:anfilada/l10n/localization_delegates.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/core/models.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/review/review_providers.dart';
import 'package:anfilada/features/review/review_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';

import 'fixtures.dart';

const _card = ReviewCard(
  id: 'c1',
  hallSlug: 'h1',
  prompt: 'p',
  answerYear: 1700,
  rangeStart: 1600,
  rangeEnd: 1800,
);

const _other = ReviewCard(
  id: 'c2',
  hallSlug: 'h2',
  prompt: 'p',
  answerYear: 1650,
  rangeStart: 1600,
  rangeEnd: 1800,
);

void main() {
  test('the deck holds cards only for visited halls, pending ones included',
      () async {
    final container = ProviderContainer(overrides: fixtureOverrides);
    addTearDown(container.dispose);
    expect(await container.read(reviewDeckProvider.future), isEmpty);

    await container.read(setDemoOfflineProvider)(true);
    await container.read(checkInProvider)('demo.hall.2', VisitMode.virtual);

    final deck = await container.read(reviewDeckProvider.future);
    expect(deck.map((c) => c.hallSlug), ['demo.hall.2']);
  });

  group('review session', () {
    late ProviderContainer container;
    late ReviewSessionNotifier session;

    setUp(() {
      container = ProviderContainer(overrides: fixtureOverrides);
      session = container.read(reviewSessionProvider.notifier);
      session.start([_card, _other]);
    });
    tearDown(() => container.dispose());

    ReviewSession state() => container.read(reviewSessionProvider)!;

    test('a guess within the tolerance counts as correct', () async {
      await session.answer(1700 + kYearTolerance);
      expect(state().lastAnswer!.correct, isTrue);
      expect(state().learned, 1);
      expect(state().queue, [_other]);
    });

    test('a missed card goes to the back of the queue', () async {
      await session.answer(1700 + kYearTolerance + 1);
      expect(state().lastAnswer!.correct, isFalse);
      expect(state().learned, 0);
      expect(state().queue, [_other, _card]);
    });

    test('the session finishes only when every card is learned', () async {
      await session.answer(1600);
      session.next();
      await session.answer(1650);
      session.next();
      expect(state().finished, isFalse);

      await session.answer(1700);
      session.next();
      expect(state().finished, isTrue);
      expect(state().learned, 2);
    });

    test('answering twice without moving on is ignored', () async {
      await session.answer(1700);
      await session.answer(1650);
      expect(state().learned, 1);
      expect(state().queue, [_other]);
    });
  });

  testWidgets('Check stays disabled until the slider is moved', (tester) async {
    final container = ProviderContainer(overrides: fixtureOverrides);
    addTearDown(container.dispose);
    await container.read(checkInProvider)('demo.hall.1', VisitMode.virtual);
    container.read(reviewSessionProvider.notifier).start([_card]);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: appLocalizationDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: ReviewScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    FilledButton check() =>
        tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Check'));
    expect(check().onPressed, isNull);

    container.read(reviewGuessProvider.notifier).state = 1700;
    await tester.pump();
    expect(check().onPressed, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
    await tester.pumpAndSettle();
  });
}
