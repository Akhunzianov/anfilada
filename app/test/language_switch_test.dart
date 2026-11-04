import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/app.dart';

import 'fixtures.dart';

void main() {
  testWidgets('switching language on the profile relabels the app live',
      (tester) async {
    await tester.pumpWidget(
        ProviderScope(overrides: fixtureOverrides, child: const AnfiladaApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Профиль'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Язык'), 200);
    expect(find.text('Язык'), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Profile'), findsWidgets);
    expect(find.text('Explore'), findsOneWidget);
    await closeApp(tester);
  });
}
