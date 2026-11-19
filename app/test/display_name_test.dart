import 'package:material_ui/material_ui.dart';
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

  testWidgets('a name is optional and can be edited from the profile',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(overrides: fixtureOverrides, child: const AnfiladaApp()),
    );
    await tester.pumpAndSettle();

    await tester
        .ensureVisible(find.byKey(const ValueKey('story-location-home')));
    await tester.tap(find.byKey(const ValueKey('story-location-home')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('adventure-start')));
    await tester.tap(find.byKey(const ValueKey('adventure-start')));
    await tester.pumpAndSettle();
    await tester
        .ensureVisible(find.byKey(const ValueKey('vasily-intro-proceed')));
    await tester.tap(find.byKey(const ValueKey('vasily-intro-proceed')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('story-back')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Профиль'));
    await tester.tap(find.text('Профиль'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byTooltip('Изменить имя'), 150);
    await tester.tap(find.byTooltip('Изменить имя'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Nina');
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();
    expect(find.text('Nina'), findsOneWidget);
    await closeApp(tester);
  });
}
