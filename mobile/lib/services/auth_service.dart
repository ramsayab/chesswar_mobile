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
    final data = await api.graphQL(
      r'mutation Login($input: JSON!) { login(input: $input) { accessToken tokenType user { id fullName username email avatarUrl role totalXp createdAt } } }',
      authenticated: false,
      variables: {
        'input': {'identifier': identifier, 'password': password},
      },
    );
    final result = Map<String, dynamic>.from(data['login'] as Map);
    await api.saveToken(result['access_token'] as String);
    return AppUser.fromJson(result['user'] as Map<String, dynamic>);
  }

  Future<AppUser> register({
    required String fullName,
    required String username,
    required String email,
    required String password,
  }) async {
    final data = await api.graphQL(
      r'mutation Register($input: JSON!) { register(input: $input) { accessToken tokenType user { id fullName username email avatarUrl role totalXp createdAt } } }',
      authenticated: false,
      variables: {
        'input': {
          'full_name': fullName,
          'username': username,
          'email': email,
          'password': password,
        },
      },
    );
    final result = Map<String, dynamic>.from(data['register'] as Map);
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
    final data = await api.graphQL(
      r'mutation GoogleLogin($idToken: String!) { googleLogin(idToken: $idToken) { accessToken tokenType user { id fullName username email avatarUrl role totalXp createdAt } } }',
      authenticated: false,
      variables: {'idToken': idToken},
    );
    final result = Map<String, dynamic>.from(data['googleLogin'] as Map);
    await api.saveToken(result['access_token'] as String);
    return AppUser.fromJson(result['user'] as Map<String, dynamic>);
  }

  Future<AppUser?> restoreSession() async {
    if (await api.readToken() == null) return null;
    try {
      final data = await api.graphQL(
        'query RestoreSession { me { id fullName username email avatarUrl role totalXp createdAt } }',
      );
      final result = Map<String, dynamic>.from(data['me'] as Map);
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
