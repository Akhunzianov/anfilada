import 'dart:convert';

import 'package:anfilada/core/api_client.dart';
import 'package:anfilada/core/api_client_stub.dart';
import 'package:anfilada/core/auth_client.dart';
import 'package:anfilada/core/guest_play.dart';
import 'package:anfilada/core/models.dart';
import 'package:anfilada/core/progress_sync.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/core/session.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:anfilada/features/review/review_providers.dart';
import 'package:anfilada/features/studio/application/studio_controller.dart';
import 'package:anfilada/features/missions/mission_providers.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';
import 'progress_http_test.dart' show account, TestTransport, jsonResponse;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  test(
      'device secret and anonymous session survive recreation and rotate on registration',
      () async {
    final store = SessionStore();
    final key = await store.guestSecret();
    expect(key, matches(RegExp(r'^[a-f0-9]{64}$')));
    expect(await SessionStore().guestSecret(), key);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
    await store.save(AuthSession(
        accessToken: account('one').accessToken,
        refreshToken: 't',
        isGuest: true));
    expect((await SessionStore().load())!.isGuest, isTrue);
    await store.retireGuest();
    expect(await SessionStore().guestSecret(), isNot(key));
  });

  test(
      'registration retains all local namespaces, logout isolates the next guest',
      () async {
    final prefs = await SharedPreferences.getInstance();
    final session = account('one');
    final guest = AuthSession(
        accessToken: session.accessToken, refreshToken: 'guest', isGuest: true);
    final dio = Dio()
      ..httpClientAdapter = TestTransport((r) {
        expect(r.path, '/auth/upgrade');
        expect(r.headers['Authorization'], 'Bearer ${guest.accessToken}');
        return jsonResponse({
          'access_token': session.accessToken,
          'refresh_token': 'registered'
        });
      });
    final c = ProviderContainer(overrides: [
      ...fixtureOverrides,
      preferencesProvider.overrideWithValue(prefs),
      authClientProvider.overrideWithValue(AuthClient(dio)),
    ]);
    addTearDown(c.dispose);
    await prefs.setString(
        'anfilada.story.v2.guest.hermitage.day.1', 'checkpoint');
    await bindGuestSlot(prefs, 'guest', 'one');
    c.read(sessionProvider.notifier).state = guest;
    expect(c.read(isRegisteredProvider), isFalse);
    await c.read(signUpProvider)('new@example.org', 'test-password', 'Player');
    expect(c.read(isRegisteredProvider), isTrue);
    expect((await SessionStore().load())!.isGuest, isFalse);
    expect(c.read(progressOwnerProvider), 'guest');
    expect(c.read(reviewOwnerProvider), 'guest');
    expect(c.read(missionOwnerProvider), 'guest');
    expect(c.read(studioOwnerProvider), 'guest');
    expect(guestSlot(prefs), isNot('guest'));
    expect(playerSlot(prefs, 'two', demo: false), 'two');
    await expectLater(
        bindGuestSlot(prefs, 'guest', 'two'), throwsA(isA<ApiException>()));
    final owner = playerSlot(prefs, 'one', demo: false);
    expect(prefs.getString('anfilada.story.v2.$owner.hermitage.day.1'),
        'checkpoint');
  });

  test('only an unregistered temporary LAN slot can change guest on reload',
      () async {
    final prefs = await SharedPreferences.getInstance();
    await bindGuestSlot(prefs, 'guest', 'old', temporary: true);
    await bindGuestSlot(prefs, 'guest', 'second', temporary: true);
    expect(playerSlot(prefs, 'old', demo: false), 'old');
    expect(await finishGuestSlot(prefs, 'other'), isFalse);
    expect(await finishGuestSlot(prefs, 'second'), isTrue);
    await expectLater(bindGuestSlot(prefs, 'guest', 'third', temporary: true),
        throwsA(isA<ApiException>()));
    expect(playerSlot(prefs, 'second', demo: false), 'guest');
  });

  test('login after a lost upgrade response retires only the matching guest',
      () async {
    final prefs = await SharedPreferences.getInstance();
    await bindGuestSlot(prefs, 'guest', 'registered');
    final store = SessionStore();
    final secret = await store.guestSecret();
    final dio = Dio()
      ..httpClientAdapter = TestTransport((r) {
        final email = (r.data as Map<String, Object?>)['email'];
        final id = email == 'mine@example.org' ? 'registered' : 'different';
        return jsonResponse(
            {'access_token': account(id).accessToken, 'refresh_token': 'ok'});
      });
    final c = ProviderContainer(overrides: [
      ...fixtureOverrides,
      preferencesProvider.overrideWithValue(prefs),
      authClientProvider.overrideWithValue(AuthClient(dio)),
    ]);
    addTearDown(c.dispose);
    await c.read(signInProvider)('other@example.org', 'test-password');
    expect(guestSlot(prefs), 'guest');
    expect(await store.guestSecret(), secret);
    await c.read(signInProvider)('mine@example.org', 'test-password');
    expect(guestSlot(prefs), isNot('guest'));
    expect(await store.guestSecret(), isNot(secret));
    expect(c.read(progressOwnerProvider), 'guest');
  });

  test(
      'unverifiable old progress remains visible without blocking guest play or granting coins',
      () async {
    final prefs = await SharedPreferences.getInstance();
    await bindGuestSlot(prefs, 'guest', 'one');
    await prefs.setString(
        'anfilada.guest',
        jsonEncode({
          'adventure_keys': {'expired': 'level:2024-01-02T00:00:00.000Z:[1]'},
          'owned': ['hat'],
          'equipped': 'hat'
        }));
    final dio = Dio()
      ..httpClientAdapter = TestTransport((r) {
        if (r.path == '/shop') {
          return jsonResponse({
            'items': [
              {'slug': 'hat', 'price': 5, 'owned': false}
            ],
            'coins': 0,
            'equipped': 'vasily.default'
          });
        }
        if (r.path == '/shop/purchase') {
          return jsonResponse({'code': 'insufficient_coins'}, 409);
        }
        if (r.path == '/adventures/state') {
          return jsonResponse({
            'events': [],
            'active_day_rewards': [],
            'xp': 0,
            'coins': 0,
          });
        }
        expect(r.path, '/adventures/sync');
        return jsonResponse({
          'results': [
            {'idempotency_key': 'expired', 'accepted': false}
          ],
          'events': [],
          'active_day_rewards': [],
          'xp': 0,
          'coins': 0
        });
      });
    final api = HttpApiClient(
        dio: dio,
        locale: () => 'en',
        content: fixtureContent(),
        session: () => account('one'),
        refreshSession: () async => null);
    await replayGuest(prefs, 'guest', api);
    final c = ProviderContainer(overrides: [
      ...fixtureOverrides,
      preferencesProvider.overrideWithValue(prefs),
      apiClientProvider.overrideWithValue(api),
    ]);
    addTearDown(c.dispose);
    c.read(sessionProvider.notifier).state = account('one');
    await c.read(adventureGameProvider.notifier).sync();
    final game = c.read(adventureGameProvider);
    expect(game.events.single['task_id'], 'level');
    expect(game.coins, 0);
    expect(game.xp, 0);
    expect(prefs.getString('anfilada.guest.unsynced.guest'), contains('hat'));
  });

  test(
      'replay sends original answers and visit events, never a wallet or fabricated answers',
      () async {
    final prefs = await SharedPreferences.getInstance();
    final stub = StubApiClient(
        content: fixtureContent(),
        preferences: prefs,
        storageKey: 'anfilada.guest');
    await stub.syncVisits([
      OutboxEvent(
          hallSlug: 'demo.hall.1',
          mode: VisitMode.virtual,
          occurredAt: DateTime.now(),
          idempotencyKey: 'original-visit')
    ]);
    final local =
        jsonDecode(prefs.getString('anfilada.guest')!) as Map<String, Object?>;
    local['adventure_keys'] = {'key': 'level:2026-10-21T11:23:44.000Z:[1, 2]'};
    local['xp'] = 99999;
    await prefs.setString('anfilada.guest', jsonEncode(local));
    final paths = <String>[];
    final dio = Dio()
      ..httpClientAdapter = TestTransport((r) {
        paths.add(r.path);
        final data = r.data as Map<String, Object?>;
        expect(data.keys, ['events']);
        final event =
            (data['events']! as List<Object?>).single! as Map<String, Object?>;
        if (r.path == '/visits/sync') {
          expect(event['idempotency_key'], 'original-visit');
          return jsonResponse({
            'results': [
              {'idempotency_key': 'original-visit', 'accepted': true}
            ]
          });
        }
        expect(event['answers'], [1, 2]);
        expect(event['occurred_at'], '2026-10-21T11:23:44.000Z');
        return jsonResponse({
          'results': [
            {'idempotency_key': 'key', 'accepted': true}
          ]
        });
      });
    final api = HttpApiClient(
        dio: dio,
        locale: () => 'en',
        content: fixtureContent(),
        session: () => account('one'),
        refreshSession: () async => null);
    await replayGuest(prefs, 'guest', api);
    expect(paths, ['/adventures/sync', '/visits/sync']);
  });
}
