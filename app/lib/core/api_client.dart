import 'package:dio/dio.dart';

import 'bundled_content.dart';
import 'models.dart';
import 'session.dart';

/// Thrown for a server-side domain error. `code` is the stable machine-readable string
/// from the backend, which features map to a localised message.
class ApiException implements Exception {
  const ApiException(this.code, [this.statusCode]);

  final String code;
  final int? statusCode;

  bool get isOffline => code == 'offline';

  @override
  String toString() => 'ApiException($code, status: $statusCode)';
}

/// Maps a dio failure to an [ApiException]. A response with a domain `code` keeps it;
/// any other response is `http_<status>` (e.g. a 422 validation error); no response at
/// all is `offline`, which callers treat as "work from the local copy".
ApiException apiExceptionFrom(DioException e) {
  final response = e.response;
  if (response == null) return const ApiException('offline');
  final data = response.data;
  if (data is Map && data['code'] is String) {
    return ApiException(data['code']! as String, response.statusCode);
  }
  return ApiException('http_${response.statusCode}', response.statusCode);
}

abstract interface class ApiClient {
  Future<List<Course>> listCourses({String? place});
  Future<Course> getCourse(String slug);
  Future<String> getCheckinQuestion(String hallSlug);
  Future<Profile> getProfile();

  /// The name the user is shown by. Trimmed; 1–64 characters, as the server checks.
  Future<Profile> updateDisplayName(String name);

  /// Flushes the local outbox — check-ins and solved quests. Safe to call repeatedly
  /// with the same events.
  Future<Map<String, bool>> syncVisits(List<OutboxEvent> events);

  /// Quests the server has accepted as solved for this user.
  Future<Set<String>> getSolvedQuestIds();

  /// Guess-the-year exercises for a course, from the content bundle.
  Future<List<ReviewCard>> getExercises(String courseSlug);

  Future<ShopState> getShop();

  /// Safe to retry with the same [idempotencyKey]: it charges once.
  Future<ShopState> buyItem(String item, {required String idempotencyKey});

  Future<ShopState> equipItem(String item);
}

/// Talks to the real server. Course content comes from the app's bundle, as in the
/// museum it must work offline; the server supplies what is personal — which halls
/// were visited, quests solved, balances — and decides every reward.
class HttpApiClient implements ApiClient {
  HttpApiClient({
    required Dio dio,
    required String Function() locale,
    required BundledContent content,
    required AuthSession? Function() session,
    required Future<AuthSession?> Function() refreshSession,
  })  : _dio = dio,
        _locale = locale,
        _content = content,
        _session = session,
        _refreshSession = refreshSession;

  final Dio _dio;

  /// Read per request rather than fixed at construction, so switching language does
  /// not rebuild the client — and with it the outbox and its unsynced check-ins.
  final String Function() _locale;
  final BundledContent _content;
  final AuthSession? Function() _session;

  /// Swaps the refresh token for new tokens; null if the user must sign in again.
  final Future<AuthSession?> Function() _refreshSession;

  Options get _options => Options(headers: {
        'Accept-Language': _locale(),
        if (_session() case final session?)
          'Authorization': 'Bearer ${session.accessToken}',
      });

  /// Runs a call; on an expired token, refreshes once and retries.
  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      if (e.response?.statusCode == 401 && await _refreshSession() != null) {
        try {
          return await call();
        } on DioException catch (retry) {
          throw apiExceptionFrom(retry);
        }
      }
      throw apiExceptionFrom(e);
    }
  }

  Future<Set<String>> _visitedHalls(String courseSlug) async {
    final r = await _dio.get<Map<String, Object?>>('/courses/$courseSlug',
        options: _options);
    return {
      for (final hall
          in (r.data!['halls']! as List<Object?>).cast<Map<String, Object?>>())
        if (hall['visited'] == true) hall['slug']! as String,
    };
  }

  @override
  Future<List<Course>> listCourses({String? place}) async {
    final courses = <Course>[];
    for (final slug in _content.courseSlugs) {
      final course = await getCourse(slug);
      if (place == null || course.place == place) courses.add(course);
    }
    return courses;
  }

  @override
  Future<Course> getCourse(String slug) => _guard(() async {
        final visited = await _visitedHalls(slug);
        final course = _content.course(slug, _locale(), visited);
        if (course == null) throw const ApiException('not_found', 404);
        return course;
      });

  @override
  Future<String> getCheckinQuestion(String hallSlug) => _guard(() async {
        final r = await _dio.get<Map<String, Object?>>(
          '/courses/halls/$hallSlug/checkin-question',
          options: _options,
        );
        return r.data!['prompt']! as String;
      });

  @override
  Future<Profile> getProfile() => _guard(() async {
        final r =
            await _dio.get<Map<String, Object?>>('/profile', options: _options);
        return Profile.fromJson(r.data!);
      });

  @override
  Future<Profile> updateDisplayName(String name) => _guard(() async {
        final r = await _dio.patch<Map<String, Object?>>(
          '/profile',
          data: {'display_name': name},
          options: _options,
        );
        return Profile.fromJson(r.data!);
      });

  @override
  Future<Map<String, bool>> syncVisits(List<OutboxEvent> events) =>
      _guard(() async {
        final r = await _dio.post<Map<String, Object?>>(
          '/visits/sync',
          data: {'events': events.map((e) => e.toJson()).toList()},
          options: _options,
        );
        final results = r.data!['results']! as List<Object?>;
        return {
          for (final item in results.cast<Map<String, Object?>>())
            item['idempotency_key']! as String: item['accepted']! as bool,
        };
      });

  @override
  Future<Set<String>> getSolvedQuestIds() => _guard(() async {
        final r = await _dio.get<Map<String, Object?>>('/quests/solved',
            options: _options);
        return {
          for (final id in r.data!['quest_ids']! as List<Object?>)
            id! as String,
        };
      });

  @override
  Future<List<ReviewCard>> getExercises(String courseSlug) async =>
      _content.exercises(courseSlug, _locale());

  @override
  Future<ShopState> getShop() => _guard(() async {
        final r =
            await _dio.get<Map<String, Object?>>('/shop', options: _options);
        return ShopState.fromJson(r.data!);
      });

  @override
  Future<ShopState> buyItem(String item, {required String idempotencyKey}) =>
      _guard(() async {
        final r = await _dio.post<Map<String, Object?>>(
          '/shop/purchase',
          data: {'item': item, 'idempotency_key': idempotencyKey},
          options: _options,
        );
        return ShopState.fromJson(r.data!);
      });

  @override
  Future<ShopState> equipItem(String item) => _guard(() async {
        final r = await _dio.post<Map<String, Object?>>(
          '/shop/equip',
          data: {'item': item},
          options: _options,
        );
        return ShopState.fromJson(r.data!);
      });
}
