import 'package:anfilada/l10n/localization_delegates.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anfilada/core/api_client_stub.dart';
import 'package:anfilada/core/models.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/features/quests/quest_play_screen.dart';
import 'package:anfilada/features/quests/quest_providers.dart';
import 'package:anfilada/l10n/app_localizations.dart';

import 'fixtures.dart';

OutboxEvent _solve(String key, int answer) => OutboxEvent(
      kind: OutboxKind.quest,
      hallSlug: 'demo.hall.1',
      mode: VisitMode.physical,
      occurredAt: DateTime(2026),
      idempotencyKey: key,
      questId: 'find-the-crab',
      answerIndex: answer,
    );

void main() {
  group('stub quest rules', () {
    test('a right answer is accepted and rewarded once', () async {
      final api = StubApiClient(content: fixtureContent());

      final results = await api.syncVisits([_solve('q1', 0)]);
      await api.syncVisits([_solve('q2', 0)]);

      expect(results['q1'], isTrue);
      expect(await api.getSolvedQuestIds(), {'find-the-crab'});
      expect((await api.getProfile()).xp, 25,
          reason: 'solving the same quest again must not pay twice');
    });

    test('a wrong answer is rejected and pays nothing', () async {
      final api = StubApiClient(content: fixtureContent());
      final results = await api.syncVisits([_solve('q1', 2)]);
      expect(results['q1'], isFalse);
      expect((await api.getProfile()).xp, 0);
    });
  });

  group('answering a quest', () {
    test('wrong, then right: solved and synced', () async {
      final container = ProviderContainer(overrides: fixtureOverrides);
      addTearDown(container.dispose);
      final quest = container.read(questProvider('find-the-crab'))!;

      expect(await container.read(answerQuestProvider)(quest, 1),
          QuestOutcome.wrong);
      expect(await container.read(answerQuestProvider)(quest, 0),
          QuestOutcome.solved);

      await container.read(solvedQuestIdsServerProvider.future);
      expect(container.read(solvedQuestIdsProvider), contains('find-the-crab'));
      expect((await container.read(profileProvider.future)).xp, 25);
    });

    test('offline: counts as solved at once and syncs later', () async {
      final container = ProviderContainer(overrides: fixtureOverrides);
      addTearDown(container.dispose);
      await container.read(setDemoOfflineProvider)(true);
      final quest = container.read(questProvider('find-the-crab'))!;

      expect(await container.read(answerQuestProvider)(quest, 0),
          QuestOutcome.savedOffline);
      expect(container.read(solvedQuestIdsProvider), contains('find-the-crab'));

      final result = await container.read(setDemoOfflineProvider)(false);
      expect(result.accepted, 1);
      expect((await container.read(profileProvider.future)).xp, 25);
    });
  });

  testWidgets('a wrong pick nudges, the right one unlocks the story',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: fixtureOverrides,
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: appLocalizationDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: QuestPlayScreen(questId: 'find-the-crab'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
        find.text('Find the crab. What fell over next to it?'), findsOneWidget);

    await tester.tap(find.text('A cat'));
    await tester.pumpAndSettle();
    expect(find.text('Almost! Look closer 🧐'), findsOneWidget);

    await tester.tap(find.text('A golden cup'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Hooray'), findsOneWidget);
    expect(find.text('Crabs were a luxury.'), findsOneWidget);
  });
}
