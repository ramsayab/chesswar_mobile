import '../models/app_user.dart';
import 'api_client.dart';

class AuthService {
  final ApiClient api;

  AuthService({ApiClient? api}) : api = api ?? ApiClient();

  Future<AppUser> login({
    required String identifier,
    required String password,
  }) async {
    final result =
        await api.post(
              '/auth/login',
              authenticated: false,
              body: {'identifier': identifier, 'password': password},
            )
            as Map<String, dynamic>;
    await api.saveToken(result['access_token'] as String);
    return AppUser.fromJson(result['user'] as Map<String, dynamic>);
  }

  Future<AppUser> register({
    required String fullName,
    required String username,
    required String email,
    required String password,
  }) async {
    final result =
        await api.post(
              '/auth/register',
              authenticated: false,
              body: {
                'full_name': fullName,
                'username': username,
                'email': email,
                'password': password,
              },
            )
            as Map<String, dynamic>;
    await api.saveToken(result['access_token'] as String);
    return AppUser.fromJson(result['user'] as Map<String, dynamic>);
  }

  Future<AppUser?> restoreSession() async {
    if (await api.readToken() == null) return null;
    try {
      final result = await api.get('/auth/me') as Map<String, dynamic>;
      return AppUser.fromJson(result);
    } on ApiException catch (error) {
      if (error.statusCode == 401) return null;
      rethrow;
    }
  }

  Future<void> logout() => api.clearToken();
}
