import 'dart:convert';
import 'dart:typed_data';

import 'package:anfilada/core/api_client.dart';
import 'package:anfilada/core/progress_sync.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/core/session.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

class TestTransport implements HttpClientAdapter {
  TestTransport(this.respond);
  final ResponseBody Function(RequestOptions) respond;
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? stream,
          Future<void>? cancelFuture) async =>
      respond(options);
  @override
  void close({bool force = false}) {}
}

AuthSession account(String id) => AuthSession(
    accessToken: 'e30.${base64Url.encode(utf8.encode(jsonEncode({
          'sub': id
        })))}.signature',
    refreshToken: 'test-refresh');

ResponseBody jsonResponse(Object data, [int status = 200]) =>
    ResponseBody.fromString(jsonEncode(data), status, headers: {
      Headers.contentTypeHeader: ['application/json']
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('offline course restores visited halls only for the signed-in owner',
      () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    var offline = false;
    var session = account('one');
    final dio = Dio()
      ..httpClientAdapter = TestTransport((request) {
        if (offline) {
          throw DioException(
              requestOptions: request, type: DioExceptionType.connectionError);
        }
        return jsonResponse({
          'halls': [
            {'slug': 'demo.hall.1', 'visited': true}
          ]
        });
      });
    final api = HttpApiClient(
        dio: dio,
        locale: () => 'en',
        content: fixtureContent(),
        session: () => session,
        refreshSession: () async => null,
        preferences: preferences);
    expect((await api.getCourse('demo.course')).visitedCount, 1);
    offline = true;
    expect((await api.getCourse('demo.course')).visitedCount, 1);
    session = account('two');
    expect((await api.getCourse('demo.course')).visitedCount, 0);
  });

  test('failed upload keeps original events and a retry merges server progress',
      () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final session = account('one');
    var offline = true;
    final sent = <String>[];
    final dio = Dio()
      ..httpClientAdapter = TestTransport((request) {
        expect(
            request.headers['Authorization'], 'Bearer ${session.accessToken}');
        if (offline) {
          throw DioException(
              requestOptions: request, type: DioExceptionType.connectionError);
        }
        if (request.path == '/progress/sync') {
          final events =
              (request.data as Map<String, Object?>)['events'] as List<Object?>;
          final key = (events.single as Map<String, Object?>)['idempotency_key']
              as String;
          sent.add(key);
          return jsonResponse({
            'results': [
              {'idempotency_key': key, 'accepted': true}
            ]
          });
        }
        return jsonResponse({
          'entries': [
            {'kind': 'photo', 'target': 'painting', 'score': 95}
          ]
        });
      });
    final api = HttpApiClient(
        dio: dio,
        locale: () => 'en',
        content: fixtureContent(),
        session: () => session,
        refreshSession: () async => null);
    final container = ProviderContainer(overrides: [
      preferencesProvider.overrideWithValue(preferences),
      sessionProvider.overrideWith((ref) => session),
      apiClientProvider.overrideWithValue(api)
    ]);
    addTearDown(container.dispose);
    await container.read(recordProgressProvider)('photo', 'painting', 80);
    final key = container
        .read(progressJournalProvider)
        .pending
        .single['idempotency_key'];
    await container.read(progressSyncProvider.notifier).sync();
    expect(container.read(progressSyncProvider), ProgressSyncStatus.offline);
    expect(
        container
            .read(progressJournalProvider)
            .pending
            .single['idempotency_key'],
        key);
    offline = false;
    await container.read(progressSyncProvider.notifier).sync();
    expect(sent, [key]);
    expect(container.read(progressJournalProvider).pending, isEmpty);
    expect(container.read(progressScoresProvider('photo')), {'painting': 95});
  });
}
