import 'package:drift/drift.dart';

import '../../core/storage/database.dart';
import 'review_schedule.dart';

class ReviewStore {
  const ReviewStore(this.database, this.owner);

  final LocalDatabase database;
  final String owner;

  Stream<Map<String, ReviewProgress>> watch() => (database
          .select(database.reviewMemories)
        ..where((row) => row.owner.equals(owner)))
      .watch()
      .map((rows) => {
            for (final row in rows)
              if (row.dueMilliseconds case final due?)
                row.cardId: ReviewProgress(
                    box: row.box,
                    dueAt:
                        DateTime.fromMillisecondsSinceEpoch(due, isUtc: true)),
          });

  Future<Set<String>> unlocked() async => {
        for (final row in await (database.select(database.reviewMemories)
              ..where((row) => row.owner.equals(owner)))
            .get())
          row.cardId,
      };

  Future<void> unlock(Iterable<String> cardIds) async {
    final ids = cardIds.toList();
    if (ids.isEmpty) return;
    await database.batch((batch) {
      batch.insertAll(
          database.reviewMemories,
          [
            for (final cardId in ids)
              ReviewMemoriesCompanion.insert(owner: owner, cardId: cardId),
          ],
          mode: InsertMode.insertOrIgnore);
    });
  }

  Future<void> record(String cardId,
          {required bool correct, required DateTime now}) =>
      database.transaction(() async {
        final row = await (database.select(database.reviewMemories)
              ..where(
                  (row) => row.owner.equals(owner) & row.cardId.equals(cardId)))
            .getSingleOrNull();
        final due = row?.dueMilliseconds;
        final previous = row == null || due == null
            ? null
            : ReviewProgress(
                box: row.box,
                dueAt: DateTime.fromMillisecondsSinceEpoch(due, isUtc: true));
        // Relearning within one session must not jump through several day-long intervals.
        if (previous != null && !previous.isDue(now)) return;
        final progress =
            ReviewProgress.afterAnswer(previous, correct: correct, now: now);
        await database.into(database.reviewMemories).insertOnConflictUpdate(
            ReviewMemoriesCompanion.insert(
                owner: owner,
                cardId: cardId,
                box: Value(progress.box),
                dueMilliseconds: Value(progress.dueAt.millisecondsSinceEpoch)));
      });
}
