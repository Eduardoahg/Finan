import '../../../core/logging/app_logger.dart';
import '../../../core/supabase/secure_session_storage.dart';
import '../domain/lock_record.dart';
import '../domain/lock_store.dart';

class SecureLockStore implements LockStore {
  const SecureLockStore(this._store);

  static const String key = 'finan.app_lock';

  /// Says that a lock is stored under [key]. On Android the plugin deletes a
  /// value it cannot decrypt and answers null: without this mark, a damaged
  /// PIN would look like no PIN and open the app.
  static const String markKey = 'finan.app_lock.on';

  final KeyValueStore _store;

  @override
  Future<StoredLock> read() async {
    try {
      final text = await _store.read(key);
      if (text == null) {
        if (await _store.read(markKey) == null) return const NoLock();
        AppLogger.warning('app lock lost');
        return const UnreadableLock();
      }
      // Also for a PIN set before the mark existed.
      await _mark();
      final record = LockRecord.tryParse(text);
      return record == null ? const UnreadableLock() : SavedLock(record);
    } on Object {
      AppLogger.warning('app lock unreadable');
      return const UnreadableLock();
    }
  }

  @override
  Future<bool> write(LockRecord record) => _try('app lock not saved', () async {
    await _store.write(key, record.encode());
    await _mark();
  });

  /// The mark goes first: a deletion cut off here leaves the lock closed with
  /// its PIN, not a mark without one.
  @override
  Future<bool> delete() => _try('app lock not deleted', () async {
    await _store.delete(markKey);
    await _store.delete(key);
  });

  /// Best effort: without the mark the PIN still works.
  Future<void> _mark() => _try('app lock not marked', () async {
    if (await _store.read(markKey) == null) await _store.write(markKey, '1');
  });

  Future<bool> _try(String warning, Future<void> Function() op) async {
    try {
      await op();
      return true;
    } on Object {
      AppLogger.warning(warning);
      return false;
    }
  }
}
