import 'package:anfilada/l10n/localization_delegates.dart';
import 'dart:async';

import 'package:anfilada/features/review/review_providers.dart';
import 'package:anfilada/features/review/review_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

Future<void> pumpReview(
    WidgetTester tester, ProviderContainer container) async {
  await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: appLocalizationDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: ReviewScreen())));
  await tester.pumpAndSettle();
}

Future<void> closeReview(
    WidgetTester tester, ProviderContainer container) async {
  await tester.pumpWidget(const SizedBox.shrink());
  container.dispose();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('loading becomes an empty deck once local data is ready',
      (tester) async {
    final loading = Completer<ReviewOverview>();
    final container = ProviderContainer(overrides: [
      ...fixtureOverrides,
      reviewOverviewProvider.overrideWith((ref) => loading.future),
    ]);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppL10n.supportedLocales,
            home: ReviewScreen())));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    loading.complete(const ReviewOverview(cards: [], due: []));
    await tester.pumpAndSettle();
    expect(
        find.text('Visit a hall to unlock its review cards'), findsOneWidget);
    await closeReview(tester, container);
  });

  testWidgets('a load error offers a working retry', (tester) async {
    var attempts = 0;
    final container = ProviderContainer(overrides: [
      ...fixtureOverrides,
      reviewOverviewProvider.overrideWith((ref) async {
        if (++attempts == 1) throw StateError('Storage unavailable');
        return const ReviewOverview(cards: [], due: []);
      }),
    ]);
    await pumpReview(tester, container);
    expect(find.text('Your review cards could not be opened. Try again.'),
        findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(
        find.text('Visit a hall to unlock its review cards'), findsOneWidget);
    await closeReview(tester, container);
  });
  testWidgets(
      'a scheduled session finishes with saved progress and tomorrow’s plan',
      (tester) async {
    final now = DateTime.utc(2026, 10, 5, 12);
    final container = ProviderContainer(overrides: [
      ...fixtureOverrides,
      reviewClockProvider.overrideWithValue(() => now),
    ]);
    final store = container.read(reviewStoreProvider);
    await tester.runAsync(() => store.unlock(['demo-1']));
    await pumpReview(tester, container);
    expect(find.text('Due now: 1 · In your collection: 1'), findsOneWidget);
    await tester.ensureVisible(find.text('Start: 1 card'));
    await tester.tap(find.text('Start: 1 card'));
    await tester.pumpAndSettle();
    await tester.runAsync(
        () => container.read(reviewSessionProvider.notifier).answer(1700));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Deck done! Cards learned: 1'), findsOneWidget);
    await tester.tap(find.text('Back to my review plan'));
    await tester.pumpAndSettle();
    expect(find.text('All caught up! Let your memory rest.'), findsOneWidget);
    expect(find.textContaining('Next review:'), findsOneWidget);
    expect(find.text('Start: 1 card'), findsNothing);
    expect(find.text('Practise all cards'), findsOneWidget);
    final stored = await tester.runAsync(() => store.watch().first);
    expect(stored?['demo-1']?.box, 1);
    await closeReview(tester, container);
  });

  testWidgets('waiting cards become due while the plan stays open',
      (tester) async {
    var now = DateTime.utc(2026, 10, 5, 12);
    final container = ProviderContainer(overrides: [
      ...fixtureOverrides,
      reviewClockProvider.overrideWithValue(() => now),
    ]);
    final store = container.read(reviewStoreProvider);
    await tester
        .runAsync(() => store.record('demo-1', correct: false, now: now));
    await pumpReview(tester, container);
    expect(find.text('Due now: 0 · In your collection: 1'), findsOneWidget);
    now = now.add(const Duration(minutes: 10));
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(find.text('Due now: 1 · In your collection: 1'), findsOneWidget);
    await closeReview(tester, container);
  });
}
