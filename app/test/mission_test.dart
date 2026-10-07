import 'dart:io';

import 'package:anfilada/core/storage/database.dart';
import 'package:anfilada/features/missions/mission_models.dart';
import 'package:anfilada/features/missions/mission_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test(
      'v2 migration preserves earned trophies but does not grant unfinished ones',
      () async {
    final directory = await Directory.systemTemp.createTemp('mission-v2-');
    final file = File('${directory.path}/progress.sqlite');
    final old = sqlite3.open(file.path);
    old.execute(
        'CREATE TABLE review_memories (owner TEXT NOT NULL, card_id TEXT NOT NULL, box INTEGER NOT NULL DEFAULT 0, due_milliseconds INTEGER NULL, PRIMARY KEY (owner, card_id))');
    old.execute(
        'CREATE TABLE mission_memories (owner TEXT NOT NULL, mission_id TEXT NOT NULL, step INTEGER NOT NULL DEFAULT 0, found INTEGER NOT NULL DEFAULT 0, completed INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (owner, mission_id))');
    old.execute(
        "INSERT INTO mission_memories VALUES ('alice', 'seal', 3, 0, 1), ('bob', 'seal', 1, 1, 0)");
    old.execute('PRAGMA user_version = 2');
    old.close();
    final database = LocalDatabase(NativeDatabase(file));
    try {
      final alice = await MissionStore(database, 'alice').load('seal');
      final bob = await MissionStore(database, 'bob').load('seal');
      expect(alice.trophyUnlocked, isTrue);
      expect(bob.trophyUnlocked, isFalse);
      expect(bob.step, 1);
      expect(bob.found, isTrue);
      await MissionStore(database, 'alice')
          .save('seal', const MissionProgress());
      final restarted = await MissionStore(database, 'alice').load('seal');
      expect(restarted.completed, isFalse);
      expect(restarted.trophyUnlocked, isTrue);
    } finally {
      await database.close();
      await directory.delete(recursive: true);
    }
  });
  test('v1 database migrates without losing review history', () async {
    final directory =
        await Directory.systemTemp.createTemp('mission-migration-');
    final file = File('${directory.path}/progress.sqlite');
    final old = sqlite3.open(file.path);
    old.execute(
        'CREATE TABLE review_memories (owner TEXT NOT NULL, card_id TEXT NOT NULL, box INTEGER NOT NULL DEFAULT 0 CHECK (box BETWEEN 0 AND 5), due_milliseconds INTEGER NULL, PRIMARY KEY (owner, card_id))');
    old.execute("INSERT INTO review_memories VALUES ('demo', 'card', 2, 1000)");
    old.execute('PRAGMA user_version = 1');
    old.close();
    final database = LocalDatabase(NativeDatabase(file));
    try {
      await MissionStore(database, 'demo')
          .save('seal', const MissionProgress(found: true));
      final review = await database.select(database.reviewMemories).getSingle();
      expect(review.box, 2);
      expect(review.dueMilliseconds, 1000);
      expect((await MissionStore(database, 'demo').load('seal')).found, isTrue);
    } finally {
      await database.close();
      await directory.delete(recursive: true);
    }
  });
  test('hotspot uses inclusive normalized image coordinates', () {
    const target = MissionTarget(left: .7, top: .8, right: .95, bottom: 1);
    expect(target.contains(.7, .8), isTrue);
    expect(target.contains(.95, 1), isTrue);
    expect(target.contains(.69, .9), isFalse);
  });

  test('mission checkpoint and trophy survive reopening, isolated by owner',
      () async {
    final directory = await Directory.systemTemp.createTemp('mission-test-');
    final file = File('${directory.path}/progress.sqlite');
    var database = LocalDatabase(NativeDatabase(file));
    try {
      var store = MissionStore(database, 'alice');
      await store.save('seal', const MissionProgress(step: 1, found: true));
      await database.close();
      database = LocalDatabase(NativeDatabase(file));
      store = MissionStore(database, 'alice');
      final restored = await store.load('seal');
      expect(restored.step, 1);
      expect(restored.found, isTrue);
      expect((await MissionStore(database, 'bob').load('seal')).step, 0);
      await store.save('seal', const MissionProgress(step: 3, completed: true));
      expect((await store.load('seal')).completed, isTrue);
      await store.save('seal', const MissionProgress(step: 1));
      await database.close();
      database = LocalDatabase(NativeDatabase(file));
      final replay = await MissionStore(database, 'alice').load('seal');
      expect(replay.step, 1);
      expect(replay.completed, isFalse);
      expect(replay.trophyUnlocked, isTrue);
    } finally {
      await database.close();
      await directory.delete(recursive: true);
    }
  });
}
