import '../../../core/db/app_database.dart';

/// Remembers (in `app_meta`) what the user already answered about the
/// notification permissions of this device.
class NotificationPermissionStore {
  const NotificationPermissionStore(this._db);

  static const key = 'notifications.permission_asked';
  static const lateAcceptedKey = 'notifications.late_accepted';

  final AppDatabase _db;

  Future<bool> wasAsked() => _isSet(key);

  Future<void> markAsked() => _set(key);

  /// The user dismissed the offer to make the notices punctual.
  Future<bool> lateAccepted() => _isSet(lateAcceptedKey);

  Future<void> acceptLate() => _set(lateAcceptedKey);

  Future<bool> _isSet(String key) async {
    final row = await (_db.select(_db.appMeta)..where((m) => m.key.equals(key))).getSingleOrNull();
    return row?.value == '1';
  }

  Future<void> _set(String key) =>
      _db.into(_db.appMeta).insertOnConflictUpdate(AppMetaCompanion.insert(key: key, value: '1'));
}
