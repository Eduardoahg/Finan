import '../utils/deterministic_ids.dart';
import 'app_database.dart';

/// Id for a category the app creates by itself, derived from the account and
/// [path], so two devices that create it apart write the same row. When the
/// user already renamed or deleted that row, the next id of the series is
/// used, as a new category.
///
/// Null without a settings row (nothing to derive the account from).
Future<String?> appCategoryId(AppDatabase db, List<String> path) async {
  final settings = await (db.select(db.userSettings)..limit(1)).getSingleOrNull();
  if (settings == null) return null;
  for (var n = 0; ; n++) {
    final id = DeterministicIds.category(settings.id, path, n);
    final row = await (db.select(db.categories)..where((c) => c.id.equals(id))).getSingleOrNull();
    if (row == null) return id;
  }
}
