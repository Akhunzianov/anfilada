import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'outbox.dart';
import 'providers.dart';

class ProgressJournal {
  ProgressJournal({required this.preferences, required String owner})
      : _key = 'anfilada.progress.$owner' {
    final saved = preferences?.getString(_key);
    if (saved == null) return;
    final document = jsonDecode(saved) as Map<String, Object?>;
    _entries =
        (document['entries'] as List<Object?>).cast<Map<String, Object?>>();
    _pending =
        (document['pending'] as List<Object?>).cast<Map<String, Object?>>();
    _rejected = (document['rejected'] as List<Object?>? ?? [])
        .cast<Map<String, Object?>>();
  }

  final SharedPreferences? preferences;
  final String _key;
  List<Map<String, Object?>> _entries = [];
  List<Map<String, Object?>> _pending = [];
  List<Map<String, Object?>> _rejected = [];
  List<Map<String, Object?>> get rejected => List.unmodifiable(_rejected);
  Future<void> _writes = Future.value();
  List<Map<String, Object?>> get pending => List.unmodifiable(_pending);

  Map<String, double> scores(String kind) => {
        for (final entry in _entries)
          if (entry['kind'] == kind)
            entry['target'] as String: (entry['score'] as num).toDouble(),
      };

  Future<void> _save(List<Map<String, Object?>> entries,
      List<Map<String, Object?>> pending) async {
    final store = preferences;
    if (store != null &&
        !await store.setString(
            _key,
            jsonEncode({
              'entries': entries,
              'pending': pending,
              'rejected': _rejected
            }))) {
      throw StateError('Could not save progress');
    }
    _entries = entries;
    _pending = pending;
  }

  Future<void> record(String kind, String target, double score) =>
      _writes = _writes.catchError((Object _) {}).then((_) async {
        if ((scores(kind)[target] ?? -1) >= score) return;
        final entry = <String, Object?>{
          'kind': kind,
          'target': target,
          'score': score
        };
        final entries = [
          for (final old in _entries)
            if (old['kind'] != kind || old['target'] != target) old,
          entry,
        ];
        await _save(entries, [
          ..._pending,
          {...entry, 'idempotency_key': Outbox.newIdempotencyKey()},
        ]);
      });

  Future<void> merge(List<Map<String, Object?>> remote, Set<String> accepted) =>
      _writes = _writes.catchError((Object _) {}).then((_) async {
        final entries = <String, Map<String, Object?>>{};
        for (final entry in [..._entries, ...remote]) {
          final key = '${entry['kind']}:${entry['target']}';
          final previous = entries[key];
          entries[key] = {
            ...entry,
            'score':
                max((previous?['score'] as num?) ?? 0, entry['score'] as num),
          };
        }
        await _save(entries.values.toList(), [
          for (final event in _pending)
            if (!accepted.contains(event['idempotency_key'])) event,
        ]);
      });

  Future<void> acknowledge(List<Map<String, Object?>> results) =>
      _writes = _writes.catchError((Object _) {}).then((_) async {
        final answered = {
          for (final result in results)
            result['idempotency_key']: result['accepted']
        };
        final previous = _rejected;
        _rejected = [
          ..._rejected,
          for (final event in _pending)
            if (answered[event['idempotency_key']] == false) event
        ];
        try {
          await _save(_entries, [
            for (final event in _pending)
              if (!answered.containsKey(event['idempotency_key'])) event
          ]);
        } catch (_) {
          _rejected = previous;
          rethrow;
        }
      });
}

final progressOwnerProvider = Provider((ref) =>
    ref.watch(sessionProvider.select((session) => session?.userId)) ??
    (kUseStubApi ? 'demo' : 'guest'));
final progressJournalProvider = Provider((ref) => ProgressJournal(
    preferences: ref.watch(preferencesProvider),
    owner: ref.watch(progressOwnerProvider)));
final progressRevisionProvider = StateProvider<int>((ref) {
  ref.watch(progressOwnerProvider);
  return 0;
});
final progressScoresProvider =
    Provider.family<Map<String, double>, String>((ref, kind) {
  ref.watch(progressRevisionProvider);
  return ref.watch(progressJournalProvider).scores(kind);
});
final recordProgressProvider =
    Provider((ref) => (String kind, String target, double score) async {
          final journal = ref.read(progressJournalProvider);
          await journal.record(kind, target, score);
          if (journal == ref.read(progressJournalProvider)) {
            ref.read(progressRevisionProvider.notifier).state++;
          }
        });

enum ProgressSyncStatus { idle, syncing, synced, offline, rejected }

final progressSyncProvider =
    NotifierProvider<ProgressSyncController, ProgressSyncStatus>(
        ProgressSyncController.new);

class ProgressSyncController extends Notifier<ProgressSyncStatus> {
  @override
  ProgressSyncStatus build() {
    ref.watch(progressOwnerProvider);
    return ProgressSyncStatus.idle;
  }

  Future<void> sync() async {
    if (state == ProgressSyncStatus.syncing) return;
    final api = ref.read(apiClientProvider);
    if (api is! HttpApiClient || ref.read(sessionProvider) == null) return;
    final journal = ref.read(progressJournalProvider);
    state = ProgressSyncStatus.syncing;
    try {
      var rejected = false;
      final pending = journal.pending;
      for (var i = 0; i < pending.length; i += 100) {
        if (journal != ref.read(progressJournalProvider)) return;
        final results = await api
            .syncProgress(pending.sublist(i, min(i + 100, pending.length)));
        await journal.acknowledge(results);
        for (final result in results) {
          if (result['accepted'] != true) {
            rejected = true;
          }
        }
      }
      final remote = await api.getProgress();
      await journal.merge(remote, {});
      if (journal != ref.read(progressJournalProvider)) {
        return;
      }
      ref.read(progressRevisionProvider.notifier).state++;
      state =
          rejected ? ProgressSyncStatus.rejected : ProgressSyncStatus.synced;
    } catch (_) {
      if (journal == ref.read(progressJournalProvider)) {
        state = ProgressSyncStatus.offline;
      }
    }
  }
}
