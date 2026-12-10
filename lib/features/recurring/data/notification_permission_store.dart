import '../../../core/db/app_database.dart';

/// Remembers (in `app_meta`) that the notification permission was already asked.
class NotificationPermissionStore {
  const NotificationPermissionStore(this._db);

  static const key = 'notifications.permission_asked';

  final AppDatabase _db;

  Future<bool> wasAsked() async {
    final row = await (_db.select(_db.appMeta)..where((m) => m.key.equals(key))).getSingleOrNull();
    return row?.value == '1';
  }

  Future<void> markAsked() => _db
      .into(_db.appMeta)
      .insertOnConflictUpdate(AppMetaCompanion.insert(key: key, value: '1'));
}
