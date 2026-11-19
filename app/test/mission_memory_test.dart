import 'package:anfilada/l10n/localization_delegates.dart';
import 'package:anfilada/features/missions/mission_memory.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/missions/mission_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:anfilada/features/missions/mission_providers.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/semantics.dart';

import 'mission_flow_test.dart' show containerForMission, closeMission, press;

void main() {
  test('both missions have independent content and localised trophies', () {
    final container = containerForMission();
    addTearDown(container.dispose);
    final missions = container.read(missionsProvider);
    expect(missions.length, 2);
    final memory = missions.firstWhere((m) => m.id == 'vasily-memory');
    expect(memory.steps.map((s) => s.fragments.length), [3, 4, 6]);
    expect(memory.trophy, 'Night gallery star');
    container.read(localeProvider.notifier).state = 'ru';
    expect(
        container
            .read(missionsProvider)
            .firstWhere((m) => m.id == memory.id)
            .trophy,
        'Звезда ночной галереи');
  });

  testWidgets(
      'full memory mission retries a failed write and retains its own trophy',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = containerForMission(failSave: true);
    const id = 'vasily-memory';
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppL10n.supportedLocales,
            home: MissionScreen(id: id))));
    await tester.runAsync(() async {
      await container.read(missionProgressProvider(id).future);
    });
    await tester.pumpAndSettle();
    for (final total in [3, 4, 6]) {
      for (var pair = 0; pair < total; pair++) {
        for (var copy = 0; copy < 2; copy++) {
          await press(tester, find.byKey(ValueKey('memory-card-$pair-$copy')));
        }
      }
      await press(tester, find.text('Collect the symbol'));
      if (total == 3) {
        expect(find.textContaining('Could not save'), findsOneWidget);
        expect(find.text('Pairs found: 3 / 3'), findsOneWidget);
        await press(tester, find.text('Collect the symbol'));
      }
      expect(find.text('Clue added to your notebook!'), findsOneWidget);
      await press(
          tester,
          find.text(
              total == 6 ? 'Open the secret box' : 'Follow the next clue'));
    }
    for (final label in ['Moon', 'Star', 'Paw']) {
      await press(tester, find.widgetWithText(OutlinedButton, label));
    }
    await press(
        tester, find.widgetWithText(FilledButton, 'Open the secret box'));
    expect(find.text('Night gallery star'), findsOneWidget);
    container.invalidate(missionProgressProvider(id));
    await tester.runAsync(() async {
      final saved = await container.read(missionProgressProvider(id).future);
      expect(saved.trophyUnlocked, isTrue);
      expect(saved.completed, isTrue);
      final other =
          await container.read(missionStoreProvider).load('vasily-seal');
      expect(other.step, 0);
      expect(other.trophyUnlocked, isFalse);
    });
    await tester.pumpAndSettle();
    expect(find.text('Night gallery star'), findsOneWidget);
    expect(container.read(outboxProvider).pending, isEmpty);
    expect(tester.takeException(), isNull);
    await closeMission(tester, container);
  });

  testWidgets(
      'memory cards fit narrow screens with large text and hidden images',
      (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = containerForMission();
    final step = container
        .read(missionsProvider)
        .firstWhere((m) => m.id == 'vasily-memory')
        .steps
        .last;
    await tester.pumpWidget(MaterialApp(
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!),
        locale: const Locale('en'),
        localizationsDelegates: appLocalizationDelegates,
        supportedLocales: AppL10n.supportedLocales,
        home: Scaffold(
            body: SingleChildScrollView(
                child:
                    MissionMemory(step: step, onSolved: () async => true)))));
    expect(find.byType(Image), findsNothing);
    await press(tester, find.byKey(const ValueKey('memory-card-5-0')));
    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
    await closeMission(tester, container);
  });

  testWidgets('memory rejects self-pairs, keeps matches and retries saving',
      (tester) async {
    final semantics = tester.ensureSemantics();
    final container = containerForMission();
    final step = container
        .read(missionsProvider)
        .firstWhere((m) => m.id == 'vasily-memory')
        .steps
        .first;
    var saves = 0;
    await tester.pumpWidget(MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: appLocalizationDelegates,
        supportedLocales: AppL10n.supportedLocales,
        home: Scaffold(
            body: SingleChildScrollView(
                child: MissionMemory(
                    step: step, onSolved: () async => ++saves > 1)))));
    Finder card(int pair, int copy) =>
        find.byKey(ValueKey('memory-card-$pair-$copy'));
    expect(
        tester
            .getSemantics(card(0, 0))
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isTrue);
    await press(tester, card(0, 0));
    await press(tester, card(0, 0));
    expect(find.text('Pairs found: 0 / 3'), findsOneWidget);
    await press(tester, card(1, 0));
    expect(find.text('Try another pair'), findsOneWidget);
    await press(tester, find.text('Try another pair'));
    for (var pair = 0; pair < 3; pair++) {
      await press(tester, card(pair, 0));
      await press(tester, card(pair, 1));
    }
    expect(find.text('Pairs found: 3 / 3'), findsOneWidget);
    expect(
        tester
            .getSemantics(card(0, 0))
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isFalse);
    await press(tester, find.text('Collect the symbol'));
    expect(saves, 1);
    await press(tester, find.text('Collect the symbol'));
    expect(saves, 2);
    expect(tester.takeException(), isNull);
    semantics.dispose();
    await closeMission(tester, container);
  });
}
