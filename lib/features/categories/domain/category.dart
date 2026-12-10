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
    @Default('slate') String colorToken,
    @Default(false) bool isArchived,
    @Default(0) int sortOrder,
  }) = _Category;

  const Category._();

  bool get isRoot => parentId == null;
}

/// Display helper: "Comida › Supermercado".
String categoryPath(Category category, Map<String, Category> byId) {
  final parent = category.parentId == null ? null : byId[category.parentId];
  return parent == null ? category.name : '${parent.name} › ${category.name}';
}
