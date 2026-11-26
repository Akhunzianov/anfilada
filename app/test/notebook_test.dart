import 'package:anfilada/features/expeditions/game_controller.dart';
import 'package:anfilada/features/expeditions/notebook.dart';
import 'package:anfilada/features/story/application/story_progress.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'story_flow_test.dart' show openStoryApp;

void main() {
  testWidgets(
      'discoveries unlock only from completed tasks, persist, and complete a collection',
      (tester) async {
    final container = await openStoryApp(tester, expeditions: true);
    addTearDown(container.dispose);
    final catalogue = container.read(adventureCatalogueProvider);
    expect(container.read(notebookEntriesProvider), isEmpty);
    final journal = container.read(adventureGameProvider.notifier);
    await tester.runAsync(() async {
      final task = catalogue.task('home-breakfast-hunt')!;
      final answers = [
        for (final target
            in (task['targets']! as List<Object?>).cast<Map<String, Object?>>())
          for (final axis in [0, 1])
            ((((target['rect']! as List<Object?>)[axis]! as num) +
                        ((target['rect']! as List<Object?>)[axis + 2]!
                            as num)) *
                    500)
                .round()
      ];
      await journal.record('home-breakfast-hunt', answers);
    });
    await tester.pumpAndSettle();
    expect(container.read(notebookEntriesProvider),
        containsAll(['lemon', 'cup', 'crab']));
    expect(journal.lastReceipt!.collections, isEmpty);
    await tester
        .runAsync(() => journal.record('postcard-museum-portrait', [1]));
    await tester.pumpAndSettle();
    expect(
        catalogue.completeCollections(container.read(notebookEntriesProvider)),
        contains('details'));
    expect(journal.lastReceipt!.collections, contains('details'));
    container.invalidate(adventureGameProvider);
    expect(container.read(notebookEntriesProvider),
        containsAll(['lemon', 'cup', 'crab', 'glove']));
    expect(container.read(storyProgressProvider(StoryLocation.home)).step, 0);
    await tester.pumpWidget(const SizedBox());
  });
}
