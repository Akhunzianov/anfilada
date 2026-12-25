import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'outbox.dart';

/// Local-only data (including Drift drawings, missions and review cards) can
/// stay in place. Bind its storage namespace to exactly one server player.
String guestSlot(SharedPreferences? prefs) =>
    prefs?.getString('anfilada.currentGuest') ??
    (prefs?.containsKey('anfilada.guest.claimed') == true
        ? 'guest-new'
        : 'guest');

String playerSlot(SharedPreferences? prefs, String? id, {required bool demo}) {
  if (id == null) return demo ? 'demo' : guestSlot(prefs);
  return prefs?.getString('anfilada.playerSlot.$id') ?? id;
}

Future<void> bindGuestSlot(SharedPreferences prefs, String slot, String id,
    {bool temporary = false}) async {
  final bound = prefs.getString('anfilada.slotPlayer.$slot');
  if (bound != null && bound != id) {
    // On plain LAN HTTP the browser cannot retain the previous session.
    // Only the active, unregistered slot may move to a new temporary guest.
    if (!temporary ||
        slot != guestSlot(prefs) ||
        prefs.getString('anfilada.temporaryGuest') != bound) {
      throw const ApiException('guest_mismatch');
    }
    if (!await prefs.remove('anfilada.playerSlot.$bound')) {
      throw const ApiException('storage_failed');
    }
  }
  if (temporary && !await prefs.setString('anfilada.temporaryGuest', id)) {
    throw const ApiException('storage_failed');
  }
  if (!await prefs.setString('anfilada.slotPlayer.$slot', id) ||
      !await prefs.setString('anfilada.playerSlot.$id', slot)) {
    throw const ApiException('storage_failed');
  }
}

Future<bool> finishGuestSlot(SharedPreferences prefs, String id) async {
  final slot = guestSlot(prefs);
  if (prefs.getString('anfilada.slotPlayer.$slot') != id) return false;
  if (!await prefs.setString(
      'anfilada.currentGuest', 'guest-${Outbox.newIdempotencyKey()}')) {
    throw const ApiException('storage_failed');
  }
  return true;
}

/// The previous offline client kept an exact fingerprint even when it dropped
/// answers from the activity summary. Recover only the actual saved responses.
List<Map<String, Object?>> adventureProofs(Map<String, Object?> local) {
  final proofs = <String, Map<String, Object?>>{};
  for (final entry
      in (local['adventure_keys'] as Map<String, Object?>? ?? {}).entries) {
    final value = entry.value! as String;
    final start = value.indexOf(':'), end = value.lastIndexOf(':[');
    if (start < 1 || end <= start) continue;
    final task = value.substring(0, start);
    final timestamp = value.substring(start + 1, end);
    if (DateTime.tryParse(timestamp) == null) continue;
    proofs[entry.key] = {
      'idempotency_key': entry.key,
      'task_id': task,
      'occurred_at': timestamp,
      'answers': jsonDecode(value.substring(end + 1))
    };
  }
  for (final event in (local['adventure_events'] as List<Object?>? ?? [])
      .cast<Map<String, Object?>>()) {
    if (event['idempotency_key'] case final String key) proofs[key] = event;
  }
  return proofs.values.toList();
}

/// Replay only actions through the regular authenticated validators. Never send
/// a guest's wallet totals as awards. A failed transfer can safely retry.
Future<void> replayGuest(
    SharedPreferences prefs, String slot, HttpApiClient api) async {
  final raw = prefs.getString('anfilada.$slot');
  if (raw == null) return;
  final local = jsonDecode(raw) as Map<String, Object?>;
  final unsynced = <Map<String, Object?>>[];
  final adventures = adventureProofs(local);
  for (var i = 0; i < adventures.length; i += 100) {
    final batch = adventures.sublist(i, min(i + 100, adventures.length));
    final response = await api.syncAdventureEvents(batch);
    final accepted = {
      for (final result in (response['results']! as List<Object?>)
          .cast<Map<String, Object?>>())
        if (result['accepted'] == true) result['idempotency_key']
    };
    unsynced
        .addAll(batch.where((e) => !accepted.contains(e['idempotency_key'])));
  }
  final visits = (local['visit_proofs'] as List<Object?>? ?? [])
      .cast<Map<String, Object?>>();
  for (var i = 0; i < visits.length; i += 200) {
    final batch = visits.sublist(i, min(i + 200, visits.length));
    final accepted = await api.syncVisitPayloads(batch);
    unsynced.addAll(batch.where((e) => accepted[e['idempotency_key']] != true));
  }
  final owned = (local['owned'] as List<Object?>? ?? []).cast<String>();
  if (owned.isNotEmpty) {
    var shop = await api.getShop();
    for (final item in owned) {
      if (shop.items.any((entry) => entry.slug == item && entry.owned)) {
        continue;
      }
      final key = 'anfilada.replay.$slot.$item';
      final purchase = prefs.getString(key) ?? Outbox.newIdempotencyKey();
      if (!await prefs.setString(key, purchase)) {
        throw const ApiException('storage_failed');
      }
      try {
        shop = await api.buyItem(item, idempotencyKey: purchase);
      } on ApiException catch (error) {
        // A retired item or an unverifiable old reward must not lock a
        // returning player out of multiplayer or charge for a different item.
        if (!const {'not_found', 'level_required', 'insufficient_coins'}
            .contains(error.code)) {
          rethrow;
        }
        unsynced.add({'target': item, 'idempotency_key': purchase});
      }
    }
    final equipped = local['equipped'] as String?;
    if (equipped != null &&
        equipped != shop.equipped &&
        shop.items.any((entry) => entry.slug == equipped && entry.owned)) {
      await api.equipItem(equipped);
    }
  }
  if (!await prefs.setString(
      'anfilada.guest.unsynced.$slot', jsonEncode(unsynced))) {
    throw const ApiException('storage_failed');
  }
}
