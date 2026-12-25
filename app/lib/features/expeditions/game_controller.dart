import 'dart:convert';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/adventure_api.dart';
import '../../core/api_client_stub.dart';
import '../../core/outbox.dart';
import '../../core/progress_sync.dart';
import '../../core/providers.dart';
import 'game_model.dart';

final adventureCatalogueProvider = Provider((ref) =>
    AdventureCatalogue(ref.watch(bundledContentProvider).expeditionDocument));

class AdventureGameState {
  const AdventureGameState(
      {this.events = const [],
      this.pending = const [],
      this.xp = 0,
      this.coins = 0,
      this.activeDayRewards = const {},
      this.syncing = false,
      this.failed = false});
  final List<Map<String, Object?>> events, pending;
  final int xp, coins;
  final Set<int> activeDayRewards;
  final bool syncing, failed;
}

final adventureGameProvider =
    NotifierProvider<AdventureGameController, AdventureGameState>(
        AdventureGameController.new);

class AdventureGameController extends Notifier<AdventureGameState> {
  Future<void> writes = Future.value();
  bool alive = false, syncBusy = false;
  int generation = 0;
  late String owner;
  ({
    String taskId,
    int xp,
    int coins,
    Set<String> badges,
    Set<String> challenges,
    Set<String> discoveries,
    Set<String> collections
  })? lastReceipt;
  @override
  AdventureGameState build() {
    owner = ref.watch(progressOwnerProvider);
    generation++;
    alive = true;
    lastReceipt = null;
    ref.onDispose(() => alive = false);
    final saved = ref
        .watch(preferencesProvider)
        ?.getString('anfilada.adventure.game.$owner');
    if (saved == null) return const AdventureGameState();
    final json = jsonDecode(saved) as Map<String, Object?>;
    return AdventureGameState(
        events: (json['events']! as List<Object?>).cast<Map<String, Object?>>(),
        pending:
            (json['pending']! as List<Object?>).cast<Map<String, Object?>>(),
        activeDayRewards: (json['active_day_rewards'] as List<Object?>? ?? [])
            .cast<int>()
            .toSet(),
        xp: json['xp']! as int,
        coins: json['coins']! as int);
  }

  bool valid(String account, int epoch) =>
      alive && owner == account && generation == epoch;
  Future<void> persist(
      AdventureGameState next, String account, int epoch) async {
    final prefs = ref.read(preferencesProvider);
    if (prefs != null &&
        !await prefs.setString(
            'anfilada.adventure.game.$account',
            jsonEncode({
              'events': next.events,
              'pending': next.pending,
              'active_day_rewards': next.activeDayRewards.toList(),
              'xp': next.xp,
              'coins': next.coins
            }))) {
      throw StateError('Could not save activity');
    }
    if (valid(account, epoch)) state = next;
  }

  Future<void> record(String taskId, List<int> answers) {
    final account = owner, epoch = generation;
    final saved = writes = writes.catchError((Object _) {}).then((_) async {
      if (!valid(account, epoch)) return;
      final event = <String, Object?>{
        'idempotency_key': Outbox.newIdempotencyKey(),
        'task_id': taskId,
        'answers': answers,
        'occurred_at': DateTime.now().toUtc().toIso8601String()
      };
      if (!validateAdventureEvent(
          ref.read(adventureCatalogueProvider), event, DateTime.now())) {
        throw ArgumentError('Invalid adventure outcome');
      }
      final task = ref.read(adventureCatalogueProvider).task(taskId)!;
      final completed = state.events.map((event) => event['task_id']).toSet();
      if (!(task['requires'] as List<Object?>? ?? [])
          .every(completed.contains)) {
        throw StateError('Missing case clues');
      }
      if (state.events.any((old) => activityKey(old) == activityKey(event))) {
        lastReceipt = (
          taskId: taskId,
          xp: 0,
          coins: 0,
          badges: <String>{},
          challenges: <String>{},
          discoveries: <String>{},
          collections: <String>{}
        );
        return;
      }
      final catalogue = ref.read(adventureCatalogueProvider);
      final before = gameTotals(catalogue, state.events),
          after = gameTotals(catalogue, [...state.events, event]);
      lastReceipt = (
        taskId: taskId,
        xp: after.xp - before.xp,
        coins: after.coins - before.coins,
        badges: AdventureStatus(catalogue, [...state.events, event])
            .badges
            .difference(AdventureStatus(catalogue, state.events).badges),
        discoveries: catalogue.collected({
          ...state.events.map((event) => event['task_id']! as String),
          taskId
        }).difference(catalogue.collected(
            state.events.map((event) => event['task_id']! as String).toSet())),
        collections: catalogue
            .completeCollections(catalogue.collected({
              ...state.events.map((event) => event['task_id']! as String),
              taskId
            }))
            .difference(catalogue.completeCollections(catalogue.collected(state
                .events
                .map((event) => event['task_id']! as String)
                .toSet()))),
        challenges: after.claims
            .difference(before.claims)
            .map((claim) => claim.split(':').first)
            .toSet()
      );
      await persist(
          AdventureGameState(
              events: [...state.events, event],
              activeDayRewards: state.activeDayRewards,
              pending: [...state.pending, event],
              xp: state.xp,
              coins: state.coins),
          account,
          epoch);
    });
    return saved.then((_) async {
      if (valid(account, epoch) &&
          ref.read(apiClientProvider) is StubApiClient) {
        await sync();
      }
    });
  }

