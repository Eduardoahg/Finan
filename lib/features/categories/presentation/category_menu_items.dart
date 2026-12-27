import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/category.dart';

/// Dropdown items of the [active] categories: each root followed by its
/// subcategories, indented.
///
/// [currentId] is what the record being edited already uses. If it was
/// archived it is still listed, last and with its full path, so the form shows
/// what is saved instead of "none".
List<DropdownMenuItem<String?>> categoryMenuItems(
  List<Category> active, {
  required Map<String, Category> byId,
  required String? currentId,
}) {
  final current = active.any((c) => c.id == currentId) ? null : byId[currentId];
  return [
    for (final root in active.where((c) => c.isRoot)) ...[
      DropdownMenuItem(value: root.id, child: Text(root.name)),
      for (final child in active.where((c) => c.parentId == root.id))
        DropdownMenuItem(
          value: child.id,
          child: Padding(
            padding: const EdgeInsets.only(left: Insets.lg),
            child: Text(child.name),
          ),
        ),
    ],
    if (current != null)
      DropdownMenuItem(value: current.id, child: Text(categoryPath(current, byId))),
  ];
}
