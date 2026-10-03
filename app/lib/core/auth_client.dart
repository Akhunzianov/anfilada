import 'package:dio/dio.dart';

import 'api_client.dart';
import 'session.dart';

/// Sign-up, sign-in and token refresh. Separate from [ApiClient] because these calls
/// are made without a session.
class AuthClient {
  AuthClient(this._dio);

  final Dio _dio;

  Future<AuthSession> _tokens(String path, Map<String, Object?> body) async {
    try {
      final r = await _dio.post<Map<String, Object?>>(path, data: body);
      return AuthSession(
        accessToken: r.data!['access_token']! as String,
        refreshToken: r.data!['refresh_token']! as String,
      );
    } on DioException catch (e) {
      throw apiExceptionFrom(e);
    }
  }

  Future<AuthSession> login(String email, String password) =>
      _tokens('/auth/login', {'email': email, 'password': password});

  Future<AuthSession> register(
          String email, String password, String displayName) =>
      _tokens('/auth/register', {
        'email': email,
        'password': password,
        'display_name': displayName,
      });

  Future<AuthSession> refresh(String refreshToken) =>
      _tokens('/auth/refresh', {'refresh_token': refreshToken});
}
