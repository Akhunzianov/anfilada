import 'package:dio/dio.dart';

import 'api_client.dart';
import 'session.dart';

/// Sign-up, sign-in and token refresh. Separate from [ApiClient] because these calls
/// are made without a session.
class AuthClient {
  AuthClient(this._dio);

  final Dio _dio;

  Future<AuthSession> _tokens(String path, Map<String, Object?> body,
      {String? bearer, bool guest = false}) async {
    try {
      final r = await _dio.post<Map<String, Object?>>(path,
          data: body,
          options: bearer == null
              ? null
              : Options(headers: {'Authorization': 'Bearer $bearer'}));
      return AuthSession(
        isGuest: guest,
        accessToken: r.data!['access_token']! as String,
        refreshToken: r.data!['refresh_token']! as String,
      );
    } on DioException catch (e) {
      throw apiExceptionFrom(e);
    }
  }

  Future<AuthSession> guest(String secret, {String? displayName}) => _tokens(
      '/auth/guest',
      {
        'secret': secret,
        if (displayName != null && displayName.trim().isNotEmpty)
          'display_name': displayName.trim(),
      },
      guest: true);

  Future<AuthSession> upgrade(
          AuthSession session, String email, String password, String name) =>
      _tokens('/auth/upgrade',
          {'email': email, 'password': password, 'display_name': name},
          bearer: session.accessToken);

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

  Future<void> logout(AuthSession session, {bool all = false}) async {
    try {
      await _dio.post<Object?>(all ? '/auth/logout-all' : '/auth/logout',
          options: Options(
              headers: {'Authorization': 'Bearer ${session.accessToken}'}));
    } on DioException catch (e) {
      throw apiExceptionFrom(e);
    }
  }

  Future<void> forgotPassword(String email) async {
    try {
      await _dio.post<Object?>('/auth/forgot-password',
          data: {'email': email.trim()});
    } on DioException catch (e) {
      throw apiExceptionFrom(e);
    }
  }

  Future<void> resetPassword(String token, String password) async {
    try {
      await _dio.post<Object?>('/auth/reset-password',
          data: {'token': token.trim(), 'password': password});
    } on DioException catch (e) {
      throw apiExceptionFrom(e);
    }
  }
}
