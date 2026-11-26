import 'package:anfilada/features/auth/recovery_screen.dart';
import 'package:anfilada/features/leaderboard/leaderboard_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:anfilada/l10n/localization_delegates.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FixedLeaderboard extends LeaderboardController {
  FixedLeaderboard(this.value);
  final AsyncValue<Map<String, Object?>?> value;
  @override
  AsyncValue<Map<String, Object?>?> build() => value;
}

void main() {
  for (final language in ['ru', 'en']) {
    for (final value in <AsyncValue<Map<String, Object?>?>>[
      const AsyncData(null),
      const AsyncLoading(),
      AsyncError(StateError('offline'), StackTrace.empty),
      const AsyncData({
        'own': {'rank': 3, 'xp': 25},
        'entries': [
          {
            'rank': 1,
            'display_name': 'Test player',
            'xp': 100,
            'is_self': false
          }
        ]
      }),
    ]) {
      testWidgets('leaderboard renders ${value.runtimeType} in $language',
          (tester) async {
        await tester.pumpWidget(ProviderScope(
            overrides: [
              leaderboardProvider.overrideWith(() => FixedLeaderboard(value)),
            ],
            child: MaterialApp(
                locale: Locale(language),
                localizationsDelegates: appLocalizationDelegates,
                supportedLocales: AppL10n.supportedLocales,
                home: const LeaderboardScreen())));
        await tester.pump();
        expect(tester.takeException(), isNull);
        if (value.valueOrNull != null) {
          expect(find.text('Test player'), findsOneWidget);
        }
      });
    }
    testWidgets('password recovery fields fit a phone in $language',
        (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(ProviderScope(
          child: MaterialApp(
              locale: Locale(language),
              localizationsDelegates: appLocalizationDelegates,
              supportedLocales: AppL10n.supportedLocales,
              home: const RecoveryScreen())));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    });
  }
}
