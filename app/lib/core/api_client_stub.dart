import 'api_client.dart';
import 'models.dart';

/// In-memory client used by widget tests and by demo builds with no backend running.
///
/// Every feature must render correctly against this. The graded demo has to work on a
/// laptop with no server, so this is not a convenience — it is a requirement.
class StubApiClient implements ApiClient {
  StubApiClient({this.latency = Duration.zero});

  final Duration latency;
  final Set<String> _visited = <String>{};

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
  ];

  Course get _course => Course(
        slug: 'demo.course',
        place: 'hermitage',
        title: 'Demo course',
        summary: 'A stub course so the app runs with no backend.',
        estimatedMinutes: 45,
        halls: _halls
            .map((h) => h.copyWith(visited: _visited.contains(h.slug)))
            .toList(),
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
  Future<String> getCheckinQuestion(String hallSlug) =>
      _delayed('How many windows are on the far wall? (stub answer: 3)');

  @override
  Future<Profile> getProfile() => _delayed(
        Profile(
          displayName: 'Vasily',
          xp: _visited.length * 50,
          coins: _visited.length * 10,
          hallsVisited: _visited.length,
          equippedSkin: 'vasily.default',
        ),
      );

  @override
  Future<Map<String, bool>> syncVisits(List<OutboxEvent> events) async {
    for (final e in events) {
      _visited.add(e.hallSlug);
    }
    return _delayed({for (final e in events) e.idempotencyKey: true});
  }
}
