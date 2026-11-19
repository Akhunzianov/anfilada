import 'package:anfilada/l10n/localization_delegates.dart';
import 'package:anfilada/core/models.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/tokens.dart';
import 'package:anfilada/features/quests/photo_screen.dart';
import 'package:anfilada/features/quests/photo_controller.dart';
import 'package:anfilada/features/review/copy_controller.dart';
import 'package:anfilada/features/review/copy_screen.dart';
import 'package:anfilada/features/review/review_providers.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures.dart';

Widget localized(Widget screen) => MaterialApp(
      theme: buildAppTheme(),
      locale: const Locale('en'),
      localizationsDelegates: appLocalizationDelegates,
      supportedLocales: AppL10n.supportedLocales,
      home: screen,
    );

void main() {
  testWidgets('copy mode refuses an empty visited deck', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...fixtureOverrides,
          reviewDeckProvider.overrideWith((ref) async => []),
        ],
        child: localized(const CopyScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('copy-canvas')), findsNothing);
    expect(find.text('Copy a painting'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'copy drawing survives closing and reopening with hidden reference',
    (tester) async {
      const picture = Picture(
        asset: 'assets/pictures/rembrandt-flora.jpg',
        caption: 'Fixture painting',
        author: 'Fixture',
        license: 'Fixture',
        sourceUrl: 'https://example.org',
      );
      final container = ProviderContainer(
        overrides: [
          ...fixtureOverrides,
          localeProvider.overrideWith((ref) => 'en'),
          copyReferenceRatioProvider.overrideWith((ref, asset) async => 1),
          reviewDeckProvider.overrideWith(
            (ref) async => [
              const ReviewCard(
                id: 'one',
                hallSlug: 'demo.hall.1',
                prompt: 'Fixture',
                answerYear: 1700,
                rangeStart: 1600,
                rangeEnd: 1800,
                picture: picture,
              ),
            ],
          ),
        ],
      );
      addTearDown(container.dispose);
      Future<void> open() async {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: localized(const CopyScreen()),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Fixture painting'));
        await tester.pumpAndSettle();
      }

      await open();
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(find.byType(Image), findsNothing);
      final canvas = find.byKey(const ValueKey('copy-canvas'));
      await tester.ensureVisible(canvas);
      await tester.drag(canvas, const Offset(60, 20));
      await tester.pumpAndSettle();
      expect(
        container
            .read(copyControllerProvider(picture.asset))
            .requireValue
            .strokes,
        hasLength(1),
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await open();
      expect(
        container
            .read(copyControllerProvider(picture.asset))
            .requireValue
            .strokes,
        hasLength(1),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
      'photo search gives a description without revealing the answer image',
      (tester) async {
    const picture = Picture(
        asset: 'assets/pictures/rembrandt-flora.jpg',
        caption: 'Secret answer',
        author: 'Fixture',
        license: 'Fixture',
        sourceUrl: 'https://example.org');
    const hall = Hall(
        slug: 'demo.hall.1',
        number: '254',
        position: 1,
        title: 'Hall',
        blurb: '',
        visited: false,
        sourceUrl: 'https://example.org');
    await tester.pumpWidget(ProviderScope(overrides: [
      ...fixtureOverrides,
      photoTargetsProvider.overrideWith((ref, slug) => [
            const PhotoTarget(picture, hall,
                description: 'Find a woman holding flowers.')
          ]),
    ], child: localized(const PhotoQuestScreen(courseSlug: 'demo.course'))));
    await tester.pumpAndSettle();
    expect(find.text('Find a woman holding flowers.'), findsOneWidget);
    expect(find.text('Secret answer'), findsNothing);
    expect(find.byType(Image), findsNothing);
    await tester.tap(find.text('Find a woman holding flowers.'));
    await tester.pumpAndSettle();
    expect(find.text('Find a woman holding flowers.'), findsOneWidget);
    expect(find.text('Secret answer'), findsNothing);
    expect(find.byType(Image), findsNothing);
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));

  testWidgets('photo quests on unsupported desktop show explanation', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: fixtureOverrides,
        child: localized(const PhotoQuestScreen(courseSlug: 'demo.course')),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Photo capture is available on Android'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  }, variant: const TargetPlatformVariant({TargetPlatform.windows}));
}
