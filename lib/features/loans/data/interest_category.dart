import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/category_ids.dart';
import '../../../core/utils/generated_stamp.dart';
import '../../../core/utils/id_generator.dart';

/// The category that holds loan interest and fees: an expense category when
/// the user owes, an income category with the same name when the user lent.
abstract final class InterestCategory {
  static const String name = 'Intereses y comisiones';

  /// Id of the (not deleted) category of [kind] (`expense` / `income`), or
  /// null when it does not exist yet.
  static Future<String?> find(AppDatabase db, String kind) async {
    final row =
        await (db.select(db.categories)
              ..where(
                (c) =>
                    c.deletedAt.isNull() &
                    c.kind.equals(kind) &
                    c.name.lower().equals(name.toLowerCase()),
              )
              ..orderBy([(c) => OrderingTerm.asc(c.createdAt)])
              ..limit(1))
            .getSingleOrNull();
    return row?.id;
  }

  /// Finds or creates the category of [kind]. Must run inside the caller's
  /// DB transaction.
  static Future<String> findOrCreate(AppDatabase db, IdGenerator ids, String kind, int now) async {
    final existing = await find(db, kind);
    if (existing != null) return existing;
    final id = await appCategoryId(db, [kind, name]) ?? ids.next();
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: GeneratedStamp.defaults,
            kind: kind,
            name: name,
            icon: const Value('bank'),
            colorToken: const Value('graphite'),
          ),
        );
    return id;
  }
}
