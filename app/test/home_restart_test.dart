import 'package:anfilada/design/story_widgets.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'story_flow_test.dart' show openStoryApp, press;

void main() {
  testWidgets(
      'Home restart preserves museum progress, persists, and can be undone',
      (tester) async {
    final c = await openStoryApp(tester);
    addTearDown(c.dispose);
    await c
        .read(storyProgressProvider(StoryLocation.home).notifier)
        .write(const StoryCheckpoint(step: 3));
    await c
        .read(storyProgressProvider(StoryLocation.museum).notifier)
        .write(const StoryCheckpoint(step: 2));
    final router = GoRouter.of(tester.element(find.byType(StoryFrame)));
    router.go('/adventures/home');
    await tester.pumpAndSettle();
    await press(tester, find.byKey(const ValueKey('home-restart')));
    await press(tester, find.byKey(const ValueKey('home-restart-confirm')));
    expect(c.read(storyProgressProvider(StoryLocation.home)).step, 0);
    expect(c.read(storyProgressProvider(StoryLocation.museum)).step, 2);
    c.invalidate(storyProgressProvider(StoryLocation.home));
    expect(c.read(storyProgressProvider(StoryLocation.home)).step, 0);
    final l10n = AppL10n.of(tester.element(find.byType(StoryFrame)));
    await tester.tap(find.text(l10n.homeRestartUndo));
    await tester.pumpAndSettle();
    expect(c.read(storyProgressProvider(StoryLocation.home)).step, 3);
    expect(c.read(storyProgressProvider(StoryLocation.museum)).step, 2);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
