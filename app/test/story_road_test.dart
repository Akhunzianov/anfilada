import 'package:anfilada/l10n/localization_delegates.dart';
import 'dart:convert';
import 'dart:io';
import 'package:anfilada/design/tokens.dart';
import 'package:anfilada/features/story/domain/story.dart';
import 'package:anfilada/features/story/presentation/story_road.dart';
import 'package:anfilada/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

StoryAdventure story() {
  final bundle = jsonDecode(File('assets/content.json').readAsStringSync())
      as Map<String, Object?>;
  final docs =
      (bundle['stories']! as List<Object?>).cast<Map<String, Object?>>();
  return StoryAdventure.fromJson(
      docs.firstWhere((d) => d['location'] == 'museum'), 'en');
}

void main() {
  test('the road represents tasks rather than introductions and endings', () {
    final levels = story().levels(const StoryCheckpoint());
    expect(levels, hasLength(7));
    expect(levels.first.status, StoryLevelStatus.current);
    expect(levels.skip(1).every((l) => l.status == StoryLevelStatus.locked),
        isTrue);
  });
  test('a solved task is checked immediately and the next task becomes current',
      () {
    final levels = story().levels(const StoryCheckpoint(step: 1, solved: true));
    expect(levels[0].status, StoryLevelStatus.done);
    expect(levels[1].status, StoryLevelStatus.current);
    expect(levels[2].status, StoryLevelStatus.locked);
  });
  test(
      'wrong attempts cannot complete a level and the ending checks every task',
      () {
    expect(
        story()
            .levels(const StoryCheckpoint(step: 1, attempts: [0]))
            .first
            .status,
        StoryLevelStatus.current);
    expect(
        story()
            .levels(StoryCheckpoint(step: story().steps.length))
            .every((l) => l.status == StoryLevelStatus.done),
        isTrue);
  });
  for (final width in [360.0, 1366.0]) {
    testWidgets('the road updates from real progress at width $width',
        (tester) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Widget view(StoryCheckpoint checkpoint) => MaterialApp(
          theme: buildAppTheme(),
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: Scaffold(
              body: SingleChildScrollView(
                  child: SizedBox(
                      width: width < 900 ? width : 320,
                      child:
                          StoryRoad(story: story(), checkpoint: checkpoint)))));
      await tester.pumpWidget(view(const StoryCheckpoint()));
      await tester.pumpAndSettle();
      expect(
          find.byKey(const ValueKey('story-level-1-current')), findsOneWidget);
      await tester
          .pumpWidget(view(const StoryCheckpoint(step: 1, solved: true)));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('story-level-1-done')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('story-level-2-current')), findsOneWidget);
      final trail = tester.getRect(find
          .descendant(
              of: find.byKey(const ValueKey('story-road')),
              matching: find.byType(Stack))
          .first);
      for (final key in ['1-done', '2-current', '3-locked', '4-locked']) {
        final marker = tester.getRect(find.byKey(ValueKey('story-level-$key')));
        expect(trail.contains(marker.topLeft), isTrue);
        expect(trail.contains(marker.bottomRight), isTrue);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
