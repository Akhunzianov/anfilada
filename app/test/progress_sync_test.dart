import 'package:anfilada/core/progress_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('each response is durable and rejected events stop retrying', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final journal = ProgressJournal(preferences: prefs, owner: 'one');
    await journal.record('photo', 'a', 80);
    await journal.record('photo', 'b', 90);
    final keys = journal.pending.map((e) => e['idempotency_key']).toList();
    await journal.acknowledge([
      {'idempotency_key': keys[0], 'accepted': true},
      {'idempotency_key': keys[1], 'accepted': false},
    ]);
    final restored = ProgressJournal(preferences: prefs, owner: 'one');
    expect(restored.pending, isEmpty);
    expect(restored.rejected.single['target'], 'b');
  });
  test('offline results survive restart and merge the best server score',
      () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final local = ProgressJournal(preferences: preferences, owner: 'one');
    await local.record('photo', 'painting', 80);
    final restored = ProgressJournal(preferences: preferences, owner: 'one');
    expect(restored.pending.single['idempotency_key'],
        local.pending.single['idempotency_key']);
    await restored.merge([
      {'kind': 'photo', 'target': 'painting', 'score': 90}
    ], {
      restored.pending.single['idempotency_key'] as String
    });
    expect(restored.scores('photo')['painting'], 90);
    expect(restored.pending, isEmpty);
    expect(
        ProgressJournal(preferences: preferences, owner: 'two').scores('photo'),
        isEmpty);
  });
  test('merging an old batch keeps events recorded during upload', () async {
    SharedPreferences.setMockInitialValues({});
    final journal = ProgressJournal(
        preferences: await SharedPreferences.getInstance(), owner: 'one');
    await journal.record('panorama', '197', 1);
    final key = journal.pending.single['idempotency_key'] as String;
    await journal.record('panorama', '198', 1);
    await journal.merge([], {key});
    expect(journal.pending.single['target'], '198');
    expect(journal.scores('panorama').keys, containsAll(['197', '198']));
  });
}
