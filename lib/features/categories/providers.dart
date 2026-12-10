import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import 'data/drift_category_repository.dart';
import 'domain/category.dart';
import 'domain/category_repository.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
CategoryRepository categoryRepository(Ref ref) => DriftCategoryRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
  ref.watch(idGeneratorProvider),
);

@riverpod
Stream<List<Category>> categories(Ref ref, {CategoryKind? kind, bool includeArchived = false}) =>
    ref
        .watch(categoryRepositoryProvider)
        .watchCategories(kind: kind, includeArchived: includeArchived);

/// All categories (archived included) by id, for labels in lists.
@riverpod
Map<String, Category> categoriesById(Ref ref) {
  final list = ref.watch(categoriesProvider(includeArchived: true)).value ?? const [];
  return {for (final c in list) c.id: c};
}
