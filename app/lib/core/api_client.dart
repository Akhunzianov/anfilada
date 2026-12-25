import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bundled_content.dart';
import 'models.dart';
import 'adventure_api.dart';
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

  Future<BattleState> createBattle(String courseSlug, BattleMode mode,
      {String variant = 'classic'});
  Future<BattleState> joinBattle(String code);

  /// Calls off a battle nobody has joined yet.
  Future<BattleState> cancelBattle(String code);
  Future<BattleState> getBattle(String code);
  Future<List<BattleState>> myBattles();

  /// Answers a round of a turn-based battle. Live battles answer over the socket.
  Future<BattleState> answerBattle(
    String code, {
    required int roundIndex,
    required int value,
    required String idempotencyKey,
  });

  /// The WebSocket address for a live battle, or null when there is no server.
  Uri? liveBattleUri(String code);
}

enum RematchAction { read, play, cancel }

abstract interface class RematchApi {
  Future<Rematch> rematch(String code, RematchAction action);
}

/// Talks to the real server. Course content comes from the app's bundle, as in the
/// museum it must work offline; the server supplies what is personal — which halls
/// were visited, quests solved, balances — and decides every reward.
class HttpApiClient implements ApiClient, AdventureGameApi, RematchApi {
  HttpApiClient({
    required Dio dio,
    required String Function() locale,
    required BundledContent content,
    required AuthSession? Function() session,
    required Future<AuthSession?> Function() refreshSession,
    this.preferences,
  })  : _dio = dio,
        _locale = locale,
        _content = content,
        _session = session,
        _refreshSession = refreshSession;

  final SharedPreferences? preferences;
  Future<Map<String, Object?>> organizerRequest(String method, String path,
          [Map<String, Object?>? body]) =>
      _guard(() async => (await _dio.request<Map<String, Object?>>(path,
              data: body, options: _options.copyWith(method: method)))
          .data!);
  Future<Map<String, Object?>> getLeaderboard() => _guard(() async =>
      (await _dio.get<Map<String, Object?>>('/leaderboard', options: _options))
          .data!);
  @override
  Future<Map<String, Object?>> getAdventureState() => _guard(() async =>
      (await _dio.get<Map<String, Object?>>('/adventures/state',
              options: _options))
          .data!);
  @override
  Future<Map<String, Object?>> syncAdventureEvents(
          List<Map<String, Object?>> events) =>
      _guard(() async => (await _dio.post<Map<String, Object?>>(
              '/adventures/sync',
              data: {'events': events},
              options: _options))
          .data!);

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

  String _cacheKey(String name) =>
      'anfilada.api.${_session()?.userId ?? 'guest'}.$name';

