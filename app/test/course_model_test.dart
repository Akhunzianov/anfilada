import 'package:flutter_test/flutter_test.dart';
import 'package:sainprpg/core/models.dart';

Hall _hall(String slug, {bool visited = false, bool verified = true}) => Hall(
      slug: slug,
      number: '1',
      position: 1,
      title: slug,
      blurb: '',
      visited: visited,
      sourceUrl: '',
      verified: verified,
    );

Course _course(List<Hall> halls) => Course(
      slug: 'c',
      place: 'hermitage',
      title: 't',
      summary: 's',
      estimatedMinutes: 30,
      halls: halls,
    );

void main() {
  test('progress is the visited fraction of halls', () {
    final course = Course(
      slug: 'c',
      place: 'hermitage',
      title: 't',
      summary: 's',
      estimatedMinutes: 30,
      halls: [
        _hall('a', visited: true),
        _hall('b'),
        _hall('c', visited: true),
        _hall('d')
      ],
    );
    expect(course.visitedCount, 2);
    expect(course.progress, 0.5);
  });

  test('an empty course reports zero progress rather than dividing by zero',
      () {
    const course = Course(
      slug: 'c',
      place: 'hermitage',
      title: 't',
      summary: 's',
      estimatedMinutes: 30,
      halls: [],
    );
    expect(course.progress, 0);
  });

  test('hall parses the wire format the backend sends', () {
    final hall = Hall.fromJson(const {
      'slug': 'hermitage.hall.254',
      'number': '254',
      'position': 1,
      'title': 'Rembrandt Room',
      'blurb': 'A blurb',
      'visited': true,
      'source_url': 'https://www.hermitagemuseum.org/',
      'panorama_url': null,
    });
    expect(hall.slug, 'hermitage.hall.254');
    expect(hall.visited, isTrue);
    expect(hall.panoramaUrl, isNull);
  });

  test('a hall is unverified unless the payload explicitly says otherwise', () {
    // The banner is the only thing stopping placeholder text being demoed as real
    // museum material, so an absent or false flag must both mean "not verified".
    final absent = Hall.fromJson(const {
      'slug': 's',
      'number': '1',
      'position': 1,
      'title': 't',
      'blurb': 'b',
      'visited': false,
    });
    expect(absent.verified, isFalse);

    final explicit = Hall.fromJson(const {
      'slug': 's',
      'number': '1',
      'position': 1,
      'title': 't',
      'blurb': 'b',
      'visited': false,
      'verified': true,
    });
    expect(explicit.verified, isTrue);
  });

  test('a course flags unverified content if any single hall is unverified',
      () {
    expect(_course([_hall('a'), _hall('b')]).hasUnverifiedContent, isFalse);
    expect(
      _course([_hall('a'), _hall('b', verified: false)]).hasUnverifiedContent,
      isTrue,
    );
  });

  test('copyWith preserves the verified flag when marking a hall visited', () {
    // Checking in must not silently launder unverified content into verified.
    final hall = _hall('a', verified: false).copyWith(visited: true);
    expect(hall.visited, isTrue);
    expect(hall.verified, isFalse);
  });
}
