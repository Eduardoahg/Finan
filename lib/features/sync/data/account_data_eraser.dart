import '../../../core/db/database_provider.dart';
import '../../../core/db/local_database_store.dart';
import '../../../core/db/open_databases.dart';
import '../../../core/logging/app_logger.dart';

/// Deletes the local database of an account: after signing out with "delete
/// this device's data", after deleting the account, and when the server says
/// the account no longer exists. Call it once the session has ended.
class AccountDataEraser {
  AccountDataEraser({required this._store, required this._open});

  final LocalDatabaseStore _store;
  final OpenDatabases _open;

  /// Closes the database of [userId] if it is still open, then deletes it.
  /// Never throws: a failure is logged and the files stay.
  Future<void> erase(String userId) async {
    final name = accountDatabaseName(userId);
    try {
      // Native delete fails while the file is open (Windows file lock).
      await _open.closeNamed(name);
      await _store.delete(name);
      AppLogger.info('local account database deleted');
    } on Object catch (e, stack) {
      AppLogger.error('could not delete the local account database', e, stack);
    }
  }
}
