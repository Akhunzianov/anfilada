import 'dart:io';

import 'package:anfilada/core/storage/database.dart';
import 'package:anfilada/features/studio/data/studio_store.dart';
import 'package:anfilada/features/studio/domain/studio_document.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test(
      'v3 migration preserves reviews and trophies; gallery survives reopening',
      () async {
    final directory = await Directory.systemTemp.createTemp('anfilada-studio-');
    final file = File('${directory.path}/studio.sqlite');
    final old = sqlite3.open(file.path);
    old.execute(
        'CREATE TABLE review_memories (owner TEXT NOT NULL, card_id TEXT NOT NULL, box INTEGER NOT NULL DEFAULT 0, due_milliseconds INTEGER, PRIMARY KEY(owner, card_id))');
    old.execute(
        "INSERT INTO review_memories VALUES ('alice','review',4,123456)");
    old.execute(
        'CREATE TABLE mission_memories (owner TEXT NOT NULL, mission_id TEXT NOT NULL, step INTEGER NOT NULL DEFAULT 0, found INTEGER NOT NULL DEFAULT 0, completed INTEGER NOT NULL DEFAULT 0, trophy_unlocked INTEGER NOT NULL DEFAULT 0, PRIMARY KEY(owner, mission_id))');
    old.execute(
        "INSERT INTO mission_memories VALUES ('alice','vasily-seal',3,0,1,1)");
    old.execute('PRAGMA user_version = 3');
    old.close();
    var database = LocalDatabase(NativeDatabase(file));
    try {
      final store = StudioStore(database, 'alice');
      expect(await store.loadDraft(), isNull);
      final document = StudioDocument.empty().copyWith(
          title: 'Quiet night',
          objects: [
            const StudioObject(id: 'book', kind: StudioKind.book, x: .5, y: .6)
          ]);
      await store.saveDraft(document);
      await store.save('art-1', document);
      expect(
          (await database.select(database.reviewMemories).get()).single.box, 4);
      expect(
          (await database.select(database.missionMemories).get())
              .single
              .trophyUnlocked,
          isTrue);
      await database.close();
      database = LocalDatabase(NativeDatabase(file));
      expect((await StudioStore(database, 'alice').loadDraft())!.title,
          'Quiet night');
      expect(
          (await StudioStore(database, 'alice').gallery())
              .single
              .document
              .objects
              .single
              .kind,
          StudioKind.book);
      expect(await StudioStore(database, 'bob').gallery(), isEmpty);
      await StudioStore(database, 'bob').delete('art-1');
      expect((await StudioStore(database, 'alice').gallery()).length, 1);
    } finally {
      await database.close();
      await directory.delete(recursive: true);
    }
  });
}
