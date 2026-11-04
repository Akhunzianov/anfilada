import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/app.dart';
import 'package:anfilada/core/api_client.dart';
import 'package:anfilada/core/api_client_stub.dart';

import 'fixtures.dart';

void main() {
  group('stub display name', () {
    test('a fresh user has no name — not the mascot\'s', () async {
      final api = StubApiClient(content: fixtureContent());
      expect((await api.getProfile()).displayName, isEmpty);
    });

    test('a name is trimmed and saved', () async {
      final api = StubApiClient(content: fixtureContent());
      await api.updateDisplayName('  Nina  ');
      expect((await api.getProfile()).displayName, 'Nina');
    });

    test('a blank name is refused', () {
      final api = StubApiClient(content: fixtureContent());
      expect(api.updateDisplayName('   '), throwsA(isA<ApiException>()));
    });
  });

  testWidgets('Vasily asks for a name on Home, then uses it everywhere',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(overrides: fixtureOverrides, child: const AnfiladaApp()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Представиться'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Nina');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Nina'), findsOneWidget);
    expect(find.text('Представиться'), findsNothing);

    await tester.tap(find.text('Профиль'));
    await tester.pumpAndSettle();
    expect(find.text('Nina'), findsOneWidget);
    await closeApp(tester);
  });
}
