import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Claims local checkpoints once; rewards remain subject to server validation.
Future<void> transferGuestProgress(
    SharedPreferences prefs, String account) async {
  final claimed = prefs.getString('anfilada.guest.claimed');
  if (claimed != null && claimed != account) {
    throw StateError('Guest already claimed');
  }
  if (!await prefs.setString('anfilada.guest.claimed', account)) {
    throw StateError('Claim failed');
  }
  final prefixes = [
    ('anfilada.story.v1.guest.', 'anfilada.story.v1.$account.'),
    ('anfilada.story.v2.guest.', 'anfilada.story.v2.$account.'),
    ('anfilada.story.last.guest.', 'anfilada.story.last.$account.'),
  ];
  for (final key in prefs.getKeys().toList()) {
    for (final prefix in prefixes) {
      if (!key.startsWith(prefix.$1)) continue;
      final target = prefix.$2 + key.substring(prefix.$1.length);
      final value = prefs.getString(key);
      if (!prefs.containsKey(target) &&
          value != null &&
          !await prefs.setString(target, value)) {
        throw StateError('Checkpoint transfer failed');
      }
    }
  }
  final source = prefs.getString('anfilada.progress.guest');
  if (source != null) {
    final guest = jsonDecode(source) as Map<String, Object?>;
    final raw = prefs.getString('anfilada.progress.$account');
    final existing = raw == null
        ? <String, Object?>{}
        : jsonDecode(raw) as Map<String, Object?>;
    final byTarget = <String, Map<String, Object?>>{};
    for (final entry in [
      ...(guest['entries'] as List<Object?>? ?? []),
      ...(existing['entries'] as List<Object?>? ?? [])
    ]) {
      final value = entry as Map<String, Object?>;
      final key = '${value['kind']}:${value['target']}';
      if ((byTarget[key]?['score'] as num? ?? -1) < (value['score'] as num)) {
        byTarget[key] = value;
      }
    }
    final pending = <String, Map<String, Object?>>{};
    for (final entry in [
      ...(guest['pending'] as List<Object?>? ?? []),
      ...(existing['pending'] as List<Object?>? ?? [])
    ]) {
      final value = entry as Map<String, Object?>;
      pending[value['idempotency_key'] as String] = value;
    }
    if (!await prefs.setString(
        'anfilada.progress.$account',
        jsonEncode({
          'entries': byTarget.values.toList(),
          'pending': pending.values.toList(),
          'rejected': existing['rejected'] ?? []
        }))) {
      throw StateError('Progress transfer failed');
    }
  }
  final guestGame = prefs.getString('anfilada.adventure.game.guest');
  if (guestGame != null) {
    final guest = jsonDecode(guestGame) as Map<String, Object?>;
    final raw = prefs.getString('anfilada.adventure.game.$account');
    final existing = raw == null
        ? <String, Object?>{}
        : jsonDecode(raw) as Map<String, Object?>;
    final guestEvents =
        (guest['events'] as List<Object?>? ?? []).cast<Map<String, Object?>>();
    final events = {
      for (final event in [
        ...guestEvents,
        ...(existing['events'] as List<Object?>? ?? [])
            .cast<Map<String, Object?>>()
      ])
        event['idempotency_key']: event
    };
    final pending = {
      for (final event in [
        ...guestEvents,
        ...(existing['pending'] as List<Object?>? ?? [])
            .cast<Map<String, Object?>>()
      ])
        event['idempotency_key']: event
    };
    if (events.isNotEmpty &&
        !await prefs.setString(
            'anfilada.adventure.game.$account',
            jsonEncode({
              'events': events.values.toList(),
              'pending': pending.values.toList(),
              'xp': existing['xp'] ?? 0,
              'coins': existing['coins'] ?? 0,
              'active_day_rewards': existing['active_day_rewards'] ?? [],
            }))) {
      throw StateError('Adventure transfer failed');
    }
  }
  final guestOutbox = prefs.getString('anfilada.outbox.guest');
  if (guestOutbox != null) {
    final events = {
      for (final event in [
        ...(jsonDecode(guestOutbox) as List<Object?>)
            .cast<Map<String, Object?>>(),
        ...(jsonDecode(prefs.getString('anfilada.outbox.$account') ?? '[]')
                as List<Object?>)
            .cast<Map<String, Object?>>(),
      ])
        event['idempotency_key']: event
    };
    if (!await prefs.setString(
        'anfilada.outbox.$account', jsonEncode(events.values.toList()))) {
      throw StateError('Queue transfer failed');
    }
  }
}
