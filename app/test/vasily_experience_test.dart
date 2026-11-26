import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/shop/shop_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'fixtures.dart';
import 'story_flow_test.dart' show openStoryApp;

void main() {
  testWidgets('Vasily welcomes the player before either location is selected',
      (tester) async {
    final container = await openStoryApp(tester);
    addTearDown(container.dispose);
    expect(find.byKey(const ValueKey('vasily-opening')), findsOneWidget);
    expect(find.byKey(const ValueKey('story-location-museum')), findsOneWidget);
    expect(find.byKey(const ValueKey('story-location-home')), findsOneWidget);
  });

  testWidgets('trying on an unowned outfit never purchases or equips it',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
        overrides: fixtureOverrides,
        child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppL10n.localizationsDelegates,
            supportedLocales: AppL10n.supportedLocales,
            home: ShopScreen())));
    await tester.pumpAndSettle();
    final container =
        ProviderScope.containerOf(tester.element(find.byType(ShopScreen)));
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('shop-preview-vasily.top_hat')), 160);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
        find.byKey(const ValueKey('shop-preview-vasily.top_hat')));
    await tester.tap(find.byKey(const ValueKey('shop-preview-vasily.top_hat')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('shop-fitting-vasily.top_hat')),
        findsOneWidget);
    final shop = await container.read(apiClientProvider).getShop();
    expect(shop.coins, 0);
    expect(shop.equipped, 'vasily.default');
    expect(shop.items.any((item) => item.owned), isFalse);
    await closeApp(tester);
  });
}
