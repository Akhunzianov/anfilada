import 'dart:io';
import 'dart:convert';
import 'package:anfilada/core/api_client_stub.dart';
import 'package:anfilada/core/bundled_content.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/expeditions/activity_calendar.dart';
import 'package:anfilada/features/expeditions/game_model.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:anfilada/l10n/localization_delegates.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

BundledContent bundle() => BundledContent.fromJsonString(
    File('assets/content.json').readAsStringSync());
Map<String, Object?> event(DateTime day, String key) => {
      'task_id': '249-table',
      'answers': [2],
      'occurred_at': day.toUtc().toIso8601String(),
      'idempotency_key': key,
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
      'active-day rewards survive restart and never reissue after gaps or replay',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final content = bundle();
    final api = StubApiClient(content: content, preferences: prefs);
    final now = DateTime.now().toUtc();
    final events = [
      for (var i = 0; i < 7; i++)
        event(now.subtract(Duration(days: i * 2)), 'day-$i')
    ];
    final state = await api.syncAdventureEvents(events);
    expect(state['active_day_rewards'], [3, 7]);
    expect(state['coins'], 74);
    final restored = StubApiClient(content: content, preferences: prefs);
    final replay = await restored.syncAdventureEvents([...events, ...events]);
    expect(replay['coins'], 74);
    expect(replay['xp'], 330);
    expect(
        gameTotals(AdventureCatalogue(content.expeditionDocument), events)
            .coins,
        74);
  });

  for (final locale in ['ru', 'en']) {
    testWidgets('calendar fits a small phone in $locale with pending days',
        (tester) async {
      tester.view.physicalSize = const Size(320, 850);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final now = DateTime.now().toUtc();
      final pending = [
        for (var i = 0; i < 3; i++)
          event(now.subtract(Duration(days: i)), 'pending-$i')
      ];
      SharedPreferences.setMockInitialValues({
        'anfilada.adventure.game.demo': jsonEncode({
          'events': pending,
          'pending': pending,
          'xp': 0,
          'coins': 0,
          'active_day_rewards': []
        }),
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(ProviderScope(
          overrides: [
            bundledContentProvider.overrideWithValue(bundle()),
            preferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
              locale: Locale(locale),
              localizationsDelegates: appLocalizationDelegates,
              supportedLocales: AppL10n.supportedLocales,
              home: const MediaQuery(
                  data: MediaQueryData(textScaler: TextScaler.linear(1.5)),
                  child: Scaffold(
                      body:
                          SingleChildScrollView(child: ActivityCalendar()))))));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('active-calendar')), findsOneWidget);
      expect(find.byKey(const ValueKey('active-milestone-3')), findsOneWidget);
      expect(find.byKey(const ValueKey('active-milestone-7')), findsOneWidget);
      final l10n = AppL10n.of(tester.element(find.byType(ActivityCalendar)));
      expect(find.text(l10n.expPending), findsWidgets);
      expect(find.text(l10n.activeRewardReceived), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
