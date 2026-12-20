import '../../../core/logging/app_logger.dart';
import '../../../core/supabase/secure_session_storage.dart';
import '../domain/lock_record.dart';
import '../domain/lock_store.dart';

class SecureLockStore implements LockStore {
  const SecureLockStore(this._store);

  static const String key = 'finan.app_lock';

  final KeyValueStore _store;

  @override
  Future<StoredLock> read() async {
    try {
      final text = await _store.read(key);
      if (text == null) return const NoLock();
      final record = LockRecord.tryParse(text);
      return record == null ? const UnreadableLock() : SavedLock(record);
    } on Object {
      AppLogger.warning('app lock unreadable');
      return const UnreadableLock();
    }
  }

  @override
  Future<bool> write(LockRecord record) =>
      _try('app lock not saved', () => _store.write(key, record.encode()));

  @override
  Future<bool> delete() => _try('app lock not deleted', () => _store.delete(key));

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
