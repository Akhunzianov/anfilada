import 'dart:math';

import 'api_client.dart';
import 'models.dart';

typedef FlushResult = ({int accepted, List<OutboxEvent> rejected});

/// Local-first queue of user actions.
///
/// Slice 3 replaces the in-memory list with a Drift table — the interface is what other
/// slices depend on, so keep it stable. The contract that matters: [record] never throws
/// and never waits on the network, because it runs while the user is standing in a
/// museum with no signal. See docs/adr/0002-offline-first.md.
class Outbox {
  Outbox(this._api);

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
  Future<FlushResult> flush() async {
    if (_pending.isEmpty) return (accepted: 0, rejected: <OutboxEvent>[]);
    final batch = List<OutboxEvent>.unmodifiable(_pending);
    final Map<String, bool> results;
    try {
      results = await _api.syncVisits(batch);
    } on ApiException {
      // Offline or server error: keep everything queued and try again later.
      return (accepted: 0, rejected: <OutboxEvent>[]);
    }
    final rejected =
        batch.where((e) => results[e.idempotencyKey] == false).toList();
    _pending.removeWhere((e) => results.containsKey(e.idempotencyKey));
    return (
      accepted: results.values.where((accepted) => accepted).length,
      rejected: rejected,
    );
  }
}
