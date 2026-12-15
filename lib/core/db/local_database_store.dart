import 'local_database_store_native.dart'
    if (dart.library.js_interop) 'local_database_store_web.dart';

/// Inspects and wipes the on-device database of one account by name.
abstract interface class LocalDatabaseStore {
  /// Platform store (files on native, typed table wipe on Web).
  factory LocalDatabaseStore() => createLocalDatabaseStore();

  /// Whether database [name] exists and has at least one `user_settings` row.
  Future<bool> hasData(String name);

  /// Removes database [name] entirely. Callers must close it first.
  Future<void> delete(String name);
}
