import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:salon_management/core/api/api_client.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  final ApiClient _api;
  String? _token;
  String? _userId;
  String? _salonId;
  String? _salonName;
  String? _phone;

  bool get isAuthenticated => _token != null && _token!.isNotEmpty;
  String? get userId => _userId;
  String? get salonId => _salonId;
  String? get salonName => _salonName;
  String? get phone => _phone;

  Future<void> _fetchSalonName() async {
    if (_token == null) return;
    try {
      final res = await _api.get('/salons/me');
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final data = _parseJson(res.body);
        _salonName = data['name'] as String?;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> loadStoredAuth() async {
    _token = await _api.getToken();
    if (_token != null) {
      await _fetchSalonName();
      notifyListeners();
    }
  }

  Future<void> register({
    required String salonName,
    required String phone,
    String? email,
    required String password,
  }) async {
    final res = await _api.post('/auth/register', body: {
      'salonName': salonName,
      'phone': phone,
      if (email != null) 'email': email,
      'password': password,
    });
    if (res.statusCode != 201 && res.statusCode != 200) {
      final body = res.body;
      throw Exception(body.isNotEmpty ? body : 'Registration failed');
    }
    final data = _parseJson(res.body);
    _token = data['accessToken'] as String?;
    final user = data['user'] as Map<String, dynamic>?;
    if (user != null) {
      _userId = user['id'] as String?;
      _salonId = user['salonId'] as String?;
      _phone = user['phone'] as String?;
    }
    if (_token != null) await _api.setToken(_token!);
    await _fetchSalonName();
    notifyListeners();
  }

  Future<void> login({required String phone, required String password}) async {
    final res = await _api.post('/auth/login', body: {'phone': phone, 'password': password});
    if (res.statusCode != 200 && res.statusCode != 201) {
      final body = res.body;
      throw Exception(body.isNotEmpty ? body : 'Login failed');
    }
    final data = _parseJson(res.body);
    _token = data['accessToken'] as String?;
    final user = data['user'] as Map<String, dynamic>?;
    if (user != null) {
      _userId = user['id'] as String?;
      _salonId = user['salonId'] as String?;
      _phone = user['phone'] as String?;
    }
    if (_token != null) await _api.setToken(_token!);
    await _fetchSalonName();
    notifyListeners();
  }

  Future<void> logout() async {
    await _api.clearToken();
    _token = _userId = _salonId = _salonName = _phone = null;
    notifyListeners();
  }

  static Map<String, dynamic> _parseJson(String body) {
    try {
      if (body.isEmpty) return {};
      return Map<String, dynamic>.from(
        (jsonDecode(body) as Map).map((k, v) => MapEntry(k.toString(), v)),
      );
    } catch (_) {
      return {};
    }
  }
}
