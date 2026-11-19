import 'dart:convert';

import 'package:anfilada/core/session.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('tokens live in secure storage and plaintext credentials are removed',
      () async {
    SharedPreferences.setMockInitialValues({
      'anfilada.access_token': 'old-access',
      'anfilada.refresh_token': 'old-refresh',
    });
    FlutterSecureStorage.setMockInitialValues({});
    final store = SessionStore();
    await store.save(
        const AuthSession(accessToken: 'access', refreshToken: 'refresh'));
    expect((await store.load())?.accessToken, 'access');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('anfilada.access_token'), isNull);
    expect(prefs.getString('anfilada.refresh_token'), isNull);
    final raw =
        await const FlutterSecureStorage().read(key: 'anfilada.session');
    expect(jsonDecode(raw!)['refresh_token'], 'refresh');
    await store.clear();
    expect(await store.load(), isNull);
  });
}
