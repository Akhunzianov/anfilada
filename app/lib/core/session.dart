import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart';

/// The signed-in user's tokens. Kept on the device so a child signs in once.
class AuthSession {
  const AuthSession(
      {required this.accessToken,
      required this.refreshToken,
      this.isGuest = false});
  final bool isGuest;

  final String accessToken;
  final String refreshToken;

  // This partitions local data only; the server still verifies tokens for access.
  String? get userId {
    final parts = accessToken.split('.');
    if (parts.length != 3) return null;
    try {
      final payload = jsonDecode(
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      if (payload is! Map<String, Object?>) return null;
      final subject = payload['sub'];
      return subject is String && subject.isNotEmpty ? subject : null;
    } on FormatException {
      return null;
    }
  }
}

class SessionStore {
  Future<void> _writes = Future.value();
  AuthSession? _memory;
  static bool get canPersist =>
      !kIsWeb ||
      Uri.base.scheme == 'https' ||
      const ['localhost', '127.0.0.1', '::1'].contains(Uri.base.host);
  static const _storage = FlutterSecureStorage();
  static const _key = 'anfilada.session';

  String? _memorySecret;

  // Unlike a public player ID, this credential can resume a guest. Never write it
  // to SharedPreferences. Registration retires it on the server as well.
  static const _secretKey = 'anfilada.guest.credential';
  Future<String> guestSecret() async {
    final previous =
        canPersist ? await _storage.read(key: _secretKey) : _memorySecret;
    if (previous != null) return previous;
    final random = Random.secure();
    final value = List.generate(
            32, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'))
        .join();
    if (canPersist) {
      await _storage.write(key: _secretKey, value: value);
    } else {
      _memorySecret = value;
    }
    return value;
  }

  Future<void> retireGuest() async {
    _memorySecret = null;
    if (canPersist) await _storage.delete(key: _secretKey);
  }

  Future<void> _removePlaintext() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in ['anfilada.access_token', 'anfilada.refresh_token']) {
      if (!await prefs.remove(key)) {
        throw StateError('Could not remove old credentials');
      }
    }
  }

  Future<AuthSession?> load() async {
    await _removePlaintext();
    if (!canPersist) return _memory;
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    final data = jsonDecode(raw) as Map<String, Object?>;
    return AuthSession(
        accessToken: data['access_token'] as String,
        isGuest: data['is_guest'] as bool? ?? false,
        refreshToken: data['refresh_token'] as String);
  }

  Future<void> save(AuthSession session) =>
      _writes = _writes.catchError((Object _) {}).then((_) async {
        if (canPersist) {
          await _storage.write(
              key: _key,
              value: jsonEncode({
                'access_token': session.accessToken,
                'is_guest': session.isGuest,
                'refresh_token': session.refreshToken,
              }));
        } else {
          _memory = session;
        }
        await _removePlaintext();
      });

  Future<void> clear() =>
      _writes = _writes.catchError((Object _) {}).then((_) async {
        _memory = null;
        if (canPersist) await _storage.delete(key: _key);
        await _removePlaintext();
      });
}
