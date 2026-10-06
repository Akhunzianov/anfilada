import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// The signed-in user's tokens. Kept on the device so a child signs in once.
class AuthSession {
  const AuthSession({required this.accessToken, required this.refreshToken});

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
  static const String _access = 'anfilada.access_token';
  static const String _refresh = 'anfilada.refresh_token';

  Future<AuthSession?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final access = prefs.getString(_access);
    final refresh = prefs.getString(_refresh);
    if (access == null || refresh == null) return null;
    return AuthSession(accessToken: access, refreshToken: refresh);
  }

  Future<void> save(AuthSession session) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_access, session.accessToken);
    await prefs.setString(_refresh, session.refreshToken);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_access);
    await prefs.remove(_refresh);
  }
}
