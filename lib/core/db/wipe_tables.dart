import 'package:drift/drift.dart';

import 'app_database.dart';

/// Empties every table of [db] through the typed API, all or nothing, and
/// leaves nothing of the rows readable in its file.
///
/// Foreign keys are checked at commit, when no row is left: the tables come
/// parents first. SQLite ends that mode with the transaction, so the pragma
/// has to run inside it.
Future<void> wipeAllTables(AppDatabase db) async {
  await overwriteDeletedRows(db);
  await db.transaction(() async {
    await db.customStatement('PRAGMA defer_foreign_keys = ON');
    for (final table in db.allTables) {
      await db.delete(table).go();
    }
  });
  await dropFreePages(db);
}

/// SQLite only marks a deleted row as free space: its text stays in the file.
/// From here on, what this connection deletes is overwritten with zeros.
Future<void> overwriteDeletedRows(DatabaseConnectionUser db) =>
    db.customStatement('PRAGMA secure_delete = ON');

/// Rebuilds the file without its free space, where rows deleted earlier may
/// still be readable. Not inside a transaction.
Future<void> dropFreePages(DatabaseConnectionUser db) => db.customStatement('VACUUM');
