import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/categories/data/drift_category_repository.dart';
import 'package:finan_app/features/categories/domain/category.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../loans/data/loan_fixture.dart' show FakeClock, ok;

void main() {
  late AppDatabase db;
  late FakeClock clock;
  late DriftCategoryRepository repo;
  late String parent;
  late String first;
  late String second;

  Future<void> later(Future<void> Function() action) async {
    clock.current = clock.current.add(const Duration(minutes: 1));
    await action();
  }

  Future<Set<String>> archived() async => {
    for (final c in await db.select(db.categories).get())
      if (c.isArchived) c.id,
  };

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    clock = FakeClock(DateTime(2026, 12, 10, 8));
    repo = DriftCategoryRepository(db, clock, IdGenerator());
    Future<String> add(String name, [String? parentId]) async => ok(
      await repo.save(Category(id: '', kind: CategoryKind.expense, name: name, parentId: parentId)),
    ).id;
    parent = await add('Mascotas');
    first = await add('Comida de perro', parent);
    second = await add('Veterinario', parent);
  });

  tearDown(() => db.close());

  test('restoring a category brings back what was archived with it', () async {
    await later(() async => ok(await repo.setArchived(parent, archived: true)));
    expect(await archived(), {parent, first, second});
    await later(() async => ok(await repo.setArchived(parent, archived: false)));
    expect(await archived(), isEmpty);
  });

  test('a subcategory archived before on its own stays archived', () async {
    await later(() async => ok(await repo.setArchived(first, archived: true)));
    await later(() async => ok(await repo.setArchived(parent, archived: true)));
    await later(() async => ok(await repo.setArchived(parent, archived: false)));
    expect(await archived(), {first});
  });

  test('restoring a subcategory also restores its category, not its siblings', () async {
    await later(() async => ok(await repo.setArchived(parent, archived: true)));
    await later(() async => ok(await repo.setArchived(first, archived: false)));
    expect(await archived(), {second});
  });
}
