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

@DriftDatabase(tables: [ReviewMemories])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase([QueryExecutor? executor])
      : super(executor ??
            driftDatabase(
                name: 'anfilada',
                web: DriftWebOptions(
                    sqlite3Wasm: Uri.parse('sqlite3.wasm'),
                    driftWorker: Uri.parse('drift_worker.js'))));

  @override
  int get schemaVersion => 1;
}
