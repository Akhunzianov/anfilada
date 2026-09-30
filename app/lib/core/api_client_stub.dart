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
          equippedSkin: 'vasily.default',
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
}
