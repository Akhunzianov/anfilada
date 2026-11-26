import 'dart:convert';
import 'dart:io';
import 'package:anfilada/core/api_client.dart';
import 'package:anfilada/core/bundled_content.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/organizer/organized_store.dart';
import 'package:anfilada/features/organizer/organizer_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:anfilada/l10n/localization_delegates.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final locale in ['ru', 'en']) {
    testWidgets(
        'editor previews a bilingual draft without saving or rewarding in $locale',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final bundle = BundledContent.fromJsonString(
          File('assets/content.json').readAsStringSync());
      final initial = {
        'title': {'ru': 'Квест', 'en': 'Quest'},
        'intro': {'ru': 'Начало', 'en': 'Start'},
        'mode': 'museum',
        'task_ids': ['249-table']
      };
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = OrganizedStore(
          owner: 'alice',
          currentOwner: () => 'alice',
          read: (_) => null,
          write: (_, __) async => throw StateError('Preview saved'),
          request: (_, __, ___) async =>
              throw StateError('Preview sent a request'));
      await tester.pumpWidget(ProviderScope(
          overrides: [
            bundledContentProvider.overrideWithValue(bundle),
            preferencesProvider.overrideWithValue(prefs),
            localeProvider.overrideWith((ref) => locale),
            organizedStoreProvider.overrideWithValue(store)
          ],
          child: MaterialApp(
              locale: Locale(locale),
              localizationsDelegates: appLocalizationDelegates,
              supportedLocales: AppL10n.supportedLocales,
              home: QuestEditor(initial: initial))));
      await tester.pumpAndSettle();
      final l = AppL10n.of(tester.element(find.byType(QuestEditor)));
      await tester.ensureVisible(find.text(l.orgPreview));
      await tester.tap(find.text(l.orgPreview));
      await tester.pumpAndSettle();
      expect(find.text(l.orgPreviewNotice), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  test(
      'rejoining restores further server progress without discarding queued work',
      () async {
    final data = <String, String>{};
    final store = OrganizedStore(
        owner: 'alice',
        currentOwner: () => 'alice',
        read: (key) => data[key],
        write: (key, value) async {
          data[key] = value;
          return true;
        },
        request: (_, __, ___) async => {
              'completed': ['a'],
              'snapshot': {}
            });
    await store.persist('code', {
      'local': [],
      'pending': [
        {'idempotency_key': 'pending'}
      ]
    });
    await store.join('code');
    expect(store.run('code')!['local'], ['a']);
    expect((store.run('code')!['pending']! as List).length, 1);
  });

  test('account switch discards a late download response', () async {
    var owner = 'alice';
    var writes = 0;
    final store = OrganizedStore(
        owner: owner,
        currentOwner: () => owner,
        read: (_) => null,
        write: (_, __) async {
          writes++;
          return true;
        },
        request: (_, __, ___) async {
          owner = 'bob';
          return {};
        });
    await expectLater(store.join('code'), throwsA(isA<ApiException>()));
    expect(writes, 0);
  });

  test('failed sync retains pending outcomes', () async {
    String? saved;
    final store = OrganizedStore(
        owner: 'alice',
        currentOwner: () => 'alice',
        read: (_) => saved,
        write: (_, value) async {
          saved = value;
          return true;
        },
        request: (_, __, ___) async => throw const ApiException('offline'));
    await store.persist('code', {
      'pending': [
        {'idempotency_key': 'event'}
      ]
    });
    await expectLater(store.sync('code'), throwsA(isA<ApiException>()));
    expect((store.run('code')!['pending']! as List).length, 1);
  });

  testWidgets(
      'downloaded solved task resumes and advances offline without a request',
      (tester) async {
    final bundle = BundledContent.fromJsonString(
        File('assets/content.json').readAsStringSync());
    final snapshot = {
      'title': {'ru': 'Квест', 'en': 'Quest'},
      'intro': {'ru': 'Начало', 'en': 'Start'},
      'task_ids': ['249-table'],
      'catalogue': bundle.expeditionDocument
    };
    final memory = <String, String>{};
    final store = OrganizedStore(
        owner: 'alice',
        currentOwner: () => 'alice',
        read: (key) => memory[key],
        write: (key, value) async {
          memory[key] = value;
          return true;
        },
        request: (_, __, ___) async =>
            throw StateError('Network used during play'));
    await store.persist('code', {
      'snapshot': snapshot,
      'local': [],
      'pending': [
        {'idempotency_key': 'event'}
      ],
      'checkpoint': {
        'step': 0,
        'solved': true,
        'puzzle': [2],
        'attempts': [],
        'ink': []
      }
    });
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(ProviderScope(
        overrides: [
          bundledContentProvider.overrideWithValue(bundle),
          preferencesProvider.overrideWithValue(prefs),
          organizedStoreProvider.overrideWithValue(store)
        ],
        child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppL10n.supportedLocales,
            home: OrganizedPlayer(code: 'code'))));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Next task'), 180);
    await tester.ensureVisible(find.text('Next task'));
    await tester.pumpAndSettle();
    expect(find.text('Next task').hitTestable(), findsOneWidget);
    await tester.tap(find.text('Next task'));
    await tester.pumpAndSettle();
    expect(store.run('code')!['local'], ['249-table']);
    expect((store.run('code')!['pending']! as List).length, 1);
    expect(jsonDecode(memory[store.key]!)['code']['checkpoint'], isNull);
  });
}
