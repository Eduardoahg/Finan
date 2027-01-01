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
  /// remove the database itself (another tab has it open, or it takes too
  /// long): what is left then is an empty database.
  @override
  Future<void> delete(String name) async {
    final db = AppDatabase.open(name: name, seeder: const Seeder.none());
    try {
      await wipeAllTables(db);
    } finally {
      await db.close();
    }
    try {
      final removed = await removeBrowserDatabase(name).timeout(const Duration(seconds: 10));
      if (!removed) AppLogger.warning('emptied browser database not removed');
    } on Object {
      AppLogger.warning('emptied browser database not removed');
    }
  }
}
