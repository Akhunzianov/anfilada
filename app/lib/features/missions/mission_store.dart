import 'package:drift/drift.dart';

import '../../core/storage/database.dart';
import 'mission_models.dart';

class MissionStore {
  MissionStore(this.database, this.owner);
  final LocalDatabase database;
  final String owner;

  Future<MissionProgress> load(String id) async {
    final row = await (database.select(database.missionMemories)
          ..where((t) => t.owner.equals(owner) & t.missionId.equals(id)))
        .getSingleOrNull();
    return row == null
        ? const MissionProgress()
        : MissionProgress(
            step: row.step,
            found: row.found,
            completed: row.completed,
            trophyUnlocked: row.trophyUnlocked);
  }

  Future<void> save(String id, MissionProgress progress) async {
    await database.transaction(() async {
      final previous = await load(id);
      await database.into(database.missionMemories).insertOnConflictUpdate(
            MissionMemoriesCompanion.insert(
                owner: owner,
                missionId: id,
                step: Value(progress.step),
                found: Value(progress.found),
                completed: Value(progress.completed),
                trophyUnlocked: Value(previous.trophyUnlocked ||
                    progress.trophyUnlocked ||
                    progress.completed)),
          );
    });
  }
}
