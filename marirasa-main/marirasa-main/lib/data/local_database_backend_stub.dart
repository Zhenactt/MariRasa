import 'local_database_backend.dart';

LocalDatabaseBackend createLocalDatabaseBackend() =>
    _UnsupportedLocalDatabaseBackend();

class _UnsupportedLocalDatabaseBackend implements LocalDatabaseBackend {
  @override
  Future<void> initialize() async {
    throw UnsupportedError('Penyimpanan lokal tidak tersedia di platform ini.');
  }

  @override
  Future<void> delete(String key) async => initialize();

  @override
  Future<String?> read(String key) async {
    await initialize();
    return null;
  }

  @override
  Future<void> write(String key, String value) async => initialize();
}