  Future<void> cacheWallet(int coins) {
    final account = owner, epoch = generation;
    return writes = writes.catchError((Object _) {}).then((_) async {
      if (!valid(account, epoch)) return;
      await persist(
          AdventureGameState(
              events: state.events,
              activeDayRewards: state.activeDayRewards,
              pending: state.pending,
              xp: state.xp,
              coins: coins,
              syncing: state.syncing,
              failed: state.failed),
          account,
          epoch);
    });
  }

  // A rejected answer is a completed exchange. Only an interrupted exchange
  // needs a connectivity retry.
  Future<bool> sync() async {
    if (syncBusy || !alive) return false;
    final api = ref.read(apiClientProvider);
    if (api is! AdventureGameApi) return false;
    final gameApi = api as AdventureGameApi;
    syncBusy = true;
    final account = owner, epoch = generation, previous = state;
    state = AdventureGameState(
        events: previous.events,
        activeDayRewards: previous.activeDayRewards,
        pending: previous.pending,
        xp: previous.xp,
        coins: previous.coins,
        syncing: true);
    try {
      final batches = previous.pending.isEmpty
          ? <List<Map<String, Object?>>>[[]]
          : [
              for (var i = 0; i < previous.pending.length; i += 100)
                previous.pending
                    .sublist(i, min(i + 100, previous.pending.length))
            ];
      for (final batch in batches) {
        if (!valid(account, epoch)) return false;
        final response = batch.isEmpty
            ? await gameApi.getAdventureState()
            : await gameApi.syncAdventureEvents(batch);
        if (!valid(account, epoch)) return false;
        await (writes = writes.catchError((Object _) {}).then((_) async {
          if (!valid(account, epoch)) return;
          final results = (response['results'] as List<Object?>? ?? [])
              .cast<Map<String, Object?>>();
          final accepted = {
            for (final result in (response['results'] as List<Object?>? ?? [])
                .cast<Map<String, Object?>>())
              if (result['accepted'] is bool) result['idempotency_key']
          };
          final rejectedKeys = {
            for (final result in results)
              if (result['accepted'] == false) result['idempotency_key']
          };
          final prefs = ref.read(preferencesProvider);
          final rejectedStorage = 'anfilada.adventure.rejected.$account';
          final oldRejected =
              (jsonDecode(prefs?.getString(rejectedStorage) ?? '[]')
                      as List<Object?>)
                  .cast<Map<String, Object?>>();
          final rejected = {
            for (final event in oldRejected) event['idempotency_key']: event,
            for (final event in state.pending)
              if (rejectedKeys.contains(event['idempotency_key']))
                event['idempotency_key']: event
          };
          if (prefs != null &&
              !await prefs.setString(
                  rejectedStorage, jsonEncode(rejected.values.toList()))) {
            throw StateError('Could not save rejected events');
          }
          final pending = state.pending
              .where((event) => !accepted.contains(event['idempotency_key']))
              .toList();
          final merged = <String, Map<String, Object?>>{};
          // A guest may have played before the server's 31-day reward window.
          // Keep the local completion even when no server reward was issued.
          final localOnly = (jsonDecode(
                  prefs?.getString('anfilada.guest.unsynced.$account') ??
                      '[]') as List<Object?>)
              .cast<Map<String, Object?>>();
          for (final event in [
            ...localOnly.where((e) => e.containsKey('task_id')),
            ...(response['events']! as List<Object?>)
                .cast<Map<String, Object?>>(),
            ...pending
          ]) {
            merged[activityKey(event)] = event;
          }
          await persist(
              AdventureGameState(
                  events: merged.values.toList(),
                  activeDayRewards:
                      (response['active_day_rewards']! as List<Object?>)
                          .cast<int>()
                          .toSet(),
                  pending: pending,
                  failed: pending.isNotEmpty || rejected.isNotEmpty,
                  xp: response['xp']! as int,
                  coins: response['coins']! as int),
              account,
              epoch);
        }));
      }
      if (valid(account, epoch)) ref.invalidate(profileProvider);
      return valid(account, epoch);
    } catch (_) {
      if (valid(account, epoch)) {
        state = AdventureGameState(
            events: state.events,
            activeDayRewards: state.activeDayRewards,
            pending: state.pending,
            xp: state.xp,
            coins: state.coins,
            failed: true);
      }
      return false;
    } finally {
      syncBusy = false;
    }
  }
}

final adventureStatusProvider = Provider((ref) => AdventureStatus(
    ref.watch(adventureCatalogueProvider),
    ref.watch(adventureGameProvider).events));
final activityCalendarProvider = Provider((ref) {
  final game = ref.watch(adventureGameProvider);
  return ActivityCalendarStatus(
      events: game.events,
      pending: game.pending,
      rewardedDays: game.activeDayRewards);
});
final adventureProfileSyncProvider = FutureProvider.autoDispose((ref) async {
  ref.watch(progressOwnerProvider);
  var active = true;
  ref.onDispose(() => active = false);
  await Future<void>.value();
  if (active) await ref.read(adventureGameProvider.notifier).sync();
});
