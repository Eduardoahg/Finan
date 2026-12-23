import '../../../core/logging/app_logger.dart';
import '../../../core/supabase/secure_session_storage.dart';

/// Whether this device already showed the tutorial. Kept outside the account
/// databases: another account on the same device does not see it again.
abstract interface class TutorialStore {
  Future<bool> seen();
  Future<void> markSeen();
}

class SecureTutorialStore implements TutorialStore {
  const SecureTutorialStore(this._store);

  static const String _key = 'finan.tutorial.seen';

  final KeyValueStore _store;

  /// True also when it cannot be read: a tutorial on every start is worse
  /// than none, and it can be opened from Settings.
  @override
  Future<bool> seen() async {
    try {
      return await _store.read(_key) != null;
    } on Object {
      AppLogger.warning('tutorial mark unreadable');
      return true;
    }
  }

  @override
  Future<void> markSeen() async {
    try {
      await _store.write(_key, '1');
    } on Object {
      AppLogger.warning('tutorial mark not saved');
    }
  }
}
