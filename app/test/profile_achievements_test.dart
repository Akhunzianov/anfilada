import 'package:anfilada/features/missions/mission_models.dart';
import 'package:anfilada/features/missions/mission_store.dart';
import 'package:anfilada/core/storage/database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'profile trophies remain unlocked after mission replay and isolate owners',
    () async {
      final database = LocalDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final store = MissionStore(database, 'one');
      await store.save('seal', const MissionProgress(completed: true));
      await store.save('seal', const MissionProgress());
      expect(await store.trophies(), {'seal'});
      expect(
        await MissionStore(database, 'two').trophies(),
        isEmpty,
      );
    },
  );
}
