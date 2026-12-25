import 'dart:math';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'bundled_content.dart';
import 'models.dart';
import 'adventure_api.dart';
import '../features/expeditions/game_model.dart';

/// Local demo client; production builds provide preferences to persist its state.
///
/// Every feature must render correctly against this. The graded demo has to work on a
/// laptop with no server, so this is not a convenience — it is a requirement.
///
/// It stands in for the server, so it follows the server's rules: physical check-ins
/// need the right answer, and XP is decided here, never by the caller.
class StubApiClient implements ApiClient, AdventureGameApi {
  StubApiClient({
    required BundledContent content,
    String Function()? locale,
    this.latency = Duration.zero,
    bool Function()? isOffline,
    this.preferences,
    this.storageKey = 'anfilada.demo',
  })  : _content = content,
        _locale = locale ?? _russian,
        _isOffline = isOffline ?? _alwaysOnline {
    final saved = preferences?.getString(storageKey);
    if (saved == null) return;
    final data = jsonDecode(saved) as Map<String, Object?>;
    _adventureEvents.addAll((data['adventure_events'] as List<Object?>? ?? [])
        .cast<Map<String, Object?>>());
    _activeDayRewards.addAll(
        (data['active_day_rewards'] as List<Object?>? ?? []).cast<int>());
    _adventureKeys.addAll(
        (data['adventure_keys'] as Map<String, Object?>? ?? {})
            .cast<String, String>());
    _visitProofs.addAll((data['visit_proofs'] as List<Object?>? ?? [])
        .cast<Map<String, Object?>>());
    _displayName = data['name'] as String;
    _xp = data['xp'] as int;
    _coins = data['coins'] as int;
    _equipped = data['equipped'] as String;
    _owned.addAll((data['owned'] as List<Object?>).cast<String>());
    _purchaseKeys.addAll((data['purchases'] as List<Object?>).cast<String>());
    _solvedQuests.addAll((data['quests'] as List<Object?>).cast<String>());
    _processed.addAll(
        (data['processed'] as Map<String, Object?>).cast<String, bool>());
    for (final entry in (data['visits'] as Map<String, Object?>).entries) {
      _visits[entry.key] = VisitMode.values.byName(entry.value as String);
    }
  }

  final SharedPreferences? preferences;
  final String storageKey;
  Future<void> _writes = Future.value();

  Future<void> _save() {
    final snapshot = jsonEncode({
      'adventure_events': _adventureEvents,
      'visit_proofs': _visitProofs,
      'active_day_rewards': _activeDayRewards.toList(),
      'adventure_keys': _adventureKeys,
      'name': _displayName,
      'xp': _xp,
      'coins': _coins,
      'equipped': _equipped,
      'owned': _owned.toList(),
      'purchases': _purchaseKeys.toList(),
      'quests': _solvedQuests.toList(),
      'processed': _processed,
      'visits': _visits.map((key, value) => MapEntry(key, value.name)),
    });
    final store = preferences;
    return _writes = _writes.catchError((Object _) {}).then((_) async {
      if (store != null && !await store.setString(storageKey, snapshot)) {
        throw const ApiException('storage_failed');
      }
      // Returning to local play after switching accounts can add new proofs.
      // The next guest connection must include these too.
      if (store == null || !storageKey.startsWith('anfilada.guest')) return;
      final slot = storageKey.substring('anfilada.'.length);
      final bound = store.getString('anfilada.slotPlayer.$slot');
      if (bound != null &&
          store.containsKey('anfilada.replayed.$bound') &&
          !await store.remove('anfilada.replayed.$bound')) {
        throw const ApiException('storage_failed');
      }
    });
  }

  /// The same courses the backend would serve, read from the app's content bundle.
  final BundledContent _content;
  final String Function() _locale;
  final Duration latency;

  /// Stands in for losing signal. Only [syncVisits] honours it: course content and the
  /// check-in question come from the copy downloaded before the visit, not the network.
  final bool Function() _isOffline;

  static String _russian() => 'ru';
  static bool _alwaysOnline() => false;

