import 'dart:async';

import 'package:anfilada/core/models.dart';
import 'package:anfilada/core/api_client.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/core/storage/providers.dart';
import 'package:anfilada/features/review/review_providers.dart';
import 'package:anfilada/features/review/review_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

class _FailOnceStore extends ReviewStore {
  _FailOnceStore(super.database, super.owner);
  bool failed = false;

  @override
  Future<void> record(String cardId,
      {required bool correct, required DateTime now}) async {
    if (!failed) {
      failed = true;
      throw StateError('Storage unavailable');
    }
    await super.record(cardId, correct: correct, now: now);
  }
}

void main() {
  final now = DateTime.utc(2026, 10, 5, 12);

  test('cached cards remain usable when the server reports an offline error',
      () async {
    final container = ProviderContainer(overrides: [
      ...fixtureOverrides,
      coursesProvider.overrideWith(
          (ref) => Future.error(const ApiException('offline', 0))),
    ]);
    addTearDown(container.dispose);
    await container.read(reviewStoreProvider).unlock(['demo-1']);
    final deck = await container.read(reviewDeckProvider.future);
    expect(deck.map((card) => card.id), ['demo-1']);
  });

  test('cached cards load while the server request never completes', () async {
    final container = ProviderContainer(overrides: [
      ...fixtureOverrides,
      coursesProvider.overrideWith((ref) => Completer<List<Course>>().future),
    ]);
    addTearDown(container.dispose);
    await container.read(reviewStoreProvider).unlock(['demo-1']);
    final deck = await container
        .read(reviewDeckProvider.future)
        .timeout(const Duration(seconds: 2));
    expect(deck.map((card) => card.id), ['demo-1']);
  });

  test('future cards remain in the collection but do not enter the due session',
      () async {
    final container = ProviderContainer(overrides: [
      ...fixtureOverrides,
      reviewClockProvider.overrideWithValue(() => now),
    ]);
    addTearDown(container.dispose);
    final store = container.read(reviewStoreProvider);
    await store.unlock(['demo-1', 'demo-2']);
    await store.record('demo-1', correct: true, now: now);
    container.listen(reviewOverviewProvider, (_, __) {});
    final plan = await container.read(reviewOverviewProvider.future);
    expect(plan.cards.map((card) => card.id), ['demo-1', 'demo-2']);
    expect(plan.due.map((card) => card.id), ['demo-2']);
    expect(plan.nextDue, now.add(const Duration(days: 1)));
  });

  test('extra practice leaves the schedule and ledger unchanged', () async {
    final container = ProviderContainer(overrides: fixtureOverrides);
    addTearDown(container.dispose);
    final store = container.read(reviewStoreProvider);
    await store.unlock(['demo-1']);
    await store.record('demo-1', correct: true, now: now);
    final before = (await store.watch().first)['demo-1'];
    final deck = await container.read(reviewDeckProvider.future);
    final session = container.read(reviewSessionProvider.notifier);
    session.start(deck, practice: true);
    await session.answer(1500);
    session.next();
    await session.answer(1700);
    session.next();
    expect(container.read(reviewSessionProvider)?.finished, isTrue);
    final after = (await store.watch().first)['demo-1'];
    expect(after?.box, before?.box);
    expect(after?.dueAt, before?.dueAt);
    expect((await container.read(profileProvider.future)).xp, 0);
    expect(container.read(outboxProvider).pending, isEmpty);
  });

  test('a failed save blocks Next and retry stores the answer once', () async {
    final container = ProviderContainer(overrides: [
      ...fixtureOverrides,
      reviewClockProvider.overrideWithValue(() => now),
      reviewStoreProvider.overrideWith(
          (ref) => _FailOnceStore(ref.watch(localDatabaseProvider), 'demo')),
    ]);
    addTearDown(container.dispose);
    await container.read(reviewStoreProvider).unlock(['demo-1']);
    final deck = await container.read(reviewDeckProvider.future);
    final session = container.read(reviewSessionProvider.notifier);
    session.start(deck);
    await session.answer(1700);
    expect(container.read(reviewSessionProvider)?.saveFailed, isTrue);
    session.next();
    expect(container.read(reviewSessionProvider)?.finished, isFalse);
    await session.retrySave();
    session.next();
    expect(container.read(reviewSessionProvider)?.finished, isTrue);
    expect(
        (await container.read(reviewStoreProvider).watch().first)['demo-1']
            ?.box,
        1);
  });

  test('changing account resets an unfinished review session', () {
    final owner = StateProvider<String>((ref) => 'alice');
    final container = ProviderContainer(overrides: [
      ...fixtureOverrides,
      reviewOwnerProvider.overrideWith((ref) => ref.watch(owner)),
    ]);
    addTearDown(container.dispose);
    container
        .read(reviewSessionProvider.notifier)
        .start(fixtureContent().exercises('demo.course', 'en'), practice: true);
    container.read(owner.notifier).state = 'bob';
    expect(container.read(reviewSessionProvider), isNull);
  });
}
