import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

class ReviewMemories extends Table {
  TextColumn get owner => text()();
  TextColumn get cardId => text()();
  IntColumn get box => integer()
      .withDefault(const Constant(0))
      .check(const CustomExpression<bool>('box BETWEEN 0 AND 5'))();
  IntColumn get dueMilliseconds => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {owner, cardId};
}

class MissionMemories extends Table {
  TextColumn get owner => text()();
  TextColumn get missionId => text()();
  IntColumn get step => integer().withDefault(const Constant(0))();
  BoolColumn get found => boolean().withDefault(const Constant(false))();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  BoolColumn get trophyUnlocked =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {owner, missionId};
}

class StudioPieces extends Table {
  TextColumn get owner => text()();
  TextColumn get pieceId => text()();
  TextColumn get title => text()();
  TextColumn get document => text()();
  BoolColumn get isDraft => boolean().withDefault(const Constant(false))();
  IntColumn get updatedMilliseconds => integer()();

  @override
  Set<Column<Object>> get primaryKey => {owner, pieceId};
}

@DriftDatabase(tables: [ReviewMemories, MissionMemories, StudioPieces])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase([QueryExecutor? executor])
      : super(executor ??
            driftDatabase(
                name: 'anfilada',
                web: DriftWebOptions(
                    sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                    driftWorker: Uri.parse('drift_worker.js'))));

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration =>
      MigrationStrategy(onUpgrade: (m, from, to) async {
        if (from < 2) {
          await m.createTable(missionMemories);
        } else if (from < 3) {
          await m.addColumn(missionMemories, missionMemories.trophyUnlocked);
          await (update(missionMemories)
                ..where((t) => t.completed.equals(true)))
              .write(
                  const MissionMemoriesCompanion(trophyUnlocked: Value(true)));
        }
        if (from < 4) {
          await m.createTable(studioPieces);
        }
      });
}
