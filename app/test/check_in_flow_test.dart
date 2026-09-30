import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/core/api_client.dart';
import 'package:anfilada/core/api_client_stub.dart';
import 'package:anfilada/core/models.dart';
import 'package:anfilada/core/providers.dart';

import 'fixtures.dart';

OutboxEvent _event(String key, VisitMode mode, {String? answer}) => OutboxEvent(
      hallSlug: 'demo.hall.1',
      mode: mode,
      occurredAt: DateTime(2026),
      idempotencyKey: key,
      answer: answer,
    );

Future<Course> _course(ProviderContainer container) async {
  await container.read(courseProvider('demo.course').future);
  return container.read(courseViewProvider('demo.course')).requireValue;
}

void main() {
  group('stub server rules', () {
    test('a physical check-in with the wrong answer is rejected', () async {
      final api = StubApiClient(content: fixtureContent());
      final results = await api
          .syncVisits([_event('k1', VisitMode.physical, answer: 'seven')]);
      expect(results['k1'], isFalse);
      expect((await api.getProfile()).xp, 0);
    });

    test('a physical visit is worth more than a virtual one', () async {
      final physical = StubApiClient(content: fixtureContent());
      await physical
          .syncVisits([_event('k1', VisitMode.physical, answer: ' 3 ')]);
      final virtual = StubApiClient(content: fixtureContent());
      await virtual.syncVisits([_event('k1', VisitMode.virtual)]);

      expect((await physical.getProfile()).xp,
          greaterThan((await virtual.getProfile()).xp));
    });

    test('replaying the same event awards XP once', () async {
      final api = StubApiClient(content: fixtureContent());
      final event = _event('k1', VisitMode.virtual);
      await api.syncVisits([event]);
      final xpAfterFirst = (await api.getProfile()).xp;

      await api.syncVisits([event]);

      expect((await api.getProfile()).xp, xpAfterFirst);
    });

    test('sync fails while offline', () {
      final api =
          StubApiClient(content: fixtureContent(), isOffline: () => true);
      expect(api.syncVisits([_event('k1', VisitMode.virtual)]),
          throwsA(isA<ApiException>()));
    });
  });

  group('check-in flow', () {
    test('online: a wrong answer is rejected and the hall stays unvisited',
        () async {
      final container = ProviderContainer(overrides: fixtureOverrides);
      addTearDown(container.dispose);

      final outcome = await container.read(checkInProvider)(
          'demo.hall.1', VisitMode.physical,
          answer: 'seven');

      expect(outcome, CheckInOutcome.rejected);
      expect(container.read(pendingVisitsProvider), isEmpty);
      expect((await _course(container)).visitedCount, 0);
    });

    test('offline: the hall shows visited at once and syncs on reconnect',
        () async {
      final container = ProviderContainer(overrides: fixtureOverrides);
      addTearDown(container.dispose);
      await container.read(setDemoOfflineProvider)(true);

      final outcome = await container.read(checkInProvider)(
          'demo.hall.1', VisitMode.virtual);

      expect(outcome, CheckInOutcome.pending);
      expect(container.read(pendingHallSlugsProvider), {'demo.hall.1'});
      expect((await _course(container)).visitedCount, 1);
      expect((await container.read(profileProvider.future)).xp, 0,
          reason: 'XP is only awarded by the server, after sync');

      final result = await container.read(setDemoOfflineProvider)(false);

      expect(result.accepted, 1);
      expect(container.read(pendingVisitsProvider), isEmpty);
      expect((await _course(container)).visitedCount, 1);
      expect((await container.read(profileProvider.future)).xp, 15);
    });
  });
}
