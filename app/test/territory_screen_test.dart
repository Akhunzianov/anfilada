import 'package:anfilada/l10n/localization_delegates.dart';
import 'dart:io';

import 'package:anfilada/core/bundled_content.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/tokens.dart';
import 'package:anfilada/features/battles/territory/territory_providers.dart';
import 'package:anfilada/features/battles/territory/territory_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final width in [390.0, 1280.0]) {
    testWidgets('training selection, reveal and next at width $width',
        (tester) async {
      tester.view.physicalSize = Size(width, 950);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer(overrides: [
        bundledContentProvider.overrideWithValue(BundledContent.fromJsonString(
            File('assets/content.json').readAsStringSync())),
        localeProvider.overrideWith((ref) => 'en'),
        territoryClockProvider.overrideWithValue(() => 0),
      ]);
      var disposed = false;
      addTearDown(() {
        if (!disposed) container.dispose();
      });
      await tester.pumpWidget(UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
              theme: buildAppTheme(),
              locale: const Locale('en'),
              localizationsDelegates: appLocalizationDelegates,
              supportedLocales: AppL10n.supportedLocales,
              home: const TerritoryPracticeScreen())));
      await tester.tap(find.text('Challenge Vasily'));
      await tester.pump();
      final target = container.read(territoryPracticeProvider).game!.target;
      final confirm = find.byKey(const ValueKey('territory-confirm'));
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      final room = find.byKey(ValueKey('territory-room-$target'));
      await tester.ensureVisible(room);
      await tester.pump();
      await tester.tap(room);
      await tester.pump();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
      await tester.ensureVisible(confirm);
      await tester.pump();
      await tester.tap(confirm);
      await tester.pump();
      expect(container.read(territoryPracticeProvider).game!.resolved, isTrue);
      expect(find.text('You claimed the room!'), findsOneWidget);
      expect(find.text('Copy official panorama link'), findsOneWidget);
      final next = find.text('Next interior');
      await tester.scrollUntilVisible(next, 200);
      await tester.pump();
      await tester.tap(next);
      await tester.pump();
      expect(container.read(territoryPracticeProvider).game!.index, 1);
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.pumpWidget(const SizedBox());
      container.dispose();
      disposed = true;
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('deadline resolves once and disposal stops the clock',
      (tester) async {
    var milliseconds = 0;
    final container = ProviderContainer(overrides: [
      bundledContentProvider.overrideWithValue(BundledContent.fromJsonString(
          File('assets/content.json').readAsStringSync())),
      territoryClockProvider.overrideWithValue(() => milliseconds),
    ]);
    final subscription =
        container.listen(territoryPracticeProvider, (_, __) {});
    final notifier = container.read(territoryPracticeProvider.notifier);
    notifier.start();
    milliseconds = 15000;
    await tester.pump(const Duration(milliseconds: 100));
    final game = container.read(territoryPracticeProvider).game!;
    expect(game.resolved, isTrue);
    expect(game.history.single.guess, isNull);
    notifier.answer(game.target);
    expect(container.read(territoryPracticeProvider).game, same(game));
    subscription.close();
    container.dispose();
    await tester.pump(const Duration(seconds: 30));
    expect(tester.takeException(), isNull);
  });
}
