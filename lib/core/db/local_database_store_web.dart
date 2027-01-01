import '../logging/app_logger.dart';
import 'app_database.dart';
import 'browser_database.dart';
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

  /// Erases the rows first, so they are gone even when the browser cannot
  /// remove the database itself: what is left then is an empty database.
  @override
  Future<void> delete(String name) async {
    final db = AppDatabase.open(name: name, seeder: const Seeder.none());
    try {
      await wipeAllTables(db);
    } finally {
      await db.close();
    }
    try {
      if (!await removeBrowserDatabase(name)) {
        AppLogger.info('the emptied browser database stays');
      }
    } on Object {
      AppLogger.warning('emptied browser database not removed');
    }
  }
}
