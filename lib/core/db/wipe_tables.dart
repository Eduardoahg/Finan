import 'app_database.dart';

/// Empties every table of [db] through the typed API, all or nothing.
///
/// Foreign keys are checked at commit, when no row is left: the tables come
/// parents first. SQLite ends that mode with the transaction, so the pragma
/// has to run inside it.
Future<void> wipeAllTables(AppDatabase db) => db.transaction(() async {
  await db.customStatement('PRAGMA defer_foreign_keys = ON');
  for (final table in db.allTables) {
    await db.delete(table).go();
  }
});
