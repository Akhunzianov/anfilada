import 'dart:convert';

import 'package:anfilada/core/session.dart';
import 'package:flutter_test/flutter_test.dart';

AuthSession session(String user, int expiry) => AuthSession(
    accessToken: 'header.${base64Url.encode(utf8.encode(jsonEncode({
          'sub': user,
          'exp': expiry
        })))}.signature',
    refreshToken: 'refresh');

void main() {
  test('local account identity stays stable across token refreshes', () {
    expect(session('alice', 1).userId, 'alice');
    expect(session('alice', 2).userId, 'alice');
    expect(session('bob', 1).userId, 'bob');
  });

  test('malformed local tokens do not provide an account identity', () {
    for (final token in ['broken', 'a.invalid.b', 'a.W10.b']) {
      expect(AuthSession(accessToken: token, refreshToken: '').userId, isNull);
    }
  });
}
