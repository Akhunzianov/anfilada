import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_client.dart';
import '../../core/providers.dart';
import '../../core/progress_sync.dart';

final organizedStoreProvider = Provider((ref) {
  final owner = ref.watch(progressOwnerProvider);
  final api = ref.watch(apiClientProvider);
  var active = true;
  ref.onDispose(() => active = false);
  return OrganizedStore(
      owner: owner,
      currentOwner: () => active ? ref.read(progressOwnerProvider) : '',
      read: (key) => ref.read(preferencesProvider)?.getString(key),
      write: (key, value) async =>
          await ref.read(preferencesProvider)?.setString(key, value) ?? false,
      request: (method, path, body) {
        if (api is! HttpApiClient) throw const ApiException('auth_failed');
        return api.organizerRequest(method, path, body);
      });
});

class OrganizedStore {
  OrganizedStore(
      {required this.owner,
      required this.currentOwner,
      required this.read,
      required this.write,
      required this.request});
  final String owner;
  final String Function() currentOwner;
  final String? Function(String) read;
  final Future<bool> Function(String, String) write;
  final Future<Map<String, Object?>> Function(
      String, String, Map<String, Object?>?) request;
  String get key => 'anfilada.organized.$owner';
  Map<String, Object?> get saved =>
      jsonDecode(read(key) ?? '{}') as Map<String, Object?>;
  Map<String, Object?>? run(String code) =>
      saved[code] as Map<String, Object?>?;
  Future<void> persist(String code, Map<String, Object?> value) async {
    if (currentOwner() != owner) throw const ApiException('auth_failed');
    if (!await write(key, jsonEncode({...saved, code: value}))) {
      throw const ApiException('storage_failed');
    }
  }

  Future<Map<String, Object?>> call(String method, String path,
      [Map<String, Object?>? body]) async {
    if (currentOwner() != owner) throw const ApiException('auth_failed');
    final result = await request(method, path, body);
    if (currentOwner() != owner) throw const ApiException('auth_failed');
    return result;
  }

  Future<void> join(String code) async {
    final result = await call('POST', '/organized/$code/join');
    final existing = run(code);
    final local = existing?['local'] as List<Object?>? ?? [];
    final confirmed = result['completed']! as List<Object?>;
    final advanced = confirmed.length > local.length;
    await persist(code, {
      ...result,
      'pending': existing?['pending'] ?? [],
      'local': advanced ? confirmed : local,
      'checkpoint': advanced ? null : existing?['checkpoint']
    });
  }

  Future<bool> sync(String code) async {
    final before = run(code)!;
    final pending =
        (before['pending']! as List<Object?>).cast<Map<String, Object?>>();
    final response =
        await call('POST', '/organized/$code/sync', {'events': pending});
    final accepted = (response['results']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .where((row) => row['accepted'] == true)
        .map((row) => row['idempotency_key'])
        .toSet();
    final remaining = pending
        .where((event) => !accepted.contains(event['idempotency_key']))
        .toList();
    await persist(code,
        {...before, 'completed': response['completed'], 'pending': remaining});
    return remaining.isEmpty;
  }
}
