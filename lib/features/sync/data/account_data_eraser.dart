import '../../../core/db/database_provider.dart';
import '../../../core/db/local_database_store.dart';
import '../../../core/db/open_databases.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/result/result.dart';
import '../../../core/sync/device_registry.dart';

/// Deletes the local database of an account: after signing out with "delete
/// this device's data", after deleting the account, and when the server says
/// the account no longer exists. Call it once the session has ended.
///
/// A deletion that fails is remembered in the [DeviceRegistry] and tried
/// again at the next start ([retryPending]), unless the account signs in
/// before that ([accountReturned]): the database of an account that came
/// back is never deleted. Operations on one account run one at a time.
class AccountDataEraser {
  AccountDataEraser({
    required this._store,
    required this._open,
    required this._registry,
    required this._isSignedIn,
  });

  final LocalDatabaseStore _store;
  final OpenDatabases _open;
  final DeviceRegistry _registry;

  /// Whether an account holds the session right now.
  final bool Function(String userId) _isSignedIn;

  final _busy = <String, Future<void>>{};

  /// Closes the database of [userId] if it is still open, then deletes it.
  /// Never throws. On [Err] the data stays on the device, and its
  /// [LocalDeletionFailure] says whether it is tried again at the next start.
  Future<Result<void>> erase(String userId) => _exclusive(userId, () => _erase(userId));

  /// Tries again the deletions that failed in earlier runs. Never throws.
  Future<void> retryPending() async {
    try {
      for (final userId in await _registry.pendingDeletions()) {
        await _exclusive(userId, () async {
          // The account may have come back since the list was read.
          if ((await _registry.pendingDeletions()).contains(userId)) await _erase(userId);
        });
      }
    } on Object catch (e, stack) {
      AppLogger.error('retrying local deletions failed', e, stack);
    }
  }

  /// [userId] signed in (again) and its database is about to be opened:
  /// waits for a deletion under way and cancels a remembered one. Throws when
  /// the remembered ones cannot be read or this one cannot be cancelled: the
  /// database must not be used then, or a later start could delete new data.
  Future<void> accountReturned(String userId) => _exclusive(userId, () async {
    if ((await _registry.pendingDeletions()).contains(userId)) {
      await _registry.removePendingDeletion(userId);
    }
  });

  Future<Result<void>> _erase(String userId) async {
    final name = accountDatabaseName(userId);
    try {
      if (_isSignedIn(userId)) return _keptForSession();
      // Native delete fails while the file is open (Windows file lock).
      await _open.closeNamed(name);
      if (_isSignedIn(userId)) return _keptForSession();
      await _store.delete(name);
      AppLogger.info('local account database deleted');
    } on Object catch (e, stack) {
      AppLogger.error('could not delete the local account database', e, stack);
      final remembered = await _updateRegistry(() => _registry.addPendingDeletion(userId));
      return Err(LocalDeletionFailure(willRetry: remembered));
    }
    await _updateRegistry(() => _registry.removePendingDeletion(userId));
    return const Ok(null);
  }

  Result<void> _keptForSession() {
    AppLogger.warning('local account database kept: the account is signed in');
    return const Err(LocalDeletionFailure(willRetry: false));
  }

  /// Whether the change was stored.
  Future<bool> _updateRegistry(Future<void> Function() body) async {
    try {
      await body();
      return true;
    } on Object catch (e, stack) {
      AppLogger.error('updating the remembered deletions failed', e, stack);
      return false;
    }
  }

  Future<T> _exclusive<T>(String userId, Future<T> Function() body) {
    final result = (_busy[userId] ?? Future<void>.value()).then((_) => body());
    late final Future<void> done;
    done = result.then((_) {}, onError: (Object _) {}).whenComplete(() {
      if (identical(_busy[userId], done)) _busy.remove(userId);
    });
    _busy[userId] = done;
    return result;
  }
}
