import 'package:anfilada/l10n/localization_delegates.dart';
import 'dart:convert';
import 'dart:io';

import 'package:anfilada/core/bundled_content.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/core/router.dart';
import 'package:anfilada/core/session.dart';
import 'package:anfilada/core/storage/database.dart';
import 'package:anfilada/core/storage/providers.dart';
import 'package:anfilada/features/missions/mission_models.dart';
import 'package:anfilada/features/missions/mission_providers.dart';
import 'package:anfilada/features/missions/mission_screen.dart';
import 'package:anfilada/features/missions/mission_store.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const id = 'vasily-seal';
ProviderContainer containerForMission(
        {bool failSave = false, bool failLoad = false}) =>
    ProviderContainer(overrides: [
      bundledContentProvider.overrideWithValue(BundledContent.fromJsonString(
          File('assets/content.json').readAsStringSync())),
      localDatabaseProvider.overrideWith((ref) {
        final db = LocalDatabase(NativeDatabase.memory());
        ref.onDispose(db.close);
        return db;
      }),
      localeProvider.overrideWith((ref) => 'en'),
      if (failLoad)
        missionStoreProvider.overrideWith((ref) => FailLoadStore(
            ref.watch(localDatabaseProvider), ref.watch(missionOwnerProvider))),
      if (failSave)
        missionStoreProvider.overrideWith((ref) => FailOnceStore(
            ref.watch(localDatabaseProvider), ref.watch(missionOwnerProvider))),
    ]);

class FailOnceStore extends MissionStore {
  FailOnceStore(super.database, super.owner);
  bool fail = true;
  @override
  Future<void> save(String id, MissionProgress progress) async {
    if (fail) {
      fail = false;
      throw StateError('Disk unavailable');
    }
    await super.save(id, progress);
  }
}

class FailLoadStore extends MissionStore {
  FailLoadStore(super.database, super.owner);
  bool fail = true;
  @override
  Future<MissionProgress> load(String id) async {
    if (fail) {
      fail = false;
      throw StateError('Read failed');
    }
    return super.load(id);
  }
}

Future<void> mountMission(WidgetTester tester, ProviderContainer container,
    {double textScale = 1}) async {
  await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!),
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: const MissionScreen(id: id))));
  await tester.runAsync(() async {
    await container.read(missionProgressProvider(id).future);
  });
  await tester.pumpAndSettle();
}

Future<void> closeMission(
    WidgetTester tester, ProviderContainer container) async {
  await tester.pumpWidget(const SizedBox.shrink());
  container.dispose();
  await tester.pumpAndSettle();
}

Future<void> press(WidgetTester tester, Finder finder) async {
  await Scrollable.ensureVisible(tester.element(finder), alignment: .5);
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    await tester.tap(finder);
    await Future<void>.delayed(const Duration(milliseconds: 30));
  });
  await tester.pumpAndSettle();
}

