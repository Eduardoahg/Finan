import '../../../core/db/app_database.dart';

/// Remembers when this device sent its recent reports, in the local
/// `app_meta` table (`feedback.sent`): UTC milliseconds, comma separated.
/// Only times are kept, never the reports, and nothing leaves the device.
class BugReportQuotaStore {
  const BugReportQuotaStore(this._db);

  static const key = 'feedback.sent';

  final AppDatabase _db;

  Future<List<int>> read() async {
    final row = await (_db.select(_db.appMeta)..where((m) => m.key.equals(key))).getSingleOrNull();
    final value = row?.value;
    if (value == null || value.isEmpty) return const [];
    return [for (final part in value.split(',')) ?int.tryParse(part)];
  }

  Future<void> write(List<int> sentUtcMs) => _db
      .into(_db.appMeta)
      .insertOnConflictUpdate(AppMetaCompanion.insert(key: key, value: sentUtcMs.join(',')));
}
