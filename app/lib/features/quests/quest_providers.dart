import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models.dart';
import '../../core/api_client.dart';
import '../../core/providers.dart';

final questsProvider = Provider.family<List<Quest>, String>(
  (ref, courseSlug) => ref
      .watch(bundledContentProvider)
      .quests(courseSlug, ref.watch(localeProvider)),
);

final questProvider = Provider.family<Quest?, String>(
  (ref, questId) => ref
      .watch(bundledContentProvider)
      .quest(questId, ref.watch(localeProvider)),
);

enum QuestOutcome { solved, savedOffline, wrong, storageFailed }

/// Checks an answer and, if right, records the solve in the outbox and syncs. The
/// answer ships with the content so a child gets instant feedback; the server checks
/// it again before awarding anything.
final answerQuestProvider = Provider<Future<QuestOutcome> Function(Quest, int)>(
  (ref) => (quest, index) async {
    if (index != quest.answerIndex) return QuestOutcome.wrong;
    final outbox = ref.read(outboxProvider);
    final event = outbox.recordQuest(quest: quest, answerIndex: index);
    try {
      await outbox.persist();
    } on ApiException {
      return QuestOutcome.storageFailed;
    }
    ref.read(pendingVisitsProvider.notifier).state = outbox.pending;
    await ref.read(syncOutboxProvider)();
    return outbox.pending.contains(event)
        ? QuestOutcome.savedOffline
        : QuestOutcome.solved;
  },
);

/// Options already tried and found wrong on this visit to a quest.
final questWrongTriesProvider =
    StateProvider.autoDispose.family<Set<int>, String>((ref, questId) => {});
