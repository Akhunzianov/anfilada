import 'api_client.dart';
import 'models.dart';

/// In-memory client used by widget tests and by demo builds with no backend running.
///
/// Every feature must render correctly against this. The graded demo has to work on a
/// laptop with no server, so this is not a convenience — it is a requirement.
///
/// It stands in for the server, so it follows the server's rules: physical check-ins
/// need the right answer, and XP is decided here, never by the caller.
class StubApiClient implements ApiClient {
  StubApiClient({this.latency = Duration.zero, bool Function()? isOffline})
      : _isOffline = isOffline ?? _alwaysOnline;

  final Duration latency;

  /// Stands in for losing signal. Only [syncVisits] honours it: course content and the
  /// check-in question come from the copy downloaded before the visit, not the network.
  final bool Function() _isOffline;

  static bool _alwaysOnline() => false;

  /// Hall slug to the mode it was visited in.
  final Map<String, VisitMode> _visits = {};

  /// Every idempotency key already processed, with the result that was returned, so a
  /// replayed event gets the same answer and is never awarded twice.
  final Map<String, bool> _processed = {};

  int _xp = 0;
  int _coins = 0;

  // Mirrors backend/src/anfilada/services/shop.py.
  static const Map<String, int> _catalogue = {
    'vasily.bow': 10,
    'vasily.top_hat': 20,
    'vasily.crown': 40,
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

  static const String _checkinAnswer = '3';

  // Three halls, one per check-in in the demo script: virtual, physical, offline.
  static final List<Hall> _halls = [
    const Hall(
      slug: 'demo.hall.1',
      number: '254',
      position: 1,
      title: 'Demo hall one',
      blurb: 'Stub content for offline demos. Not real museum material.',
      visited: false,
      sourceUrl: 'https://www.hermitagemuseum.org/',
    ),
    const Hall(
      slug: 'demo.hall.2',
      number: '255',
      position: 2,
      title: 'Demo hall two',
      blurb: 'Stub content for offline demos. Not real museum material.',
      visited: false,
      sourceUrl: 'https://www.hermitagemuseum.org/',
    ),
    const Hall(
      slug: 'demo.hall.3',
      number: '256',
      position: 3,
      title: 'Demo hall three',
      blurb: 'Stub content for offline demos. Not real museum material.',
      visited: false,
      sourceUrl: 'https://www.hermitagemuseum.org/',
    ),
  ];

  static const List<IntroSection> _intro = [
    IntroSection(
      heading: 'Demo intro, part one',
      body:
          'Stub content for offline demos. The real priming lesson comes from '
          'content/ once it has been verified.',
    ),
    IntroSection(
      heading: 'Demo intro, part two',
      body: 'Stub content for offline demos. Not real museum material.',
    ),
  ];

  Course get _course => Course(
        slug: 'demo.course',
        place: 'hermitage',
        title: 'Demo course',
        summary: 'A stub course so the app runs with no backend.',
        estimatedMinutes: 45,
        halls: _halls
            .map((h) => h.copyWith(visited: _visits.containsKey(h.slug)))
            .toList(),
        intro: _intro,
      );

  Future<T> _delayed<T>(T value) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    return value;
  }

  @override
  Future<List<Course>> listCourses({String? place}) => _delayed([_course]);

  @override
  Future<Course> getCourse(String slug) => _delayed(_course);

  @override
  Future<String> getCheckinQuestion(String hallSlug) => _delayed(
      'How many windows are on the far wall? (stub answer: $_checkinAnswer)');

  @override
  Future<Profile> getProfile() => _delayed(
        Profile(
          displayName: 'Vasily',
          xp: _xp,
          coins: _coins,
          hallsVisited: _visits.length,
          equippedSkin: _equipped,
        ),
      );

  @override
  Future<Map<String, bool>> syncVisits(List<OutboxEvent> events) async {
    if (_isOffline()) throw const ApiException('offline');
    final results = <String, bool>{};
    for (final e in events) {
      results[e.idempotencyKey] = _processed[e.idempotencyKey] ??= _checkIn(e);
    }
    return _delayed(results);
  }

  bool _checkIn(OutboxEvent e) {
    if (e.mode == VisitMode.physical &&
        e.answer?.trim().toLowerCase() != _checkinAnswer) {
      return false;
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

  static const List<ReviewCard> _exercises = [
    ReviewCard(
      id: 'demo-1',
      hallSlug: 'demo.hall.1',
      prompt: 'Demo card for hall one — not real museum material. '
          'Stub answer: 1700.',
      answerYear: 1700,
      rangeStart: 1600,
      rangeEnd: 1800,
    ),
    ReviewCard(
      id: 'demo-2',
      hallSlug: 'demo.hall.2',
      prompt: 'Demo card for hall two — not real museum material. '
          'Stub answer: 1650.',
      answerYear: 1650,
      rangeStart: 1600,
      rangeEnd: 1800,
    ),
    ReviewCard(
      id: 'demo-3',
      hallSlug: 'demo.hall.3',
      prompt: 'Demo card for hall three — not real museum material. '
          'Stub answer: 1750.',
      answerYear: 1750,
      rangeStart: 1600,
      rangeEnd: 1800,
    ),
  ];

  @override
  Future<List<ReviewCard>> getExercises(String courseSlug) =>
      _delayed(_exercises);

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
    if (_coins < price) throw const ApiException('insufficient_coins', 409);
    _purchaseKeys.add(idempotencyKey);
    _owned.add(item);
    _coins -= price;
    return _delayed(_shop);
  }

  @override
  Future<ShopState> equipItem(String item) async {
    if (item != _defaultSkin && !_owned.contains(item)) {
      throw const ApiException('item_not_owned', 409);
    }
    _equipped = item;
    return _delayed(_shop);
  }
}
