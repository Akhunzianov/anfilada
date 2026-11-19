import 'dart:async';
import 'package:anfilada/core/auth_client.dart';
import 'package:anfilada/core/providers.dart';
import 'package:anfilada/core/session.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PendingRefresh extends AuthClient {
  PendingRefresh() : super(Dio());
  int calls = 0;
  final response = Completer<AuthSession>();
  @override
  Future<AuthSession> refresh(String refreshToken) {
    calls++;
    return response.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final switchAccount in [false, true]) {
    test('concurrent refresh rotates once; account switch=$switchAccount',
        () async {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      final client = PendingRefresh();
      final container = ProviderContainer(
          overrides: [authClientProvider.overrideWithValue(client)]);
      addTearDown(container.dispose);
      container.read(sessionProvider.notifier).state =
          const AuthSession(accessToken: 'old', refreshToken: 'old-r');
      final first = container.read(refreshSessionProvider)();
      final second = container.read(refreshSessionProvider)();
      expect(identical(first, second), isTrue);
      expect(client.calls, 1);
      if (switchAccount) container.read(sessionProvider.notifier).state = null;
      client.response.complete(
          const AuthSession(accessToken: 'new', refreshToken: 'new-r'));
      expect((await first)?.accessToken, switchAccount ? isNull : 'new');
      expect(container.read(sessionProvider)?.accessToken,
          switchAccount ? isNull : 'new');
    });
  }
}
