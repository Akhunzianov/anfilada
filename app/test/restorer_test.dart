import 'package:anfilada/core/providers.dart';
import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:anfilada/features/profile/restoration.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'story_flow_test.dart' show openStoryApp;
import 'expedition_game_test.dart' show press;

void main() {
  for (final ru in [false, true]) {
    testWidgets(
        'restoration resumes offline, checks pieces and awards nothing ($ru)',
        (tester) async {
      tester.view.physicalSize = Size(ru ? 320 : 840, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final c = await openStoryApp(tester, expeditions: true, freshHome: true);
      addTearDown(c.dispose);
      c.read(localeProvider.notifier).state = ru ? 'ru' : 'en';
      GoRouter.of(tester.element(find.byType(StoryFrame))).go('/profile');
      await tester.pumpAndSettle();
      Future<void> tap(String key) => press(tester, find.byKey(ValueKey(key)));
      await press(tester, find.text(ru ? 'Ещё занятия' : 'More activities'));
      await tap('restorer');
      await tap('canvas-0');
      final board = find.byKey(const ValueKey('dust'));
      await tester.ensureVisible(board);
      await tester.drag(board, const Offset(85, 0));
      await tester.pumpAndSettle();
      final file = restorationFiles.first;
      final progress = restorationProvider(file);
      expect(c.read(progress).cleaned, isNotEmpty);
      final saved = c.read(progress).cleaned;
      await tap('workshop-back');
      c.invalidate(progress);
      await tester.pumpAndSettle();
      await tap('canvas-0');
      expect(c.read(progress).cleaned, saved);
      for (int i = 0;
          i < 10 &&
              find.byKey(const ValueKey('brush-row')).evaluate().isNotEmpty;
          i++) {
        await tap('brush-row');
      }
      await tap('tone-1');
      expect(c.read(progress).coloured, isFalse);
      await tap('tone-0');
      expect(c.read(progress).coloured, isTrue);
      for (int i = 0; i < 3; i++) {
        final target = c.read(progress).holes[i];
        await tap('piece-${(target + 1) % 12}');
        expect(c.read(progress).repaired, i);
        await tap('piece-$target');
      }
      await tap('compare');
      await tap('compare');
      await tap('workshop-back');
      expect(find.byKey(const ValueKey('finished-0')), findsOneWidget);
      expect(c.read(adventureGameProvider).events, isEmpty);
      await tap('canvas-0');
      await tap('replay');
      expect(c.read(progress).cleaned, isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
