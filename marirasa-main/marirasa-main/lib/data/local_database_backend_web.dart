import 'package:shared_preferences/shared_preferences.dart';

import 'local_database_backend.dart';

LocalDatabaseBackend createLocalDatabaseBackend() =>
    _BrowserLocalDatabaseBackend();

class _BrowserLocalDatabaseBackend implements LocalDatabaseBackend {
  static const _prefix = 'marirasa.database.';
  SharedPreferences? _preferences;

  Future<SharedPreferences> get _prefs async =>
      _preferences ??= await SharedPreferences.getInstance();

  @override
  Future<void> initialize() async {
    await _prefs;
  }

  @override
  Future<String?> read(String key) async =>
      (await _prefs).getString('$_prefix$key');

  @override
  Future<void> write(String key, String value) async {
    await (await _prefs).setString('$_prefix$key', value);
  }

  @override
  Future<void> delete(String key) async {
    await (await _prefs).remove('$_prefix$key');
  }
}
