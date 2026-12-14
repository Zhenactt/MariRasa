import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'local_database_backend.dart';
import 'local_database_backend_stub.dart'
    if (dart.library.io) 'local_database_backend_io.dart'
    if (dart.library.js_interop) 'local_database_backend_web.dart'
    as backend;

class LocalDatabase {
  LocalDatabase._();

  static final LocalDatabase instance = LocalDatabase._();
  LocalDatabaseBackend _backend = backend.createLocalDatabaseBackend();
  Future<void>? _initialization;
  bool _initialized = false;

  @visibleForTesting
  void setBackendForTesting(LocalDatabaseBackend customBackend) {
    _backend = customBackend;
    _initialization = null;
    _initialized = false;
  }

  Future<void> initialize() {
    if (_initialized) return Future.value();
    return _initialization ??= _backend.initialize().then((_) {
      _initialized = true;
    });
  }

  Future<Object?> readJson(String key) async {
    await initialize();
    final raw = await _backend.read(key);
    if (raw == null || raw.isEmpty) return null;
    return jsonDecode(raw);
  }

  Future<void> writeJson(String key, Object value) async {
    await initialize();
    await _backend.write(key, jsonEncode(value));
  }

  Future<void> delete(String key) async {
    await initialize();
    await _backend.delete(key);
  }
}