  Future<Set<String>> _visitedHalls(String courseSlug) async {
    final key = _cacheKey('halls.$courseSlug');
    try {
      final r = await _dio.get<Map<String, Object?>>('/courses/$courseSlug',
          options: _options);
      final visited = {
        for (final hall in (r.data!['halls']! as List<Object?>)
            .cast<Map<String, Object?>>())
          if (hall['visited'] == true) hall['slug']! as String,
      };
      await preferences?.setStringList(key, visited.toList());
      return visited;
    } on DioException catch (e) {
      if (e.response != null) rethrow;
      return (preferences?.getStringList(key) ?? []).toSet();
    }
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

  Future<List<Map<String, Object?>>> getProgress() => _guard(() async {
        final response = await _dio.get<Map<String, Object?>>('/progress',
            options: _options);
        return (response.data!['entries'] as List<Object?>)
            .cast<Map<String, Object?>>();
      });

  Future<List<Map<String, Object?>>> syncProgress(
          List<Map<String, Object?>> events) =>
      _guard(() async {
        final response = await _dio.post<Map<String, Object?>>('/progress/sync',
            data: {'events': events}, options: _options);
        return (response.data!['results'] as List<Object?>)
            .cast<Map<String, Object?>>();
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
      syncVisitPayloads(events.map((e) => e.toJson()).toList());

  Future<Map<String, bool>> syncVisitPayloads(
          List<Map<String, Object?>> events) =>
      _guard(() async {
        final r = await _dio.post<Map<String, Object?>>(
          '/visits/sync',
          data: {'events': events},
          options: _options,
        );
        final results = r.data!['results']! as List<Object?>;
        return {
          for (final item in results.cast<Map<String, Object?>>())
            item['idempotency_key']! as String: item['accepted']! as bool,
        };
      });

  String _mode(BattleMode mode) => mode == BattleMode.live ? 'live' : 'async';

  BattleState _battle(Map<String, Object?>? json) =>
      BattleState.fromJson(json!, _locale());

  @override
  Future<BattleState> createBattle(String courseSlug, BattleMode mode,
          {String variant = 'classic'}) =>
      _guard(() async {
        final r = await _dio.post<Map<String, Object?>>(
          '/battles',
          data: {
            'course_slug': courseSlug,
            'mode': _mode(mode),
            'variant': variant
          },
          options: _options,
        );
        return _battle(r.data);
      });

  @override
  Future<BattleState> joinBattle(String code) => _guard(() async {
        final r = await _dio.post<Map<String, Object?>>(
            '/battles/${code.toUpperCase()}/join',
            options: _options);
        return _battle(r.data);
      });

  @override
  Future<Rematch> rematch(String code, RematchAction action) =>
      _guard(() async {
        final method = switch (action) {
          RematchAction.read => 'GET',
          RematchAction.play => 'POST',
          RematchAction.cancel => 'DELETE',
        };
        final response = await _dio.request<Map<String, Object?>>(
            '/battles/$code/rematch',
            options: _options.copyWith(method: method));
        return Rematch.fromJson(response.data!);
      });

  @override
  Future<BattleState> cancelBattle(String code) => _guard(() async {
        final r = await _dio.post<Map<String, Object?>>('/battles/$code/cancel',
            options: _options);
        return _battle(r.data);
      });

  @override
  Future<BattleState> getBattle(String code) => _guard(() async {
        final r = await _dio.get<Map<String, Object?>>('/battles/$code',
            options: _options);
        return _battle(r.data);
      });

  @override
  Future<List<BattleState>> myBattles() => _guard(() async {
        final r = await _dio.get<List<Object?>>('/battles', options: _options);
        return [
          for (final b in r.data ?? const [])
            BattleState.fromJson(b! as Map<String, Object?>, _locale()),
        ];
      });

  @override
  Future<BattleState> answerBattle(
    String code, {
    required int roundIndex,
    required int value,
    required String idempotencyKey,
  }) =>
      _guard(() async {
        final r = await _dio.post<Map<String, Object?>>(
          '/battles/$code/answers',
          data: {
            'round_index': roundIndex,
            'value': value,
            'idempotency_key': idempotencyKey,
          },
          options: _options,
        );
        return _battle(r.data);
      });

  @override
  Uri? liveBattleUri(String code) {
    final base = Uri.parse(_dio.options.baseUrl);
    return base.replace(
      scheme: base.scheme == 'https' ? 'wss' : 'ws',
      path: '${base.path}/battles/$code/live',
      queryParameters: {'token': _session()?.accessToken ?? ''},
    );
  }

  @override
  Future<Set<String>> getSolvedQuestIds() => _guard(() async {
        final key = _cacheKey('quests');
        try {
          final r = await _dio.get<Map<String, Object?>>('/quests/solved',
              options: _options);
          final solved = {
            for (final id in r.data!['quest_ids']! as List<Object?>)
              id! as String
          };
          await preferences?.setStringList(key, solved.toList());
          return solved;
        } on DioException catch (e) {
          if (e.response != null) rethrow;
          return (preferences?.getStringList(key) ?? []).toSet();
        }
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
