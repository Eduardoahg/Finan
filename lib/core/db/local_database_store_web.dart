import 'app_database.dart';
import 'local_database_store.dart';
import 'seed.dart';
import 'wipe_tables.dart';

LocalDatabaseStore createLocalDatabaseStore() => _WebLocalDatabaseStore();

class _WebLocalDatabaseStore implements LocalDatabaseStore {
  @override
  Future<bool> hasData(String name) async {
    final db = AppDatabase.open(name: name, seeder: const Seeder.none());
    try {
      final row = await db.select(db.userSettings).get();
      return row.isNotEmpty;
    } finally {
      await db.close();
    }
  }

  /// Web has no file to remove: empty every table through the typed API.
  @override
  Future<void> delete(String name) async {
    final db = AppDatabase.open(name: name, seeder: const Seeder.none());
    try {
      await wipeAllTables(db);
    } finally {
      await db.close();
    }
  }
}