void main() {
  test(
      'failed replay save keeps the finished mission and allows another attempt',
      () async {
    final container = containerForMission(failSave: true);
    addTearDown(container.dispose);
    await MissionStore(container.read(localDatabaseProvider), 'demo')
        .save(id, const MissionProgress(step: 3, completed: true));
    final subscription =
        container.listen(missionProgressProvider(id), (_, __) {});
    final errors = container.listen(missionWriteErrorProvider(id), (_, __) {});
    addTearDown(subscription.close);
    addTearDown(errors.close);
    await container.read(missionProgressProvider(id).future);
    final controller = container.read(missionProgressProvider(id).notifier);
    expect(await controller.restart(), isFalse);
    expect(container.read(missionProgressProvider(id)).requireValue.completed,
        isTrue);
    expect(
        container.read(missionProgressProvider(id)).requireValue.trophyUnlocked,
        isTrue);
    expect(container.read(missionWriteErrorProvider(id)), isTrue);
    expect(await controller.restart(), isTrue);
    expect(container.read(missionWriteErrorProvider(id)), isFalse);
  });

  testWidgets(
      'Play again navigates to the first clue and album remains available',
      (tester) async {
    final container = containerForMission();
    await tester.runAsync(() => container
        .read(missionStoreProvider)
        .save(id, const MissionProgress(step: 3, completed: true)));
    final router =
        buildRouter(needsSignIn: () => false, initialLocation: '/home');
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppL10n.supportedLocales)));
    router.go('/mission/$id/album');
    await tester.pump();
    await tester.runAsync(() async {
      await container.read(missionProgressProvider(id).future);
    });
    await tester.pumpAndSettle();
    expect(find.text('Museum detective seal'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Play again'), 150);
    await press(tester, find.text('Play again'));
    expect(find.text('A clue in the hand'), findsOneWidget);
    expect(container.read(missionProgressProvider(id)).requireValue.completed,
        isFalse);
    await press(tester, find.byType(BackButton));
    await tester.runAsync(() async {
      await container.read(missionProgressProvider(id).future);
    });
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Museum detective seal'), 200);
    await press(tester, find.text('Museum detective seal'));
    expect(find.text('Museum detective seal'), findsOneWidget);
    expect(container.read(missionProgressProvider(id)).requireValue.completed,
        isFalse);
    await closeMission(tester, container);
    router.dispose();
  });
  test('replaying clears the checkpoint but preserves the earned trophy',
      () async {
    final container = containerForMission();
    addTearDown(container.dispose);
    await container
        .read(missionStoreProvider)
        .save(id, const MissionProgress(step: 3, completed: true));
    final subscription =
        container.listen(missionProgressProvider(id), (_, __) {});
    addTearDown(subscription.close);
    await container.read(missionProgressProvider(id).future);
    final controller = container.read(missionProgressProvider(id).notifier);
    expect(await controller.restart(), isTrue);
    final progress = container.read(missionProgressProvider(id)).requireValue;
    expect(progress.step, 0);
    expect(progress.completed, isFalse);
    expect(progress.trophyUnlocked, isTrue);
    await controller.discover();
    await controller.next();
    container.invalidate(missionProgressProvider(id));
    final restored = await container.read(missionProgressProvider(id).future);
    expect(restored.step, 1);
    expect(restored.trophyUnlocked, isTrue);
    expect(container.read(outboxProvider).pending, isEmpty);
  });
  testWidgets('album opened as a root route returns to Home', (tester) async {
    final container = containerForMission();
    final router =
        buildRouter(needsSignIn: () => false, initialLocation: '/home');
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppL10n.supportedLocales)));
    router.go('/missions');
    await tester.pump();
    await tester.runAsync(() async {
      await container.read(missionProgressProvider(id).future);
    });
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(MissionEntry), findsOneWidget);
    await closeMission(tester, container);
    router.dispose();
  });
  testWidgets('loading and read error allow retry without losing the mission',
      (tester) async {
    final container = containerForMission(failLoad: true);
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppL10n.supportedLocales,
            home: MissionScreen(id: id))));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.runAsync(() async {
      await expectLater(
          container.read(missionProgressProvider(id).future), throwsStateError);
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not open'), findsOneWidget);
    await press(tester, find.text('Try again'));
    await tester.runAsync(() async {
      await container.read(missionProgressProvider(id).future);
    });
    await tester.pumpAndSettle();
    expect(find.text('A clue in the hand'), findsOneWidget);
    await closeMission(tester, container);
  });
  testWidgets('mission fits a narrow screen with enlarged text and hints',
      (tester) async {
    tester.view.physicalSize = const Size(360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = containerForMission();
    await mountMission(tester, container, textScale: 1.6);
    await tester.scrollUntilVisible(find.text("Vasily's hint"), 250);
    await press(tester, find.text("Vasily's hint"));
    await tester.pumpAndSettle();
    expect(find.textContaining('bottom right corner'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await closeMission(tester, container);
  });

  testWidgets('unknown mission shows an empty state', (tester) async {
    final container = containerForMission();
    await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: appLocalizationDelegates,
            supportedLocales: AppL10n.supportedLocales,
            home: MissionScreen(id: 'missing'))));
    await tester.pumpAndSettle();
    expect(find.text('No quests here yet'), findsOneWidget);
    await closeMission(tester, container);
  });

  test('bundled mission has three different tasks and follows live locale', () {
    final container = containerForMission();
    addTearDown(container.dispose);
    final mission =
        container.read(missionsProvider).firstWhere((m) => m.id == id);
    expect(mission.steps.map((s) => s.kind).toSet(),
        {MissionKind.spot, MissionKind.restore, MissionKind.observe});
    expect(mission.steps.every((s) => s.quest.picture != null), isTrue);
    container.read(localeProvider.notifier).state = 'ru';
    expect(container.read(missionsProvider).firstWhere((m) => m.id == id).title,
        'Дело о пропавшей печати');
  });

  test('cannot skip clues, double-discover, or unlock with wrong combination',
      () async {
    final container = containerForMission();
    addTearDown(container.dispose);
    final subscription =
        container.listen(missionProgressProvider(id), (_, __) {});
    addTearDown(subscription.close);
    await container.read(missionProgressProvider(id).future);
    final controller = container.read(missionProgressProvider(id).notifier);
    final mission =
        container.read(missionsProvider).firstWhere((m) => m.id == id);
    expect(await controller.next(), isFalse);
    expect(await controller.finish([1, 0, 2], mission), isFalse);
    for (var i = 0; i < 3; i++) {
      expect(await controller.discover(), isTrue);
      expect(await controller.discover(), isFalse);
      expect(await controller.next(), isTrue);
    }
    expect(await controller.finish([0, 1, 2], mission), isFalse);
    expect(await controller.finish([1, 0, 2], mission), isTrue);
    expect(await controller.finish([1, 0, 2], mission), isFalse);
    expect((await container.read(missionStoreProvider).load(id)).completed,
        isTrue);
  });

  test('failed save keeps checkpoint and can be retried', () async {
    final container = containerForMission(failSave: true);
    addTearDown(container.dispose);
    final sub = container.listen(missionProgressProvider(id), (_, __) {});
    final errorSub =
        container.listen(missionWriteErrorProvider(id), (_, __) {});
    addTearDown(sub.close);
    addTearDown(errorSub.close);
    await container.read(missionProgressProvider(id).future);
    final controller = container.read(missionProgressProvider(id).notifier);
    expect(await controller.discover(), isFalse);
    expect(container.read(missionProgressProvider(id)).requireValue.found,
        isFalse);
    expect(container.read(missionWriteErrorProvider(id)), isTrue);
    expect(await controller.next(), isFalse);
    expect(await controller.discover(), isTrue);
    expect(container.read(missionWriteErrorProvider(id)), isFalse);
  });

  test('account switch loads its own checkpoint without changing other account',
      () async {
    final container = containerForMission();
    addTearDown(container.dispose);
    final sub = container.listen(missionProgressProvider(id), (_, __) {});
    addTearDown(sub.close);
    await container.read(missionProgressProvider(id).future);
    await container.read(missionProgressProvider(id).notifier).discover();
    final subject = base64Url.encode(utf8.encode('{"sub":"bob"}'));
    container.read(sessionProvider.notifier).state = AuthSession(
        accessToken: 'header.$subject.signature', refreshToken: 'refresh');
    expect((await container.read(missionProgressProvider(id).future)).found,
        isFalse);
    container.read(sessionProvider.notifier).state = null;
    expect((await container.read(missionProgressProvider(id).future)).found,
        isTrue);
  });

  testWidgets(
      'complete mission with wrong tries, image restoration and combination',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = containerForMission();
    await mountMission(tester, container);
    final image = find.byKey(const ValueKey('mission-spot-image'));
    await tester.ensureVisible(image);
    final rect = tester.getRect(image);
    await tester
        .tapAt(rect.topLeft + Offset(rect.width * .1, rect.height * .1));
    await tester.pumpAndSettle();
    expect(find.textContaining('unlimited tries'), findsOneWidget);
    await tester.runAsync(() async {
      await tester
          .tapAt(rect.topLeft + Offset(rect.width * .85, rect.height * .9));
      await Future<void>.delayed(const Duration(milliseconds: 30));
    });
    await tester.pumpAndSettle();
    expect(find.text('Clue added to your notebook!'), findsOneWidget);
    await press(tester, find.text('Follow the next clue'));
    await press(tester, find.text('Check the painting'));
    expect(find.textContaining('unlimited tries'), findsOneWidget);
    await press(tester, find.byKey(const ValueKey('strip-down-0')));
    await press(tester, find.byKey(const ValueKey('strip-down-1')));
    await press(tester, find.text('Check the painting'));
    await press(tester, find.text('Follow the next clue'));
    await press(tester, find.text('A drum'));
    await press(tester, find.text('A violin'));
    await press(tester, find.text('Open the secret box'));
    for (final label in ['Glove', 'Glasses', 'Violin']) {
      await press(tester, find.widgetWithText(OutlinedButton, label));
    }
    await press(
        tester, find.widgetWithText(FilledButton, 'Open the secret box'));
    expect(find.textContaining('unlimited tries'), findsOneWidget);
    await press(tester, find.text('Start the combination again'));
    for (final label in ['Glasses', 'Glove', 'Violin']) {
      await press(tester, find.widgetWithText(OutlinedButton, label));
    }
    await press(
        tester, find.widgetWithText(FilledButton, 'Open the secret box'));
    expect(find.text('Museum detective seal'), findsOneWidget);
    expect(container.read(missionProgressProvider(id)).requireValue.completed,
        isTrue);
    container.invalidate(missionProgressProvider(id));
    await tester.runAsync(() async {
      await container.read(missionProgressProvider(id).future);
    });
    await tester.pumpAndSettle();
    expect(find.text('Museum detective seal'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await closeMission(tester, container);
  });
}
