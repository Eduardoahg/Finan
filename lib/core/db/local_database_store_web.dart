import 'app_database.dart';
import 'local_database_store.dart';
import 'seed.dart';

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
      await db.transaction(() async {
        for (final table in db.allTables) {
          await db.delete(table).go();
        }
      });
    } finally {
      await db.close();
    }
  }
}