  final List<Map<String, Object?>> _adventureEvents = [];
  final Set<int> _activeDayRewards = {};
  final Map<String, String> _adventureKeys = {};
  @override
  Future<Map<String, Object?>> getAdventureState() async => {
        'events': [..._adventureEvents],
        'active_day_rewards': _activeDayRewards.toList()..sort(),
        'xp': _xp,
        'coins': _coins
      };
  @override
  Future<Map<String, Object?>> syncAdventureEvents(
      List<Map<String, Object?>> events) async {
    if (_isOffline()) throw const ApiException('offline');
    final catalogue = AdventureCatalogue(_content.expeditionDocument);
    final results = <Map<String, Object?>>[];
    for (final event in events) {
      final key = event['idempotency_key']! as String;
      final fingerprint =
          '${event['task_id']}:${event['occurred_at']}:${event['answers']}';
      final valid = validateAdventureEvent(catalogue, event, DateTime.now()) &&
          ((catalogue.task(event['task_id']! as String)?['requires']
                      as List<Object?>?) ??
                  [])
              .every((id) =>
                  _adventureEvents.any((old) => old['task_id'] == id)) &&
          (_adventureKeys[key] == null || _adventureKeys[key] == fingerprint);
      if (valid && !_adventureKeys.containsKey(key)) {
        _adventureKeys[key] = fingerprint;
        final before =
            gameTotals(catalogue, _adventureEvents, includeMilestones: false);
        if (!_adventureEvents
            .any((old) => activityKey(old) == activityKey(event))) {
          _adventureEvents.add({...event});
        }
        final after =
            gameTotals(catalogue, _adventureEvents, includeMilestones: false);
        _xp += after.xp - before.xp;
        _coins += after.coins - before.coins;
      }
      results.add(
          {'idempotency_key': event['idempotency_key'], 'accepted': valid});
    }
    final days = _adventureEvents.map(eventDay).toSet().length;
    for (final milestone in catalogue.activeDayMilestones) {
      final requiredDays = milestone['days']! as int;
      if (days >= requiredDays && _activeDayRewards.add(requiredDays)) {
        _xp += milestone['xp']! as int;
        _coins += milestone['coins']! as int;
      }
    }
    await _save();
    return {'results': results, ...await getAdventureState()};
  }

  final Random _random = Random();

  /// Hall slug to the mode it was visited in.
  final Map<String, VisitMode> _visits = {};

  /// Every idempotency key already processed, with the result that was returned, so a
  /// replayed event gets the same answer and is never awarded twice.
  final Map<String, bool> _processed = {};

  int _xp = 0;
  int _coins = 0;

  final List<Map<String, Object?>> _visitProofs = [];
  final Set<String> _solvedQuests = {};

  // Mirrors QUEST_SOLVED in backend/src/anfilada/services/ledger.py.
  static const int _questXp = 25;
  static const int _questCoins = 5;

  /// Empty until the user introduces themselves: the stub stands for a fresh install.
  String _displayName = '';

  Map<String, int> get _catalogue => {
        for (final item
            in AdventureCatalogue(_content.expeditionDocument).items)
          item['slug']! as String: item['price']! as int,
      };
  static const String _defaultSkin = 'vasily.default';
  final Set<String> _owned = {};
  final Set<String> _purchaseKeys = {};
  String _equipped = _defaultSkin;

  // Mirrors backend/src/anfilada/services/ledger.py.
  static const int _physicalXp = 50;
  static const int _physicalCoins = 10;
  static const int _virtualXp = 15;
  static const int _virtualCoins = 3;

  List<Course> get _courses => [
        for (final slug in _content.courseSlugs)
          if (_content.course(slug, _locale(), _visits.keys.toSet())
              case final course?)
            course,
      ];

