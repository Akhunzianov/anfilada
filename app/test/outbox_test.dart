import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/core/api_client.dart';
import 'package:anfilada/core/models.dart';
import 'package:anfilada/core/outbox.dart';

/// A client that always fails, standing in for "user is inside the Hermitage".
class _OfflineClient implements ApiClient {
  int syncAttempts = 0;

  @override
  Future<Map<String, bool>> syncVisits(List<OutboxEvent> events) async {
    syncAttempts++;
    throw const ApiException('offline');
  }

  @override
  Future<List<Course>> listCourses({String? place}) async => const [];
  @override
  Future<Course> getCourse(String slug) async => throw UnimplementedError();
  @override
  Future<String> getCheckinQuestion(String hallSlug) async => '';
  @override
  Future<Profile> getProfile() async => throw UnimplementedError();
  @override
  Future<Profile> updateDisplayName(String name) async =>
      throw UnimplementedError();
  @override
  Future<List<ReviewCard>> getExercises(String courseSlug) async =>
      throw UnimplementedError();
  @override
  Future<Set<String>> getSolvedQuestIds() async => const {};
  @override
  Future<BattleState> createBattle(String courseSlug, BattleMode mode,
          {String variant = 'classic'}) =>
      throw UnimplementedError();
  @override
  Future<BattleState> joinBattle(String code) => throw UnimplementedError();
  @override
  Future<BattleState> getBattle(String code) => throw UnimplementedError();
  @override
  Future<BattleState> cancelBattle(String code) => throw UnimplementedError();
  @override
  Future<List<BattleState>> myBattles() async => const [];
  @override
  Future<BattleState> answerBattle(String code,
          {required int roundIndex,
          required int value,
          required String idempotencyKey}) =>
      throw UnimplementedError();
  @override
  Uri? liveBattleUri(String code) => null;
  @override
  Future<ShopState> getShop() async => throw UnimplementedError();
  @override
  Future<ShopState> buyItem(String item,
          {required String idempotencyKey}) async =>
      throw UnimplementedError();
  @override
  Future<ShopState> equipItem(String item) async => throw UnimplementedError();
}

class _AcceptingClient implements ApiClient {
  final List<OutboxEvent> received = [];
  final List<int> batchSizes = [];

  @override
  Future<Map<String, bool>> syncVisits(List<OutboxEvent> events) async {
    batchSizes.add(events.length);
    received.addAll(events);
    return {for (final e in events) e.idempotencyKey: true};
  }

  @override
  Future<List<Course>> listCourses({String? place}) async => const [];
  @override
  Future<Course> getCourse(String slug) async => throw UnimplementedError();
  @override
  Future<String> getCheckinQuestion(String hallSlug) async => '';
  @override
  Future<Profile> getProfile() async => throw UnimplementedError();
  @override
  Future<Profile> updateDisplayName(String name) async =>
      throw UnimplementedError();
  @override
  Future<List<ReviewCard>> getExercises(String courseSlug) async =>
      throw UnimplementedError();
  @override
  Future<Set<String>> getSolvedQuestIds() async => const {};
  @override
  Future<BattleState> createBattle(String courseSlug, BattleMode mode,
          {String variant = 'classic'}) =>
      throw UnimplementedError();
  @override
  Future<BattleState> joinBattle(String code) => throw UnimplementedError();
  @override
  Future<BattleState> getBattle(String code) => throw UnimplementedError();
  @override
  Future<BattleState> cancelBattle(String code) => throw UnimplementedError();
  @override
  Future<List<BattleState>> myBattles() async => const [];
  @override
  Future<BattleState> answerBattle(String code,
          {required int roundIndex,
          required int value,
          required String idempotencyKey}) =>
      throw UnimplementedError();
  @override
  Uri? liveBattleUri(String code) => null;
  @override
  Future<ShopState> getShop() async => throw UnimplementedError();
  @override
  Future<ShopState> buyItem(String item,
          {required String idempotencyKey}) async =>
      throw UnimplementedError();
  @override
  Future<ShopState> equipItem(String item) async => throw UnimplementedError();
}

/// Answers every event with "rejected", like the server does for a wrong answer.
class _RejectingClient implements ApiClient {
  @override
  Future<Map<String, bool>> syncVisits(List<OutboxEvent> events) async =>
      {for (final e in events) e.idempotencyKey: false};

