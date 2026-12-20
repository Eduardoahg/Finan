import 'lock_record.dart';

/// What the device holds about the lock.
sealed class StoredLock {
  const StoredLock();
}

final class NoLock extends StoredLock {
  const NoLock();
}

final class SavedLock extends StoredLock {
  const SavedLock(this.record);
  final LockRecord record;
}

/// Something is stored but cannot be read. The app stays locked.
final class UnreadableLock extends StoredLock {
  const UnreadableLock();
}

/// Keeps the lock on this device only. No method throws.
abstract interface class LockStore {
  Future<StoredLock> read();

  /// Whether it was saved.
  Future<bool> write(LockRecord record);

  /// Whether nothing is left stored.
  Future<bool> delete();
}
