import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/app.dart';

void main() {
  testWidgets('switching language on the profile relabels the app live',
      (tester) async {
    await tester.pumpWidget(const ProviderScope(child: AnfiladaApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Профиль'));
    await tester.pumpAndSettle();
    expect(find.text('Язык'), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Profile'), findsWidgets);
    expect(find.text('Home'), findsOneWidget);
  });
}
