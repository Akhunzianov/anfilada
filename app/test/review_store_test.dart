import 'dart:io';

import 'package:anfilada/core/storage/database.dart';
import 'package:anfilada/features/review/review_store.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 10, 5, 12);

  test('progress survives closing and reopening the SQLite database', () async {
    final directory = await Directory.systemTemp.createTemp('anfilada-review-');
    final file = File('${directory.path}/review.sqlite');
    final first = LocalDatabase(NativeDatabase(file));
    try {
      await ReviewStore(first, 'alice').record('card', correct: true, now: now);
    } finally {
      await first.close();
    }
    final second = LocalDatabase(NativeDatabase(file));
    try {
      final stored = await ReviewStore(second, 'alice').watch().first;
      expect(stored['card']?.box, 1);
      expect(stored['card']?.dueAt, now.add(const Duration(days: 1)));
    } finally {
      await second.close();
      await directory.delete(recursive: true);
    }
  });

  test('the same card has independent progress for different accounts',
      () async {
    final database = LocalDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final alice = ReviewStore(database, 'alice');
    final bob = ReviewStore(database, 'bob');
    await alice.record('card', correct: true, now: now);
    expect(await bob.watch().first, isEmpty);
    await bob.record('card', correct: false, now: now);
    expect((await alice.watch().first)['card']?.box, 1);
    expect((await bob.watch().first)['card']?.box, 0);
  });

  test('repeated answers do not advance future cards or postpone relearning',
      () async {
    final database = LocalDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final store = ReviewStore(database, 'alice');
    await Future.wait([
      for (var i = 0; i < 3; i++)
        store.record('known', correct: true, now: now),
    ]);
    expect((await store.watch().first)['known']?.box, 1);
    await store.record('missed', correct: false, now: now);
    await store.record('missed',
        correct: true, now: now.add(const Duration(minutes: 1)));
    final progress = (await store.watch().first)['missed'];
    expect(progress?.box, 0);
    expect(progress?.dueAt, now.add(const Duration(minutes: 10)));
    await store.record('known',
        correct: true, now: now.add(const Duration(days: 1)));
    expect((await store.watch().first)['known']?.dueAt,
        now.add(const Duration(days: 4)));
  });
}
