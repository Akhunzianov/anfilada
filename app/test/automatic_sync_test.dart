import 'dart:async';
import 'dart:io';

import 'package:anfilada/core/automatic_sync.dart';
import 'package:anfilada/core/bundled_content.dart';
import 'package:anfilada/core/models.dart';
import 'package:anfilada/core/progress_sync.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/core/session.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'progress_http_test.dart' show account, TestTransport, jsonResponse;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late BundledContent content;
  late SharedPreferences prefs;
  late StreamController<void> restored;
  late Dio dio;
  final requests = <RequestOptions>[];
  final events = <String, Map<String, Object?>>{};
  var offline = false;
  setUpAll(() {
    content = BundledContent.fromJsonString(
        File('assets/content.json').readAsStringSync());
  });

  setUp(() async {
    offline = false;
    requests.clear();
    events.clear();
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    restored = StreamController.broadcast();
    dio = Dio()
      ..httpClientAdapter = TestTransport((request) {
        requests.add(request);
        if (offline) {
          throw DioException(
              requestOptions: request, type: DioExceptionType.connectionError);
        }
        if (request.path == '/auth/guest') {
          return jsonResponse({
            'access_token': account('visitor').accessToken,
            'refresh_token': 'r'
          });
        }
        if (request.path == '/progress') return jsonResponse({'entries': []});
        final batch = request.path == '/adventures/state'
            ? <Map<String, Object?>>[]
            : ((request.data as Map<String, Object?>)['events']
                    as List<Object?>)
                .cast<Map<String, Object?>>();
        if (request.path == '/adventures/sync') {
          for (final event in batch) {
            events[event['idempotency_key']! as String] = event;
          }
        }
        return jsonResponse({
          'results': [
            for (final event in batch)
              {'idempotency_key': event['idempotency_key'], 'accepted': true}
          ],
          'xp': 50 * events.length,
          'coins': 10 * events.length,
          'active_day_rewards': [],
          'events': events.values.toList()
        });
      });
  });
  tearDown(() => restored.close());

  ProviderContainer start({AuthSession? session, bool demo = false}) {
    final c = ProviderContainer(overrides: [
      preferencesProvider.overrideWithValue(prefs),
      sessionProvider.overrideWith((ref) => session),
      bundledContentProvider.overrideWithValue(content),
      serverDioProvider.overrideWithValue(demo ? null : dio),
      connectionRestoredProvider.overrideWithValue(restored.stream),
    ]);
    c.listen(automaticSyncProvider, (_, __) {});
    return c;
  }

  List<RequestOptions> calls(String path) =>
      requests.where((r) => r.path == path).toList();
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
  }

  testWidgets(
      'a fresh launch connects before a battle and stays idle when caught up',
      (tester) async {
    final c = start();
    try {
      await settle(tester);
      expect(c.read(sessionProvider)?.isGuest, isTrue);
      expect(c.read(sessionProvider)?.userId, 'visitor');
      expect(calls('/auth/guest'), hasLength(1));
      expect(calls('/progress'), isNotEmpty);
      expect(calls('/adventures/state'), isNotEmpty);
      final total = requests.length;
      await tester.pump(const Duration(minutes: 3));
      expect(requests, hasLength(total));
    } finally {
      c.dispose();
    }
  });

  testWidgets(
      'online play syncs immediately, and restarting restores the guest session',
      (tester) async {
    final first = start();
    try {
      await settle(tester);
      await first.read(adventureGameProvider.notifier).record('249-table', [2]);
      await first.read(recordProgressProvider)('photo', 'frame', 80);
      await settle(tester);
      expect(calls('/adventures/sync'), hasLength(1));
      expect(calls('/progress/sync'), hasLength(1));
      expect(first.read(adventureGameProvider).xp, 50);
    } finally {
      first.dispose();
    }
    final restored = start(session: await SessionStore().load());
    try {
      await settle(tester);
      expect(restored.read(sessionProvider)?.isGuest, isTrue);
      expect(restored.read(sessionProvider)?.userId, 'visitor');
      expect(restored.read(adventureGameProvider).xp, 50);
      expect(calls('/auth/guest'), hasLength(1));
      expect(calls('/adventures/sync'), hasLength(1));
      expect(calls('/progress/sync'), hasLength(1));
    } finally {
      restored.dispose();
    }
  });

  testWidgets(
      'offline first task uploads once on reconnection with the original guest credential',
      (tester) async {
    offline = true;
    final c = start();
    try {
      await settle(tester);
      expect(c.read(sessionProvider), isNull);
      await c.read(adventureGameProvider.notifier).record('249-table', [2]);
      expect(c.read(adventureGameProvider).xp, 50);
      offline = false;
      restored.add(null);
      await settle(tester);
      final attempts = calls('/auth/guest');
      expect(attempts.length, greaterThanOrEqualTo(2));
      expect(
          attempts
              .map((r) => (r.data as Map<String, Object?>)['secret'])
              .toSet(),
          hasLength(1));
      expect(c.read(sessionProvider)?.userId, 'visitor');
      expect(events.values.single['answers'], [2]);
      expect(c.read(adventureGameProvider).coins, 10);
      expect(c.read(adventureGameProvider).pending, isEmpty);
      final batches = calls('/adventures/sync').where((r) =>
          ((r.data as Map<String, Object?>)['events'] as List<Object?>)
              .isNotEmpty);
      expect(batches, hasLength(1));
    } finally {
      c.dispose();
    }
  });

  testWidgets(
      'a returning player flushes all three queues and retries a server outage without a network event',
      (tester) async {
    final c = start(session: account('existing'));
    try {
      await settle(tester);
      offline = true;
      await c.read(adventureGameProvider.notifier).record('249-table', [2]);
      await c.read(recordProgressProvider)('photo', 'frame', 80);
      final box = c.read(outboxProvider);
      box.record(hallSlug: 'hall', mode: VisitMode.virtual);
      await box.persist();
      c.read(pendingVisitsProvider.notifier).state = box.pending;
      await settle(tester);
      expect(c.read(adventureGameProvider).pending, hasLength(1));
      expect(c.read(progressJournalProvider).pending, hasLength(1));
      expect(box.pending, hasLength(1));
      offline = false;
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
      expect(c.read(adventureGameProvider).pending, isEmpty);
      expect(c.read(progressJournalProvider).pending, isEmpty);
      expect(box.pending, isEmpty);
      expect(calls('/auth/guest'), isEmpty);
      expect(
          requests.every((r) =>
              r.headers['Authorization'] ==
              'Bearer ${account('existing').accessToken}'),
          isTrue);
    } finally {
      c.dispose();
    }
  });

  testWidgets(
      'background pauses retries, resume wakes them, and serverless builds stay local',
      (tester) async {
    final demo = start(demo: true);
    await settle(tester);
    expect(requests, isEmpty);
    demo.dispose();
    offline = true;
    final c = start();
    try {
      await settle(tester);
      expect(calls('/auth/guest'), hasLength(1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      offline = false;
      restored.add(null);
      await tester.pump(const Duration(minutes: 1));
      expect(calls('/auth/guest'), hasLength(1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(c.read(sessionProvider)?.isGuest, isTrue);
    } finally {
      c.dispose();
    }
  });
}
