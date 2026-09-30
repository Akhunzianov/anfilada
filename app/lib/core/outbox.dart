import 'dart:math';

import 'api_client.dart';
import 'models.dart';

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

  /// Attempts to flush. Only removes events the server explicitly accepted, so anything
  /// unacknowledged is retried on the next flush. Returns the number drained.
  Future<int> flush() async {
    if (_pending.isEmpty) return 0;
    final batch = List<OutboxEvent>.unmodifiable(_pending);
    final Map<String, bool> results;
    try {
      results = await _api.syncVisits(batch);
    } on ApiException {
      // Offline or server error: keep everything queued and try again later.
      return 0;
    }
    _pending.removeWhere((e) => results[e.idempotencyKey] ?? false);
    return results.values.where((accepted) => accepted).length;
  }
}
