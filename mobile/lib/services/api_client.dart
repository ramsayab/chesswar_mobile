import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  @override
  String toString() => message;
}

class ApiClient {
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );
  static const _tokenKey = 'chesswar_access_token';
  static const _storage = FlutterSecureStorage();

  final http.Client _http;

  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);
  Future<String?> readToken() => _storage.read(key: _tokenKey);
  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  Future<dynamic> get(String path, {bool authenticated = true}) =>
      _request('GET', path, authenticated: authenticated);

  Future<dynamic> post(
    String path, {
    Object? body,
    bool authenticated = true,
    Duration? timeout,
  }) => _request(
    'POST',
    path,
    body: body,
    authenticated: authenticated,
    timeout: timeout,
  );

  Future<dynamic> put(String path, {Object? body}) =>
      _request('PUT', path, body: body);

  Future<dynamic> patch(String path, {Object? body}) =>
      _request('PATCH', path, body: body);

  Future<dynamic> delete(String path) => _request('DELETE', path);

  Future<Map<String, dynamic>> graphQL(
    String query, {
    Map<String, dynamic> variables = const {},
    bool authenticated = true,
    Duration? timeout,
  }) async {
    final response = await _request(
      'POST',
      '/graphql',
      body: {'query': query, 'variables': variables},
      authenticated: authenticated,
      timeout: timeout,
    );
    if (response is! Map) {
      throw const ApiException(502, 'Respons GraphQL tidak valid.');
    }
    final errors = response['errors'];
    if (errors is List && errors.isNotEmpty) {
      final first = errors.first;
      final extensions = first is Map ? first['extensions'] : null;
      final rawCode = extensions is Map ? extensions['code'] : null;
      final code = rawCode is num ? rawCode.toInt() : 400;
      if (code == 401) await clearToken();
      final message =
          first is Map && first['message'] is String
              ? first['message'] as String
              : 'Permintaan GraphQL gagal.';
      throw ApiException(code, message);
    }
    final data = response['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException(502, 'Data GraphQL tidak tersedia.');
    }
    // Keep root operation names (for example `adminUsers`) as the operation
    // uses them. Normalize only fields inside returned GraphQL objects so
    // existing Flutter models can continue reading `total_xp`, `full_name`, etc.
    return data.map(
      (key, value) => MapEntry(key, _normalizeGraphQLValue(value)),
    );
  }

  Map<String, dynamic> _normalizeGraphQLKeys(Map<String, dynamic> value) =>
      value.map((key, item) => MapEntry(_snakeCase(key), _normalizeGraphQLValue(item)));

  dynamic _normalizeGraphQLValue(dynamic value) {
    if (value is Map) {
      return _normalizeGraphQLKeys(Map<String, dynamic>.from(value));
    }
    if (value is List) return value.map(_normalizeGraphQLValue).toList();
    return value;
  }

  String _snakeCase(String value) => value.replaceAllMapped(
    RegExp(r'[A-Z]'),
    (match) => '_${match.group(0)!.toLowerCase()}',
  );

  Future<dynamic> _request(
    String method,
    String path, {
    Object? body,
    bool authenticated = true,
    Duration? timeout,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) headers['Content-Type'] = 'application/json';
    if (authenticated) {
      final token = await readToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    final encodedBody = body == null ? null : jsonEncode(body);
    final Future<http.Response> request = switch (method) {
      'GET' => _http.get(uri, headers: headers),
      'POST' => _http.post(uri, headers: headers, body: encodedBody),
      'PUT' => _http.put(uri, headers: headers, body: encodedBody),
      'PATCH' => _http.patch(uri, headers: headers, body: encodedBody),
      'DELETE' => _http.delete(uri, headers: headers),
      _ => throw ArgumentError.value(method, 'method'),
    };
    final response =
        await (timeout == null ? request : request.timeout(timeout));

    dynamic data;
    if (response.body.isNotEmpty) {
      try {
        data = jsonDecode(response.body);
      } on FormatException {
        data = null;
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 401) await clearToken();
      final detail = data is Map ? data['detail'] : null;
      final message = switch (detail) {
        String value => value,
        List values => values
            .whereType<Map>()
            .map((issue) {
              final location = (issue['loc'] as List? ?? const [])
                  .skip(1)
                  .join('.');
              final reason = issue['msg'] as String? ?? 'Input tidak valid';
              return location.isEmpty ? reason : '$location: $reason';
            })
            .join('\n'),
        _ => '',
      };
      throw ApiException(
        response.statusCode,
        message.isNotEmpty
            ? message
            : 'Permintaan gagal (${response.statusCode})',
      );
    }
    return data;
  }
}
