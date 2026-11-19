import 'dart:math';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'models.dart';

typedef FlushResult = ({int accepted, List<OutboxEvent> rejected});

/// Local-first queue of user actions.
///
/// Call [persist] before acknowledging an action or attempting to sync it.
/// The snapshot includes the original idempotency keys for safe retries after restart.
class Outbox {
  Outbox(this._api, {this.preferences, String owner = 'guest'})
      : _storageKey = 'anfilada.outbox.$owner' {
    final saved = preferences?.getString(_storageKey);
    if (saved == null) return;
    for (final value in jsonDecode(saved) as List<Object?>) {
      final event = value as Map<String, Object?>;
      _pending.add(OutboxEvent(
        hallSlug: event['hall_slug'] as String,
        mode: VisitMode.values.byName(event['mode'] as String),
        occurredAt: DateTime.parse(event['occurred_at'] as String),
        idempotencyKey: event['idempotency_key'] as String,
        answer: event['answer'] as String?,
        kind: OutboxKind.values.byName(event['kind'] as String),
        questId: event['quest_id'] as String?,
        answerIndex: event['answer_index'] as int?,
      ));
    }
  }

  final SharedPreferences? preferences;
  final String _storageKey;
  Future<void> _writes = Future.value();
  Future<FlushResult>? _flushing;

  Future<void> persist() => _save();

  Future<void> _save() {
    final snapshot = jsonEncode([
      for (final event in _pending)
        {
          ...event.toJson(),
          'mode': event.mode.name,
          'hall_slug': event.hallSlug,
        }
    ]);
    final store = preferences;
    return _writes = _writes.catchError((Object _) {}).then((_) async {
      if (store != null && !await store.setString(_storageKey, snapshot)) {
        throw const ApiException('storage_failed');
      }
    });
  }

  final ApiClient _api;
  final List<OutboxEvent> _pending = [];
  static final Random _random = Random();

  List<OutboxEvent> get pending => List.unmodifiable(_pending);

  /// UUID v4. Generated on the device so a retry after losing signal is recognised by
  /// the server as the same event rather than a second award.
  static String newIdempotencyKey() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}'
        '-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  /// Records an action locally. Callers update the UI from this immediately and do not
  /// await a network round trip.
  OutboxEvent record({
    required String hallSlug,
    required VisitMode mode,
    String? answer,
  }) {
    final event = OutboxEvent(
      hallSlug: hallSlug,
      mode: mode,
      occurredAt: DateTime.now(),
      idempotencyKey: newIdempotencyKey(),
      answer: answer,
    );
    _pending.add(event);
    return event;
  }

  /// Records a solved quest. Like [record], local and never waits on the network.
  OutboxEvent recordQuest({
    required Quest quest,
    required int answerIndex,
  }) {
    final event = OutboxEvent(
      kind: OutboxKind.quest,
      hallSlug: quest.hallSlug,
      mode:
          quest.mode == QuestMode.hall ? VisitMode.physical : VisitMode.virtual,
      occurredAt: DateTime.now(),
      idempotencyKey: newIdempotencyKey(),
      questId: quest.id,
      answerIndex: answerIndex,
    );
    _pending.add(event);
    return event;
  }

  /// Attempts to flush. Removes every event the server answered for: accepted ones are
  /// done, and rejected ones (a wrong check-in answer) would be rejected again on every
  /// retry. Anything unanswered stays queued for the next flush.
  ///
  /// Returns how many were accepted, and the rejected events so the UI can tell the
  /// user — a wrong answer given offline is only discovered here.
  Future<FlushResult> flush() =>
      _flushing ??= _flush().whenComplete(() => _flushing = null);

  Future<FlushResult> _flush() async {
    await _save();
    if (_pending.isEmpty) return (accepted: 0, rejected: <OutboxEvent>[]);
    final snapshot = List<OutboxEvent>.unmodifiable(_pending);
    var acceptedCount = 0;
    final rejected = <OutboxEvent>[];
    for (var offset = 0; offset < snapshot.length; offset += 200) {
      final batch =
          snapshot.sublist(offset, min(offset + 200, snapshot.length));
      final Map<String, bool> results;
      try {
        results = await _api.syncVisits(batch);
      } on ApiException {
        // Offline or server error: keep everything queued and try again later.
        return (accepted: acceptedCount, rejected: rejected);
      }
      rejected.addAll(batch.where((e) => results[e.idempotencyKey] == false));
      final store = preferences;
      if (store != null && rejected.isNotEmpty) {
        final old =
            (jsonDecode(store.getString('$_storageKey.rejected') ?? '[]')
                    as List<Object?>)
                .cast<Map<String, Object?>>();
        final all = {
          for (final event in old) event['idempotency_key']: event,
          for (final event in rejected) event.idempotencyKey: event.toJson()
        };
        if (!await store.setString(
            '$_storageKey.rejected', jsonEncode(all.values.toList()))) {
          throw const ApiException('storage_failed');
        }
      }
      final batchKeys = batch.map((event) => event.idempotencyKey).toSet();
      _pending.removeWhere((e) =>
          batchKeys.contains(e.idempotencyKey) &&
          results.containsKey(e.idempotencyKey));
      await _save();
      acceptedCount +=
          batch.where((event) => results[event.idempotencyKey] == true).length;
    }
    return (
      accepted: acceptedCount,
      rejected: rejected,
    );
  }
}
