import 'package:google_sign_in/google_sign_in.dart';

import '../models/app_user.dart';
import 'api_client.dart';

class AuthService {
  static const _googleWebClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '278354220873-lojdekgksciohedtt3q3f3qhn6vms3c5.apps.googleusercontent.com',
  );

  final ApiClient api;
  Future<void>? _googleInitialization;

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

  Future<void> _initializeGoogleSignIn() =>
      _googleInitialization ??= GoogleSignIn.instance.initialize(
        serverClientId: _googleWebClientId,
      );

  Future<AppUser> signInWithGoogle() async {
    await _initializeGoogleSignIn();
    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Google tidak mengembalikan ID token.');
    }
    final result =
        await api.post(
              '/auth/google',
              authenticated: false,
              body: {'id_token': idToken},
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

  Future<void> logout() async {
    await api.clearToken();
    if (_googleInitialization != null) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Local ChessWar logout should still succeed if Google sign-out fails.
      }
    }
  }
}
