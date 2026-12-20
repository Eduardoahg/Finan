import '../../../core/logging/app_logger.dart';
import '../../../core/supabase/secure_session_storage.dart';

/// Day (`YYYY-MM-DD`) on which the user said "not now" to an update. Kept per
/// device, outside the account databases: the notice also shows signed out.
abstract interface class UpdateSnoozeStore {
  Future<String?> read();
  Future<void> write(String day);
}

class SecureUpdateSnoozeStore implements UpdateSnoozeStore {
  const SecureUpdateSnoozeStore(this._store);

  static const String _key = 'finan.update.later';

  final KeyValueStore _store;

  /// Null also when it cannot be read: at worst the notice shows again.
  @override
  Future<String?> read() async {
    try {
      return await _store.read(_key);
    } on Object {
      AppLogger.warning('update snooze unreadable');
      return null;
    }
  }

  @override
  Future<void> write(String day) async {
    try {
      await _store.write(_key, day);
    } on Object {
      AppLogger.warning('update snooze not saved');
    }
  }
}
