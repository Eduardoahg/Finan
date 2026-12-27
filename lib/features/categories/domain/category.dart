import 'package:freezed_annotation/freezed_annotation.dart';

part 'category.freezed.dart';

enum CategoryKind {
  income('Ingreso'),
  expense('Gasto');

  const CategoryKind(this.label);
  final String label;
}

@freezed
abstract class Category with _$Category {
  const factory Category({
    required String id,
    required CategoryKind kind,
    required String name,
    String? parentId,
    String? icon,
    @Default(Category.defaultColor) String colorToken,
    @Default(false) bool isArchived,
    @Default(0) int sortOrder,
  }) = _Category;

  const Category._();

  bool get isRoot => parentId == null;

  static const defaultColor = 'slate';

  /// Whether nobody chose a look for it. Before 0.9.11 subcategories could not
  /// have their own and were stored like this.
  bool get _plain => icon == null && colorToken == defaultColor;

  /// This subcategory with the look of [parent] where it has none of its own.
  Category lookingLike(Category? parent) => parent == null
      ? this
      : copyWith(icon: icon ?? parent.icon, colorToken: _plain ? parent.colorToken : colorToken);
}

/// [category] as it is shown: a subcategory without its own look takes the
/// one of its parent.
Category shownCategory(Category category, Map<String, Category> byId) =>
    category.lookingLike(byId[category.parentId]);

/// Display helper: "Comida › Supermercado".
String categoryPath(Category category, Map<String, Category> byId) {
  final parent = category.parentId == null ? null : byId[category.parentId];
  return parent == null ? category.name : '${parent.name} › ${category.name}';
}
