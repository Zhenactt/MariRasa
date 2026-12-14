import 'dart:convert';
import 'dart:io';

Future<Map<String, dynamic>?> sendHttpRequest({
  required String method,
  required Uri uri,
  required Map<String, String> headers,
  String? body,
}) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
  try {
    final request = await client.openUrl(method, uri);
    headers.forEach((key, value) => request.headers.set(key, value));
    if (body != null) {
      request.write(body);
    }
    final response = await request.close().timeout(const Duration(seconds: 10));
    final raw = await response.transform(utf8.decoder).join();
    final decoded = raw.isEmpty ? null : jsonDecode(raw);
    return {
      'statusCode': response.statusCode,
      'data': decoded is Map<String, dynamic> ? decoded : {'data': decoded},
    };
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}
