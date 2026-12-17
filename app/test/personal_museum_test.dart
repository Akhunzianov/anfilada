import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/profile/museum_state.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'story_flow_test.dart' show openStoryApp;
import 'expedition_game_test.dart' show press;

void main() {
  testWidgets(
      'Russian small screen, wrong answer and home play leave passport empty',
      (tester) async {
    tester.view.physicalSize = const Size(320, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = await openStoryApp(tester, expeditions: true);
    addTearDown(container.dispose);
    container.read(localeProvider.notifier).state = 'ru';
    GoRouter.of(tester.element(find.byType(StoryFrame))).go('/profile');
    await tester.pumpAndSettle();
    await press(tester, find.text('Мой музей'));
    await tester.enterText(find.byType(TextFormField), 'Моя коллекция');
    await tester.pumpAndSettle();
    expect(container.read(museumProvider).name, 'Моя коллекция');
    await tester.tap(find.byType(BackButton).hitTestable());
    await tester.pumpAndSettle();
    await press(tester, find.text('Василий ошибается'));
    final round = container.read(labelsProvider);
    expect(round.guess, isNot(round.pictures.first));
    await press(tester, find.text(round.guess.caption));
    expect(container.read(labelsProvider).score, 0);
    expect(find.text(round.pictures.first.caption), findsOneWidget);
    await tester.tap(find.byType(BackButton).hitTestable());
    await tester.pumpAndSettle();
    final home = container
        .read(adventureGameProvider.notifier)
        .record('home-palette', [0, 1, 2]);
    await tester.pump(const Duration(seconds: 1));
    await home;
    await tester.pumpAndSettle();
    await press(tester, find.text('Паспорт путешественника'));
    expect(container.read(stampsProvider), isEmpty);
    expect(container.read(museumPicturesProvider), hasLength(4));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets(
      'guest can curate, reload, correct labels and collect real stamps',
      (tester) async {
    final container =
        await openStoryApp(tester, expeditions: true, freshHome: true);
    addTearDown(container.dispose);
    GoRouter.of(tester.element(find.byType(StoryFrame))).go('/profile');
    await tester.pumpAndSettle();
    await press(tester, find.text('My museum'));
    expect(container.read(museumPicturesProvider), hasLength(3));
    expect(find.byKey(const ValueKey('frame-5')), findsOneWidget);
    await press(tester, find.byKey(const ValueKey('frame-0')));
    await press(tester, find.byKey(const ValueKey('frame-4')));
    final layout = container.read(museumProvider);
    expect(layout.slots[0], isNull);
    expect(layout.slots[4], isNotNull);
    container.invalidate(museumProvider);
    expect(container.read(museumProvider).slots, layout.slots);
    await tester.tap(find.byType(BackButton).hitTestable());
    await tester.pumpAndSettle();
    await press(tester, find.text('Vasily gets it wrong'));
    for (var i = 0; i < 3; i++) {
      final round = container.read(labelsProvider);
      await press(tester, find.text(round.pictures[round.index].caption));
      await press(tester, find.byKey(const ValueKey('next-label')));
    }
    expect(find.text('3 / 3'), findsOneWidget);
    expect(container.read(adventureGameProvider).events, isEmpty);
    await tester.tap(find.byType(BackButton).hitTestable());
    await tester.pumpAndSettle();
    await press(tester, find.text('Traveller’s passport'));
    expect(find.byKey(const ValueKey('stamp-249')), findsNothing);
    final visit = container
        .read(adventureGameProvider.notifier)
        .record('postcard-museum-portrait', [1]);
    await tester.pump(const Duration(seconds: 1));
    await visit;
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('stamp-249')), findsOneWidget);
    expect(container.read(museumPicturesProvider), hasLength(4));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
