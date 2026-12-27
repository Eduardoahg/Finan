import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/repository_guard.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/id_generator.dart';
import '../domain/category.dart';
import '../domain/category_repository.dart';

class DriftCategoryRepository implements CategoryRepository {
  DriftCategoryRepository(this._db, this._clock, this._ids);

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;

  @override
  Stream<List<Category>> watchCategories({CategoryKind? kind, bool includeArchived = false}) {
    final query = _db.select(_db.categories)
      ..where((c) => c.deletedAt.isNull())
      ..orderBy([(c) => OrderingTerm.asc(c.sortOrder), (c) => OrderingTerm.asc(c.name)]);
    if (kind != null) query.where((c) => c.kind.equals(kind.name));
    if (!includeArchived) query.where((c) => c.isArchived.equals(false));
    return query.watch().map((rows) => rows.map(_map).toList(growable: false));
  }

  static Category _map(CategoryRow r) => Category(
    id: r.id,
    kind: CategoryKind.values.byName(r.kind),
    name: r.name,
    parentId: r.parentId,
    icon: r.icon,
    colorToken: r.colorToken,
    isArchived: r.isArchived,
    sortOrder: r.sortOrder,
  );

  @override
  Future<Result<Category>> save(Category input) => guardStorage('category.save', () async {
    final category = input.copyWith(name: input.name.trim());
    if (category.name.isEmpty || category.name.length > 60) {
      return const Err(ValidationFailure({'name': 'Entre 1 y 60 caracteres'}));
    }
    return _db.transaction(() async {
      final parentId = category.parentId;
      if (parentId != null) {
        final parent = await (_db.select(
          _db.categories,
        )..where((c) => c.id.equals(parentId) & c.deletedAt.isNull())).getSingleOrNull();
        if (parent == null || parent.parentId != null || parent.kind != category.kind.name) {
          return const Err(ValidationFailure({'parent': 'Categoría padre no válida'}));
        }
      }
      final now = _clock.nowUtcMs();
      final companion = CategoriesCompanion(
        parentId: Value(parentId),
        kind: Value(category.kind.name),
        name: Value(category.name),
        icon: Value(category.icon),
        colorToken: Value(category.colorToken),
        isArchived: Value(category.isArchived),
        sortOrder: Value(category.sortOrder),
        updatedAt: Value(now),
        syncState: const Value(1),
      );
      if (category.id.isEmpty) {
        final created = category.copyWith(id: _ids.next());
        await _db
            .into(_db.categories)
            .insert(companion.copyWith(id: Value(created.id), createdAt: Value(now)));
        return Ok(created);
      }
      final before = await (_db.select(
        _db.categories,
      )..where((c) => c.id.equals(category.id) & c.deletedAt.isNull())).getSingleOrNull();
      final count = await (_db.update(
        _db.categories,
      )..where((c) => c.id.equals(category.id) & c.deletedAt.isNull())).write(companion);
      if (before != null && category.isRoot) await _followLook(before, category, now);
      return count == 0 ? const Err(NotFoundFailure()) : Ok(category);
    });
  });

  /// The subcategories that looked like their parent keep looking like it.
  Future<void> _followLook(CategoryRow before, Category after, int now) async {
    Future<void> follow(
      Expression<bool> Function($CategoriesTable) same,
      CategoriesCompanion look,
    ) =>
        (_db.update(_db.categories)
              ..where((c) => c.parentId.equals(after.id) & c.deletedAt.isNull() & same(c)))
            .write(look.copyWith(updatedAt: Value(now), syncState: const Value(1)));
    if (before.colorToken != after.colorToken) {
      await follow(
        (c) => c.colorToken.equals(before.colorToken),
        CategoriesCompanion(colorToken: Value(after.colorToken)),
      );
    }
    if (before.icon != after.icon && before.icon != null) {
      await follow(
        (c) => c.icon.equals(before.icon!),
        CategoriesCompanion(icon: Value(after.icon)),
      );
    }
  }

  @override
  Future<Result<void>> setArchived(String id, {required bool archived}) => guardStorage(
    'category.archive',
    () => _db.transaction(() async {
      final row = await (_db.select(
        _db.categories,
      )..where((c) => c.id.equals(id) & c.deletedAt.isNull())).getSingleOrNull();
      if (row == null) return const Err(NotFoundFailure());
      final parentId = row.parentId;
      final update = _db.update(_db.categories)..where((c) => c.deletedAt.isNull());
      if (archived) {
        // Its subcategories go with it, in the same stamp.
        update.where((c) => c.id.equals(id) | (c.parentId.equals(id) & c.isArchived.equals(false)));
      } else {
        // Only what was archived with it (same stamp) comes back: the
        // subcategories the user had archived before stay so. A restored
        // subcategory needs its parent to be seen.
        update.where(
          (c) =>
              c.id.equals(id) |
              (c.parentId.equals(id) & c.updatedAt.equals(row.updatedAt)) |
              (parentId == null
                  ? const Constant(false)
                  : c.id.equals(parentId) & c.isArchived.equals(true)),
        );
      }
      await update.write(
        CategoriesCompanion(
          isArchived: Value(archived),
          updatedAt: Value(_clock.nowUtcMs()),
          syncState: const Value(1),
        ),
      );
      return const Ok(null);
    }),
  );
}
