import 'package:anfilada/l10n/localization_delegates.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/features/visit/map_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';

import 'fixtures.dart';

Future<void> _pumpMap(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: fixtureOverrides,
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: appLocalizationDelegates,
        supportedLocales: AppL10n.supportedLocales,
        home: MapScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('tapping a course hall checks in from the map', (tester) async {
    await _pumpMap(tester);
    expect(find.text('254'), findsOneWidget);

    await tester.tap(find.text('254'));
    await tester.pumpAndSettle();
    expect(find.text('254 · Demo hall one'), findsOneWidget);

    await tester.tap(find.text('Visit virtually'));
    await tester.pumpAndSettle();
    expect(find.text('Checked in'), findsOneWidget);

    await tester.tap(find.text('254'));
    await tester.pumpAndSettle();
    expect(find.text('Visited'), findsWidgets);
    expect(find.text('Visit virtually'), findsNothing);
  });

  testWidgets('a hall no course visits says so', (tester) async {
    await _pumpMap(tester);

    await tester.tap(find.text('999'));
    await tester.pumpAndSettle();

    expect(find.text('Hall 999'), findsOneWidget);
    expect(find.text('No course visits this hall yet.'), findsOneWidget);
  });

  testWidgets(
      'a physical check-in from the map asks the question and records it',
      (tester) async {
    await _pumpMap(tester);

    await tester.tap(find.text('254'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check in'));
    await tester.pumpAndSettle();
    expect(find.text('How many windows?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '3');
    await tester.tap(find.widgetWithText(FilledButton, 'Check in'));
    await tester.pumpAndSettle();

    expect(find.text('How many windows?'), findsNothing);
    expect(find.text('Checked in'), findsOneWidget);
  });
}
