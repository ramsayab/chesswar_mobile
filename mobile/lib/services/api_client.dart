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
    final response = await (timeout == null ? request : request.timeout(timeout));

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
