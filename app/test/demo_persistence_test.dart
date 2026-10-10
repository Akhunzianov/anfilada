import 'package:anfilada/core/api_client_stub.dart';
import 'package:anfilada/core/models.dart';
import 'package:anfilada/core/outbox.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('restart keeps name, visit rewards and idempotency', () async {
    final preferences = await SharedPreferences.getInstance();
    final api = StubApiClient(
      content: fixtureContent(),
      preferences: preferences,
    );
    await api.updateDisplayName('Nina');
    final event = OutboxEvent(
      hallSlug: 'demo.hall.1',
      mode: VisitMode.virtual,
      occurredAt: DateTime.utc(2026),
      idempotencyKey: 'visit-one',
    );
    await api.syncVisits([event]);
    final reopened = StubApiClient(
      content: fixtureContent(),
      preferences: preferences,
    );
    await reopened.syncVisits([event]);
    final profile = await reopened.getProfile();
    expect(profile.displayName, 'Nina');
    expect(profile.hallsVisited, 1);
    expect(profile.xp, 15);
    expect(profile.coins, 3);
  });

  test('offline outbox reopens with same event key and answer', () async {
    final preferences = await SharedPreferences.getInstance();
    final api = StubApiClient(content: fixtureContent(), isOffline: () => true);
    final outbox = Outbox(api, preferences: preferences, owner: 'demo');
    final event = outbox.record(
      hallSlug: 'demo.hall.1',
      mode: VisitMode.physical,
      answer: '3',
    );
    await outbox.flush();
    final reopened = Outbox(api, preferences: preferences, owner: 'demo');
    expect(reopened.pending.single.idempotencyKey, event.idempotencyKey);
    expect(reopened.pending.single.answer, '3');
    expect(
      Outbox(api, preferences: preferences, owner: 'other').pending,
      isEmpty,
    );
  });

  test('restart retains solved quests, wardrobe and equipped skin', () async {
    final preferences = await SharedPreferences.getInstance();
    final api = StubApiClient(
      content: fixtureContent(),
      preferences: preferences,
    );
    await api.syncVisits([
      OutboxEvent(
        hallSlug: 'demo.hall.1',
        mode: VisitMode.physical,
        answer: '3',
        occurredAt: DateTime.utc(2026),
        idempotencyKey: 'physical',
      ),
      OutboxEvent(
        kind: OutboxKind.quest,
        questId: 'find-the-crab',
        answerIndex: 0,
        hallSlug: 'demo.hall.1',
        mode: VisitMode.physical,
        occurredAt: DateTime.utc(2026),
        idempotencyKey: 'quest',
      ),
    ]);
    await api.buyItem('vasily.bow', idempotencyKey: 'purchase');
    await api.equipItem('vasily.bow');
    final reopened = StubApiClient(
      content: fixtureContent(),
      preferences: preferences,
    );
    expect(await reopened.getSolvedQuestIds(), {'find-the-crab'});
    expect((await reopened.getProfile()).xp, 75);
    expect((await reopened.getProfile()).coins, 5);
    expect((await reopened.getShop()).equipped, 'vasily.bow');
    expect((await reopened.getShop()).items.first.owned, isTrue);
    await reopened.buyItem('vasily.bow', idempotencyKey: 'purchase');
    expect((await reopened.getProfile()).coins, 5);
  });
}
