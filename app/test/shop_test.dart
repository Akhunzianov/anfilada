import 'package:anfilada/l10n/localization_delegates.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/core/api_client.dart';
import 'package:anfilada/core/api_client_stub.dart';
import 'package:anfilada/core/models.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/shop/shop_providers.dart';
import 'package:anfilada/features/shop/shop_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';

import 'fixtures.dart';

/// Two physical check-ins: 20 coins.
Future<void> _earnTwentyCoins(ApiClient api) => api.syncVisits([
      for (final (i, hall) in ['demo.hall.1', 'demo.hall.2'].indexed)
        OutboxEvent(
          hallSlug: hall,
          mode: VisitMode.physical,
          occurredAt: DateTime(2026),
          idempotencyKey: 'earn-$i',
          answer: '3',
        ),
    ]);

void main() {
  group('stub shop rules', () {
    test('buying without enough coins is refused', () async {
      final api = StubApiClient(content: fixtureContent());
      expect(
        api.buyItem('vasily.bow', idempotencyKey: 'buy-1'),
        throwsA(isA<ApiException>()
            .having((e) => e.code, 'code', 'insufficient_coins')),
      );
    });

    test('a replayed purchase charges once', () async {
      final api = StubApiClient(content: fixtureContent());
      await _earnTwentyCoins(api);

      await api.buyItem('vasily.bow', idempotencyKey: 'buy-1');
      final shop = await api.buyItem('vasily.bow', idempotencyKey: 'buy-1');

      expect(shop.coins, 10);
    });

    test('an item not owned cannot be equipped', () {
      expect(StubApiClient(content: fixtureContent()).equipItem('vasily.crown'),
          throwsA(isA<ApiException>()));
    });
  });

  test('buying and wearing an outfit shows on the profile', () async {
    final container = ProviderContainer(overrides: fixtureOverrides);
    addTearDown(container.dispose);
    await _earnTwentyCoins(container.read(apiClientProvider));

    expect(await container.read(buyItemProvider)('vasily.crown'),
        ShopOutcome.notEnoughCoins);
    expect(
        await container.read(buyItemProvider)('vasily.bow'), ShopOutcome.done);
    expect(await container.read(equipItemProvider)('vasily.bow'),
        ShopOutcome.done);

    final profile = await container.read(profileProvider.future);
    expect(profile.equippedSkin, 'vasily.bow');
    expect(profile.coins, 10);
  });

  testWidgets('the wardrobe lists every outfit with its price', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: fixtureOverrides,
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: appLocalizationDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: ShopScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final name in ['Wearing', 'Bow', 'Top hat', 'Crown']) {
      await tester.scrollUntilVisible(find.text(name), 180);
      expect(find.text(name), findsOneWidget);
    }
    expect(find.text('Buy for 200'), findsOneWidget);
  });
}
