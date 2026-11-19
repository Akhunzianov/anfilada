import 'package:anfilada/l10n/localization_delegates.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/battles/practice_providers.dart';
import 'package:anfilada/features/battles/practice_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

Future<void> _pump(WidgetTester tester, ProviderContainer container) async {
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: const MaterialApp(
      locale: Locale('en'),
      localizationsDelegates: appLocalizationDelegates,
      supportedLocales: AppL10n.supportedLocales,
      home: PracticeScreen(),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an offline practice match finishes without awarding profile XP',
      (tester) async {
    final container = ProviderContainer(overrides: fixtureOverrides);
    addTearDown(container.dispose);
    await container.read(setDemoOfflineProvider)(true);
    await _pump(tester, container);
    await tester.tap(find.text('Challenge the cat'));
    await tester.pump();
    expect(find.text('Round 1 of 4'), findsOneWidget);

    final notifier = container.read(practiceProvider.notifier);
    while (!container.read(practiceProvider).match!.finished) {
      notifier.answer(container.read(practiceProvider).match!.current.answer);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Next'));
      await tester.tap(find.text('Next'));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.text('Round by round'), findsOneWidget);
    expect((await container.read(profileProvider.future)).xp, 0);
    expect((await container.read(profileProvider.future)).coins, 0);
    expect(container.read(outboxProvider).pending, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('timeout reveals the answer and pauses until Next is pressed',
      (tester) async {
    var now = DateTime(2026, 10, 5);
    final container = ProviderContainer(overrides: [
      ...fixtureOverrides,
      practiceClockProvider.overrideWithValue(() => now),
    ]);
    addTearDown(container.dispose);
    await _pump(tester, container);
    await tester.tap(find.text('Challenge the cat'));
    await tester.pump();
    now = now.add(const Duration(seconds: 21));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.text('Time is up! The correct answer:'), findsOneWidget);
    expect(container.read(practiceProvider).match!.lastResult!.points, 0);
    await tester.pump(const Duration(seconds: 30));
    expect(container.read(practiceProvider).match!.index, 0);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
