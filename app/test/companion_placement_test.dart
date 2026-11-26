import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/companion_interaction.dart';
import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'story_flow_test.dart' show openStoryApp;

void main() {
  for (final route in ['/rest', '/profile', '/room']) {
    testWidgets('greeting Vasily at $route never changes progress or wallet',
        (tester) async {
      final container = await openStoryApp(tester, expeditions: true);
      addTearDown(container.dispose);
      final router = GoRouter.of(tester.element(find.byType(StoryFrame)));
      router.go(route);
      await tester.pumpAndSettle();
      final game = container.read(adventureGameProvider);
      final home = container.read(storyProgressProvider(StoryLocation.home));
      final museum =
          container.read(storyProgressProvider(StoryLocation.museum));
      final profile = await container.read(profileProvider.future);
      final companion = find.byType(InteractiveVasily);
      expect(companion, findsOneWidget);
      await tester.ensureVisible(companion);
      await tester.tap(companion);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Purr-hello! Vasily waves a paw.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(container.read(adventureGameProvider).events, game.events);
      expect(container.read(adventureGameProvider).pending, game.pending);
      expect(container.read(adventureGameProvider).xp, game.xp);
      expect(container.read(adventureGameProvider).coins, game.coins);
      expect(container.read(storyProgressProvider(StoryLocation.home)), home);
      expect(
          container.read(storyProgressProvider(StoryLocation.museum)), museum);
      final after = await container.read(profileProvider.future);
      expect(after.xp, profile.xp);
      expect(after.coins, profile.coins);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    });
  }
}
