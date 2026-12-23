import 'dart:io';

import 'package:anfilada/core/bundled_content.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/tokens.dart';
import 'package:anfilada/design/companion_interaction.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:anfilada/features/expeditions/game_widgets.dart';
import 'package:anfilada/features/profile/profile_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

class _PendingGame extends AdventureGameController {
  @override
  AdventureGameState build() => const AdventureGameState(
        xp: 120,
        coins: 14,
        pending: [
          {'task_id': '249-table'}
        ],
        failed: true,
      );
}

Future<ProviderContainer> _open(WidgetTester tester,
    {String locale = 'en',
    double scale = 1,
    Brightness brightness = Brightness.light,
    Widget child = const AdventureGamePanel(),
    bool pending = false}) async {
  tester.view.physicalSize = const Size(320, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final container = ProviderContainer(overrides: [
    ...fixtureOverrides,
    bundledContentProvider.overrideWithValue(BundledContent.fromJsonString(
        File('assets/content.json').readAsStringSync())),
    localeProvider.overrideWith((ref) => locale),
    if (pending) adventureGameProvider.overrideWith(_PendingGame.new),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
          locale: Locale(locale),
          theme: buildAppTheme(brightness: brightness),
          localizationsDelegates: const [
            AppL10n.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppL10n.supportedLocales,
          home: MediaQuery(
              data: MediaQueryData(
                  size: const Size(320, 900),
                  textScaler: TextScaler.linear(scale),
                  disableAnimations: true),
              child: child is ProfileScreen
                  ? child
                  : Scaffold(
                      body: SingleChildScrollView(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: child))))));
  await tester.pumpAndSettle();
  return container;
}

void main() {
  testWidgets('profile starts with the wallet and keeps settings reachable',
      (tester) async {
    await _open(tester, child: const ProfileScreen());
    expect(find.textContaining('Guest progress stays'), findsOneWidget);
    final goal = find.byKey(const ValueKey('daily-goal-summary'));
    final name = find.byTooltip('Change name');
    expect(tester.getTopLeft(goal).dy, lessThan(tester.getTopLeft(name).dy));
    final language = find.text('English');
    await tester.ensureVisible(language);
    expect(language, findsOneWidget);
    expect(find.byKey(const ValueKey('profile-achievement-details')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets(
      'reward keeps XP visible and reveals earned discoveries on demand',
      (tester) async {
    final container = await _open(tester,
        scale: 2, child: const AdventureRewardNotice(taskId: '249-table'));
    await tester.runAsync(() => container
        .read(adventureGameProvider.notifier)
        .record('249-table', [2]));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('task-reward')), findsOneWidget);
    expect(find.text('First discovery · complete 1 new task'), findsNothing);
    final details = find.text('Discoveries and achievements');
    await tester.ensureVisible(details);
    await tester.tap(details);
    await tester.pumpAndSettle();
    expect(find.text('First discovery · complete 1 new task'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets(
      'wallet and today stay visible while optional goal details expand',
      (tester) async {
    await _open(tester);
    expect(find.textContaining('XP'), findsWidgets);
    expect(find.byKey(const ValueKey('daily-goal-summary')), findsOneWidget);
    expect(find.text('This week'), findsNothing);
    expect(find.textContaining('Every 100 XP'), findsNothing);
    final details = find.byKey(const ValueKey('reward-progress-details'));
    await tester.ensureVisible(details);
    await tester.tap(
        find.descendant(of: details, matching: find.text('How rewards work')));
    await tester.pumpAndSettle();
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('This month'), findsOneWidget);
    expect(find.textContaining('Every 100 XP'), findsOneWidget);
    await tester.tap(
        find.descendant(of: details, matching: find.text('How rewards work')));
    await tester.pumpAndSettle();
    expect(find.text('This week'), findsNothing);
    expect(find.byKey(const ValueKey('daily-goal-summary')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final locale in ['ru', 'en']) {
    for (final brightness in Brightness.values) {
      testWidgets('whole profile is readable at 200% $locale $brightness',
          (tester) async {
        await _open(tester,
            locale: locale,
            scale: 2,
            brightness: brightness,
            child: const ProfileScreen());
        final l10n = await AppL10n.delegate.load(Locale(locale));
        final companion = find.byType(InteractiveVasily);
        await tester.ensureVisible(companion);
        await tester.tap(companion);
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text(l10n.pixelVasilyWave), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      });

      testWidgets('pending sync remains visible at 200% $locale $brightness',
          (tester) async {
        final container = await _open(tester,
            locale: locale, scale: 2, brightness: brightness, pending: true);
        final l10n = await AppL10n.delegate.load(Locale(locale));
        expect(find.text(l10n.expPending), findsOneWidget);
        expect(find.text(l10n.expSyncRetry), findsOneWidget);
        final details = find.byKey(const ValueKey('reward-progress-details'));
        await tester.ensureVisible(details);
        await tester.tap(find.descendant(
            of: details, matching: find.text(l10n.expProgressDetails)));
        await tester.pumpAndSettle();
        expect(find.text(l10n.expWeekly), findsOneWidget);
        expect(container.read(adventureGameProvider).pending, hasLength(1));
        expect(container.read(adventureGameProvider).xp, 120);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