  @override
  Future<List<Course>> listCourses({String? place}) async => const [];
  @override
  Future<Course> getCourse(String slug) async => throw UnimplementedError();
  @override
  Future<String> getCheckinQuestion(String hallSlug) async => '';
  @override
  Future<Profile> getProfile() async => throw UnimplementedError();
  @override
  Future<Profile> updateDisplayName(String name) async =>
      throw UnimplementedError();
  @override
  Future<List<ReviewCard>> getExercises(String courseSlug) async =>
      throw UnimplementedError();
  @override
  Future<Set<String>> getSolvedQuestIds() async => const {};
  @override
  Future<BattleState> createBattle(String courseSlug, BattleMode mode,
          {String variant = 'classic'}) =>
      throw UnimplementedError();
  @override
  Future<BattleState> joinBattle(String code) => throw UnimplementedError();
  @override
  Future<BattleState> getBattle(String code) => throw UnimplementedError();
  @override
  Future<BattleState> cancelBattle(String code) => throw UnimplementedError();
  @override
  Future<List<BattleState>> myBattles() async => const [];
  @override
  Future<BattleState> answerBattle(String code,
          {required int roundIndex,
          required int value,
          required String idempotencyKey}) =>
      throw UnimplementedError();
  @override
  Uri? liveBattleUri(String code) => null;
  @override
  Future<ShopState> getShop() async => throw UnimplementedError();
  @override
  Future<ShopState> buyItem(String item,
          {required String idempotencyKey}) async =>
      throw UnimplementedError();
  @override
  Future<ShopState> equipItem(String item) async => throw UnimplementedError();
}

void main() {
  test('large queues are submitted in server-sized batches', () async {
    final api = _AcceptingClient();
    final outbox = Outbox(api);
    for (var i = 0; i < 451; i++) {
      outbox.record(hallSlug: 'hall-$i', mode: VisitMode.virtual);
    }
    final result = await outbox.flush();
    expect(result.accepted, 451);
    expect(outbox.pending, isEmpty);
    expect(api.received.length, 451);
    expect(api.batchSizes, [200, 200, 51]);
  });
  test('recording never throws and queues locally when offline', () {
    final outbox = Outbox(_OfflineClient());
    outbox.record(hallSlug: 'h1', mode: VisitMode.virtual);
    expect(outbox.pending, hasLength(1));
  });

  test('a failed flush keeps events queued for a later retry', () async {
    final client = _OfflineClient();
    final outbox = Outbox(client);
    outbox.record(hallSlug: 'h1', mode: VisitMode.virtual);

    final result = await outbox.flush();

    expect(result.accepted, 0);
    expect(client.syncAttempts, 1);
    expect(outbox.pending, hasLength(1),
        reason: 'a lost action would lose user progress');
  });

  test('a successful flush drains the queue', () async {
    final outbox = Outbox(_AcceptingClient());
    outbox.record(hallSlug: 'h1', mode: VisitMode.virtual);
    outbox.record(hallSlug: 'h2', mode: VisitMode.physical, answer: '3');

    expect((await outbox.flush()).accepted, 2);
    expect(outbox.pending, isEmpty);
  });

  test('a rejected event is dropped and reported, not retried forever',
      () async {
    final outbox = Outbox(_RejectingClient());
    final wrong =
        outbox.record(hallSlug: 'h1', mode: VisitMode.physical, answer: 'x');

    final result = await outbox.flush();

    expect(result.accepted, 0);
    expect(result.rejected, [wrong]);
    expect(outbox.pending, isEmpty);
  });

  test('flushing twice does not resend accepted events', () async {
    final client = _AcceptingClient();
    final outbox = Outbox(client);
    outbox.record(hallSlug: 'h1', mode: VisitMode.virtual);

    await outbox.flush();
    await outbox.flush();

    expect(client.received, hasLength(1));
  });

  test('each event gets a distinct v4 idempotency key', () {
    final keys = {for (var i = 0; i < 100; i++) Outbox.newIdempotencyKey()};
    expect(keys, hasLength(100));
    expect(keys.every((k) => k.length == 36), isTrue);
    expect(keys.every((k) => k[14] == '4'), isTrue);
  });
}
