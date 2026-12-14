import 'dart:convert';

import 'package:ui_marirasa/data/api_transport_stub.dart'
    if (dart.library.io) 'package:ui_marirasa/data/api_transport_io.dart'
    as transport;
import 'package:ui_marirasa/data/local_database.dart';

/// REST API Gateway client untuk sinkronisasi dengan backend Laravel MariRasa.
///
/// Aktifkan saat menjalankan/build aplikasi dengan:
/// `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api`
/// Jika `API_BASE_URL` kosong, aplikasi beroperasi dalam mode Local Cache (offline-first).
class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  String? _token;

  bool get isEnabled => baseUrl.trim().isNotEmpty;
  String? get token => _token;

  Future<void> initialize() async {
    final saved = await LocalDatabase.instance.readJson('auth.api_token');
    if (saved is Map && saved['token'] is String) {
      _token = saved['token'] as String;
    }
  }

  Future<void> saveToken(String? token) async {
    _token = token;
    if (token == null || token.isEmpty) {
      await LocalDatabase.instance.delete('auth.api_token');
    } else {
      await LocalDatabase.instance.writeJson('auth.api_token', {
        'token': token,
      });
    }
  }

  Future<Map<String, dynamic>?> get(String path) => _request('GET', path);

  Future<Map<String, dynamic>?> post(
    String path, [
    Map<String, dynamic>? body,
  ]) => _request('POST', path, body: body);

  Future<Map<String, dynamic>?> put(
    String path, [
    Map<String, dynamic>? body,
  ]) => _request('PUT', path, body: body);

  Future<Map<String, dynamic>?> delete(String path) => _request('DELETE', path);

  Future<Map<String, dynamic>?> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    if (!isEnabled) return null;
    final cleanBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$cleanBase$cleanPath');
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (_token != null && _token!.isNotEmpty)
        'Authorization': 'Bearer $_token',
    };
    return transport.sendHttpRequest(
      method: method,
      uri: uri,
      headers: headers,
      body: body == null ? null : jsonEncode(body),
    );
  }
}
