import 'package:dio/dio.dart';

import 'models.dart';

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

  /// Guess-the-year exercises for a course. Not served by the backend yet (slice 4).
  Future<List<ReviewCard>> getExercises(String courseSlug);

  Future<ShopState> getShop();

  /// Safe to retry with the same [idempotencyKey]: it charges once.
  Future<ShopState> buyItem(String item, {required String idempotencyKey});

  Future<ShopState> equipItem(String item);
}

class HttpApiClient implements ApiClient {
  HttpApiClient({required Dio dio, required String Function() locale})
      : _dio = dio,
        _locale = locale;

  final Dio _dio;

  /// Read per request rather than fixed at construction, so switching language does
  /// not rebuild the client — and with it the outbox and its unsynced check-ins.
  final String Function() _locale;

  Options get _options => Options(headers: {'Accept-Language': _locale()});

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map && data['code'] is String) {
        throw ApiException(data['code']! as String, e.response?.statusCode);
      }
      // No response at all means we could not reach the server. Callers treat this as
      // "work from the local copy", never as a failure the user has to see.
      throw ApiException('offline', e.response?.statusCode);
    }
  }

  @override
  Future<List<Course>> listCourses({String? place}) => _guard(() async {
        final r = await _dio.get<List<Object?>>(
          '/courses',
          queryParameters: place == null ? null : {'place': place},
          options: _options,
        );
        return (r.data ?? const [])
            .map((e) => Course.fromJson(e! as Map<String, Object?>))
            .toList();
      });

  @override
  Future<Course> getCourse(String slug) => _guard(() async {
        final r = await _dio.get<Map<String, Object?>>('/courses/$slug',
            options: _options);
        return Course.fromJson(r.data!);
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
  Future<List<ReviewCard>> getExercises(String courseSlug) => _guard(() async {
        final r = await _dio.get<List<Object?>>(
          '/courses/$courseSlug/exercises',
          options: _options,
        );
        return (r.data ?? const [])
            .map((e) => ReviewCard.fromJson(e! as Map<String, Object?>))
            .toList();
      });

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
