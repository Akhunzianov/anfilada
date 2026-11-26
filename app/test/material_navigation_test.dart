import 'package:anfilada/core/router.dart';
import 'package:anfilada/features/story/presentation/story_entry.dart';
import 'package:anfilada/features/visit/map_screen.dart';
import 'package:anfilada/features/visit/hermitage_screen.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';

void main() {
  testWidgets('modern Material pages preserve map navigation and normal back',
      (tester) async {
    final router =
        buildRouter(needsSignIn: () => false, initialLocation: '/where');
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
        overrides: fixtureOverrides,
        child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppL10n.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppL10n.supportedLocales)));
    await tester.pumpAndSettle();

    final opening = find.byType(LocationChoiceScreen);
    expect(ModalRoute.of(tester.element(opening))?.settings,
        isA<MaterialPage<void>>());
    router.go('/hermitage');
    await tester.pumpAndSettle();
    final museum = find.byType(HermitageScreen);
    expect(ModalRoute.of(tester.element(museum))?.settings,
        isA<MaterialPage<void>>());
    final opened = router.push<void>('/map');
    await tester.pumpAndSettle();
    final map = find.byType(MapScreen);
    expect(map, findsOneWidget);
    expect(ModalRoute.of(tester.element(map))?.settings,
        isA<MaterialPage<void>>());
    expect(find.byType(BackButton), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await opened;
    expect(map, findsNothing);
    expect(museum, findsOneWidget);
    expect(router.canPop(), isFalse);
    expect(tester.takeException(), isNull);
    await closeApp(tester);
  });
}
