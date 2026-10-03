import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/features/auth/auth_screen.dart';
import 'package:anfilada/features/battles/battles_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';

import 'fixtures.dart';

Future<void> _pump(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: fixtureOverrides,
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppL10n.localizationsDelegates,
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

    await tester.tap(find.text('Live battle'));
    await tester.pumpAndSettle();
    expect(
        find.text('Battles need the game server running on the local network.'),
        findsNWidgets(2),
        reason: 'the demo client refuses, and the child is told why');
  });
}
