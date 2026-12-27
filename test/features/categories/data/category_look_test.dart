import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/categories/data/drift_category_repository.dart';
import 'package:finan_app/features/categories/domain/category.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../loans/data/loan_fixture.dart' show FakeClock, ok;

void main() {
  const parent = Category(
    id: 'p',
    kind: CategoryKind.expense,
    name: 'Mascotas',
    icon: 'pets',
    colorToken: 'teal',
  );
  const plain = Category(id: 'c', kind: CategoryKind.expense, name: 'Comida', parentId: 'p');

  test('a subcategory without its own look takes the one of its parent', () {
    (String?, String) look(Category c) => (c.icon, c.colorToken);
    expect(look(plain.lookingLike(parent)), ('pets', 'teal'));
    final own = plain.copyWith(icon: 'gift', colorToken: 'berry');
    expect(look(own.lookingLike(parent)), ('gift', 'berry'));
    // With an icon of its own, gray was chosen.
    expect(look(plain.copyWith(icon: 'gift').lookingLike(parent)), ('gift', 'slate'));
    expect(look(plain.lookingLike(null)), (null, 'slate'));
    expect(look(shownCategory(plain, {'p': parent})), ('pets', 'teal'));
    expect(shownCategory(parent, {'p': parent}), parent);
  });

  group('changing the look of a category', () {
    late AppDatabase db;
    late DriftCategoryRepository repo;
    late Category root;
    late String same;
    late String own;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      repo = DriftCategoryRepository(db, FakeClock(DateTime(2026, 12, 10, 8)), IdGenerator());
      root = ok(await repo.save(parent.copyWith(id: '')));
      Future<String> child(String icon, String color) async => ok(
        await repo.save(
          plain.copyWith(id: '', name: icon, parentId: root.id, icon: icon, colorToken: color),
        ),
      ).id;
      same = await child('pets', 'teal');
      own = await child('gift', 'berry');
      await db.customStatement('UPDATE categories SET sync_state = 0');
    });
    tearDown(() => db.close());

    Future<CategoryRow> row(String id) =>
        (db.select(db.categories)..where((c) => c.id.equals(id))).getSingle();

    test('takes along the subcategories that looked like it, and sends them', () async {
      ok(await repo.save(root.copyWith(icon: 'home', colorToken: 'plum')));
      final follower = await row(same);
      expect((follower.icon, follower.colorToken, follower.syncState), ('home', 'plum', 1));
      final other = await row(own);
      expect((other.icon, other.colorToken, other.syncState), ('gift', 'berry', 0));
    });

    test('a new name does not touch them', () async {
      ok(await repo.save(root.copyWith(name: 'Animales')));
      expect((await row(same)).syncState, 0);
    });
  });
}