  Future<T> _delayed<T>(T value) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return value;
  }

  @override
  Future<List<Course>> listCourses({String? place}) => _delayed([
        for (final course in _courses)
          if (place == null || course.place == place) course,
      ]);

  @override
  Future<Course> getCourse(String slug) async {
    final course = _content.course(slug, _locale(), _visits.keys.toSet());
    if (course == null) throw const ApiException('not_found', 404);
    return _delayed(course);
  }

  /// One of the hall's questions at random, as the server does, so a repeat visitor is
  /// not asked the same thing twice.
  @override
  Future<String> getCheckinQuestion(String hallSlug) async {
    final prompts = _content.checkinPrompts(hallSlug, _locale());
    if (prompts.isEmpty) throw const ApiException('not_found', 404);
    return _delayed(prompts[_random.nextInt(prompts.length)]);
  }

  @override
  Future<Profile> getProfile() => _delayed(
        Profile(
          displayName: _displayName,
          xp: _xp,
          coins: _coins,
          hallsVisited: _visits.length,
          equippedSkin: _equipped,
        ),
      );

  @override
  Future<Profile> updateDisplayName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 64) {
      throw const ApiException('validation_error', 422);
    }
    _displayName = trimmed;
    await _save();
    return getProfile();
  }

  @override
  Future<Map<String, bool>> syncVisits(List<OutboxEvent> events) async {
    if (_isOffline()) throw const ApiException('offline');
    final results = <String, bool>{};
    for (final e in events) {
      if (!_processed.containsKey(e.idempotencyKey)) {
        final accepted = _apply(e);
        _processed[e.idempotencyKey] = accepted;
        if (accepted && storageKey != 'anfilada.demo') {
          _visitProofs.add(e.toJson());
        }
      }
      results[e.idempotencyKey] = _processed[e.idempotencyKey]!;
    }
    await _save();
    return _delayed(results);
  }

  @override
  Future<Set<String>> getSolvedQuestIds() async => _delayed({..._solvedQuests});

  // Battles are between two people, so they need the real server; the demo client
  // says so and the battle screens explain how to start one.
  static const ApiException _needsServer = ApiException('server_required');

  @override
  Future<BattleState> createBattle(String courseSlug, BattleMode mode,
          {String variant = 'classic'}) =>
      Future.error(_needsServer);

  @override
  Future<BattleState> joinBattle(String code) => Future.error(_needsServer);

  @override
  Future<BattleState> cancelBattle(String code) => Future.error(_needsServer);

  @override
  Future<BattleState> getBattle(String code) => Future.error(_needsServer);

  @override
  Future<List<BattleState>> myBattles() async => const [];

  @override
  Future<BattleState> answerBattle(
    String code, {
    required int roundIndex,
    required int value,
    required String idempotencyKey,
  }) =>
      Future.error(_needsServer);

  @override
  Uri? liveBattleUri(String code) => null;

  bool _apply(OutboxEvent e) => switch (e.kind) {
        OutboxKind.checkin => _checkIn(e),
        OutboxKind.quest => _solveQuest(e),
      };

  bool _solveQuest(OutboxEvent e) {
    final quest = _content.quest(e.questId ?? '', _locale());
    if (quest == null || e.answerIndex != quest.answerIndex) return false;
    if (_solvedQuests.add(quest.id)) {
      _xp += _questXp;
      _coins += _questCoins;
    }
    return true;
  }

  bool _checkIn(OutboxEvent e) {
    if (e.mode == VisitMode.physical) {
      final answer = BundledContent.normaliseAnswer(e.answer ?? '');
      if (!_content.checkinAnswers(e.hallSlug).contains(answer)) return false;
    }
    if (_visits.containsKey(e.hallSlug)) return true;
    _visits[e.hallSlug] = e.mode;
    if (e.mode == VisitMode.physical) {
      _xp += _physicalXp;
      _coins += _physicalCoins;
    } else {
      _xp += _virtualXp;
      _coins += _virtualCoins;
    }
    return true;
  }

  @override
  Future<List<ReviewCard>> getExercises(String courseSlug) =>
      _delayed(_content.exercises(courseSlug, _locale()));

  ShopState get _shop => ShopState(
        items: [
          for (final entry in _catalogue.entries)
            ShopItem(
              slug: entry.key,
              price: entry.value,
              owned: _owned.contains(entry.key),
            ),
        ],
        equipped: _equipped,
        coins: _coins,
      );

  @override
  Future<ShopState> getShop() => _delayed(_shop);

  @override
  Future<ShopState> buyItem(String item,
      {required String idempotencyKey}) async {
    final price = _catalogue[item];
    if (price == null) throw const ApiException('not_found', 404);
    if (_purchaseKeys.contains(idempotencyKey)) return _delayed(_shop);
    if (_owned.contains(item)) throw const ApiException('conflict', 409);
    final requiredLevel = AdventureCatalogue(_content.expeditionDocument)
            .items
            .where((entry) => entry['slug'] == item)
            .firstOrNull?['level'] as int? ??
        1;
    if (_xp ~/ 100 + 1 < requiredLevel) {
      throw const ApiException('level_required', 409);
    }
    if (_coins < price) throw const ApiException('insufficient_coins', 409);
    _purchaseKeys.add(idempotencyKey);
    _owned.add(item);
    _coins -= price;
    await _save();
    return _delayed(_shop);
  }

  @override
  Future<ShopState> equipItem(String item) async {
    if (item != _defaultSkin && !_owned.contains(item)) {
      throw const ApiException('item_not_owned', 409);
    }
    _equipped = item;
    await _save();
    return _delayed(_shop);
  }
}
