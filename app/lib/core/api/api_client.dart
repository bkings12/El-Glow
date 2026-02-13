import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';

class ApiClient {
  ApiClient({String? baseUrl, FlutterSecureStorage? storage})
      : _baseUrl = baseUrl ?? apiBaseUrl,
        _storage = storage ?? const FlutterSecureStorage();

  final String _baseUrl;
  final FlutterSecureStorage _storage;
  static const _tokenKey = 'auth_token';

  Future<String?> _getToken() => _storage.read(key: _tokenKey);

  /// Public access for AuthProvider to restore token on init.
  Future<String?> getToken() => _storage.read(key: _tokenKey);

  Future<void> setToken(String token) => _storage.write(key: _tokenKey, value: token);

  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  Future<Map<String, String>> _headers({bool auth = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (auth) {
      final token = await _getToken();
      if (token != null) headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<http.Response> get(String path, {Map<String, String>? queryParams}) async {
    var uri = Uri.parse('$_baseUrl$path');
    if (queryParams != null && queryParams.isNotEmpty) {
      uri = uri.replace(queryParameters: queryParams);
    }
    return http.get(uri, headers: await _headers());
  }

  Future<http.Response> post(String path, {Object? body}) async {
    return http.post(
      Uri.parse('$_baseUrl$path'),
      headers: await _headers(),
      body: body != null ? jsonEncode(body) : null,
    );
  }

  Future<http.Response> patch(String path, {Object? body}) async {
    return http.patch(
      Uri.parse('$_baseUrl$path'),
      headers: await _headers(),
      body: body != null ? jsonEncode(body) : null,
    );
  }

  Future<http.Response> delete(String path) async {
    return http.delete(Uri.parse('$_baseUrl$path'), headers: await _headers());
  }

  bool get isConfigured => _baseUrl.isNotEmpty && !_baseUrl.contains('localhost');
}
