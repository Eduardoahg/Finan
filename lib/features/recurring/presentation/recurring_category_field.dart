import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';
import '../../categories/domain/category.dart';
import '../../categories/presentation/category_menu_items.dart';
import '../../categories/providers.dart';

/// Category dropdown (roots with their subcategories indented).
class RecurringCategoryField extends ConsumerWidget {
  const RecurringCategoryField({
    super.key,
    required this.kind,
    required this.value,
    required this.onChanged,
    this.errorText,
  });

  final CategoryKind kind;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final categories = ref.watch(categoriesProvider(kind: kind)).value ?? const <Category>[];
    final byId = ref.watch(categoriesByIdProvider);
    final items = <DropdownMenuItem<String?>>[
      DropdownMenuItem(value: null, child: Text(l10n.recurringNoCategory)),
      ...categoryMenuItems(
        categories,
        byId: byId,
        currentId: byId[value]?.kind == kind ? value : null,
      ),
    ];
    return DropdownButtonFormField<String?>(
      key: ValueKey('category-$kind-${items.length}'),
      initialValue: items.any((i) => i.value == value) ? value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: l10n.recurringFieldCategory, errorText: errorText),
      items: items,
      onChanged: onChanged,
    );
  }
}
