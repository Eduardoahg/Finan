import '../../../core/result/result.dart';
import 'category.dart';

abstract interface class CategoryRepository {
  Stream<List<Category>> watchCategories({CategoryKind? kind, bool includeArchived = false});

  /// Creates when [category.id] is empty, otherwise updates.
  Future<Result<Category>> save(Category category);

  /// Archiving a category archives its subcategories; restoring it brings
  /// back only those archived with it. Restoring a subcategory also restores
  /// its category.
  Future<Result<void>> setArchived(String id, {required bool archived});
}
