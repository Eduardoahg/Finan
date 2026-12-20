import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/category_ids.dart';
import '../../../core/utils/generated_stamp.dart';
import '../../../core/utils/id_generator.dart';

/// Root expense category that holds the interest and charges of credit-card
/// plans (the interest of each posted installment).
abstract final class CardChargesCategory {
  static const String name = 'Intereses y cargos de tarjeta';
  static const String _kind = 'expense';

  /// Id of the (not deleted) category, or null when it does not exist yet.
  static Future<String?> find(AppDatabase db) async {
    final row =
        await (db.select(db.categories)
              ..where(
                (c) =>
                    c.deletedAt.isNull() &
                    c.kind.equals(_kind) &
                    c.parentId.isNull() &
                    c.name.lower().equals(name.toLowerCase()),
              )
              ..orderBy([(c) => OrderingTerm.asc(c.createdAt)])
              ..limit(1))
            .getSingleOrNull();
    return row?.id;
  }

  /// Finds or creates the category. Must run inside the caller's DB
  /// transaction.
  static Future<String> findOrCreate(AppDatabase db, IdGenerator ids, int now) async {
    final existing = await find(db);
    if (existing != null) return existing;
    final id = await appCategoryId(db, [_kind, name]) ?? ids.next();
    await db
        .into(db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: id,
            createdAt: now,
            updatedAt: GeneratedStamp.defaults,
            kind: _kind,
            name: name,
            icon: const Value('bank'),
            colorToken: const Value('graphite'),
          ),
        );
    return id;
  }
}
