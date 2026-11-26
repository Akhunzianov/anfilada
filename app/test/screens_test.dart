import 'package:anfilada/l10n/localization_delegates.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/features/auth/auth_screen.dart';
import 'package:anfilada/core/models.dart';
import 'package:anfilada/features/battles/battle_setup_screen.dart';
import 'package:anfilada/features/battles/battles_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';

import 'fixtures.dart';

Future<void> _pump(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: fixtureOverrides,
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: appLocalizationDelegates,
        supportedLocales: AppL10n.supportedLocales,
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sign-up asks for a name, sign-in does not', (tester) async {
    await _pump(tester, const AuthScreen());
    expect(find.text('Your name'), findsNothing);
    expect(find.text('Email'), findsOneWidget);

    await tester.tap(find.text('Create account').first);
    await tester.pumpAndSettle();

    expect(find.text('Your name'), findsOneWidget);
    expect(find.text('At least 8 characters'), findsOneWidget);
  });

  testWidgets('the battles hub offers both modes and explains the server',
      (tester) async {
    await _pump(tester, const BattlesScreen());
    expect(find.text('Live battle'), findsOneWidget);
    expect(find.text('Take turns'), findsOneWidget);
    expect(
        find.text('Battles need the game server running on the local network.'),
        findsOneWidget);
  });

  testWidgets('a new battle picks the museum, then the theme', (tester) async {
    await _pump(tester, const BattleSetupScreen(mode: BattleMode.live));
    expect(find.text('1. Choose a museum'), findsOneWidget);
    expect(find.text('The Hermitage'), findsOneWidget);
    expect(find.text('2. Choose a theme'), findsOneWidget);
    expect(find.textContaining('Демо-курс'), findsOneWidget,
        reason: 'course text follows the app language, Russian by default');

    await tester.tap(find.text('Start the battle'));
    await tester.pumpAndSettle();
    expect(
        find.text('Battles need the game server running on the local network.'),
        findsOneWidget,
        reason: 'the demo client refuses, and the child is told why');
  });
}
