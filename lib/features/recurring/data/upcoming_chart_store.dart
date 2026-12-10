import '../../../core/db/app_database.dart';
import '../domain/upcoming_chart.dart';

/// Persists the chosen "Próximos" chart in the local `app_meta` table.
class UpcomingChartStore {
  const UpcomingChartStore(this._db);

  static const key = 'upcoming.chart';

  final AppDatabase _db;

  Future<UpcomingChart?> read() async {
    final row = await (_db.select(_db.appMeta)..where((m) => m.key.equals(key))).getSingleOrNull();
    return UpcomingChart.tryParse(row?.value);
  }

  Future<void> write(UpcomingChart chart) => _db
      .into(_db.appMeta)
      .insertOnConflictUpdate(AppMetaCompanion.insert(key: key, value: chart.name));
}
