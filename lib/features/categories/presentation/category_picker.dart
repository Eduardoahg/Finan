import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../../transactions/providers.dart';
import '../domain/category.dart';
import '../providers.dart';

/// Width from which the picker opens as a dialog instead of a bottom sheet.
const _dialogMinWidth = 600.0;

/// Lowercases and strips Spanish diacritics so "COMÍ" matches "Comida".
String _fold(String input) {
  const from = 'áéíóúüñ';
  const to = 'aeiouun';
  final buffer = StringBuffer();
  for (final rune in input.toLowerCase().runes) {
    final ch = String.fromCharCode(rune);
    final i = from.indexOf(ch);
    buffer.write(i >= 0 ? to[i] : ch);
  }
  return buffer.toString();
}

/// Opens the category picker. Returns `null` when dismissed and `(id: null)`
/// for "Sin categoría".
Future<({String? id})?> showCategoryPicker(
  BuildContext context, {
  required CategoryKind kind,
  required TransactionKind txKind,
  String? selectedId,
}) {
  Widget content() => _CategoryPickerContent(kind: kind, txKind: txKind, selectedId: selectedId);
  if (MediaQuery.sizeOf(context).width < _dialogMinWidth) {
    return showModalBottomSheet<({String? id})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => content(),
    );
  }
  return showDialog<({String? id})>(
    context: context,
    builder: (_) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, maxHeight: 640),
        child: content(),
      ),
    ),
  );
}

/// Tappable form field that shows the chosen category and opens the picker.
class CategoryPickerField extends ConsumerWidget {
  const CategoryPickerField({
    super.key,
    required this.kind,
    required this.txKind,
    required this.value,
    required this.onChanged,
    this.errorText,
  });

  final CategoryKind kind;
  final TransactionKind txKind;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    // Archived ones included: a saved movement keeps its category.
    final byId = ref.watch(categoriesByIdProvider);
    final saved = byId[value];
    final selected = saved != null && saved.kind == kind ? shownCategory(saved, byId) : null;
    final label = selected?.name ?? l10n.categoryPickerNone;
    return InkWell(
      borderRadius: BorderRadius.circular(Radii.md),
      onTap: () async {
        final picked = await showCategoryPicker(
          context,
          kind: kind,
          txKind: txKind,
          selectedId: selected?.id,
        );
        if (picked != null) onChanged(picked.id);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: l10n.categoryFieldLabel,
          errorText: errorText,
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: Row(
          children: [
            if (selected != null) ...[
              TokenAvatar(
                icon: AppIcons.of(selected.icon),
                color: colors.token(selected.colorToken),
                size: 24,
              ),
              const SizedBox(width: Insets.sm),
            ],
            Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
    );
  }
}

class _CategoryPickerContent extends ConsumerStatefulWidget {
  const _CategoryPickerContent({
    required this.kind,
    required this.txKind,
    required this.selectedId,
  });

  final CategoryKind kind;
  final TransactionKind txKind;
  final String? selectedId;

  @override
  ConsumerState<_CategoryPickerContent> createState() => _CategoryPickerContentState();
}

class _CategoryPickerContentState extends ConsumerState<_CategoryPickerContent> {
  String _query = '';
  Category? _expanded;

  void _pick(String? id) => Navigator.of(context).pop<({String? id})>((id: id));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final theme = Theme.of(context);
    final all = ref.watch(categoriesProvider(kind: widget.kind)).value ?? const <Category>[];
    final recentIds = ref.watch(recentCategoryIdsProvider(widget.txKind)).value ?? const [];
    final byId = {for (final c in all) c.id: c};
    final childrenOf = <String, List<Category>>{};
    for (final c in all) {
      final parent = c.parentId;
      if (parent != null) (childrenOf[parent] ??= []).add(c);
    }
    final needle = _fold(_query.trim());
    final roots = [
      for (final r in all)
        if (r.isRoot &&
            (needle.isEmpty ||
                _fold(r.name).contains(needle) ||
                (childrenOf[r.id] ?? const []).any((c) => _fold(c.name).contains(needle))))
          r,
    ];
    final recents = [
      for (final id in recentIds)
        if (byId[id] != null) byId[id]!,
    ];
    final expanded = _expanded;

    final selectedId = widget.selectedId;
    // A root tile is marked when it or one of its children is the current value.
    final selectedRootId = selectedId == null ? null : (byId[selectedId]?.parentId ?? selectedId);

    // ChoiceChip shows a check mark when selected, so color is not the only cue.
    Widget chip(String label, String? id, {Category? category}) => ChoiceChip(
      avatar: category == null
          ? null
          : Icon(AppIcons.of(category.icon), color: colors.token(category.colorToken), size: 18),
      label: Text(label),
      selected: id == selectedId,
      onSelected: (_) => _pick(id),
    );

    Widget body;
    if (expanded != null) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: l10n.categoryPickerBack,
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() => _expanded = null),
              ),
              TokenAvatar(
                icon: AppIcons.of(expanded.icon),
                color: colors.token(expanded.colorToken),
                size: 32,
              ),
              const SizedBox(width: Insets.sm),
              Expanded(child: Text(expanded.name, style: theme.textTheme.titleMedium)),
            ],
          ),
          const SizedBox(height: Insets.sm),
          Wrap(
            spacing: Insets.sm,
            runSpacing: Insets.sm,
            children: [
              chip(l10n.categoryPickerGeneral(expanded.name), expanded.id, category: expanded),
              for (final child in childrenOf[expanded.id] ?? const <Category>[])
                chip(child.name, child.id, category: child.lookingLike(expanded)),
            ],
          ),
        ],
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (needle.isEmpty && recents.isNotEmpty) ...[
            Text(l10n.categoryPickerRecents, style: theme.textTheme.titleSmall),
            const SizedBox(height: Insets.sm),
            Wrap(
              spacing: Insets.sm,
              runSpacing: Insets.sm,
              children: [
                for (final c in recents) chip(c.name, c.id, category: shownCategory(c, byId)),
              ],
            ),
            const SizedBox(height: Insets.lg),
          ],
          GridView.extent(
            maxCrossAxisExtent: 104,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: Insets.sm,
            crossAxisSpacing: Insets.sm,
            childAspectRatio: 0.9,
            children: [
              for (final root in roots)
                _RootTile(
                  category: root,
                  selected: root.id == selectedRootId,
                  onTap: () {
                    if ((childrenOf[root.id] ?? const []).isEmpty) {
                      _pick(root.id);
                    } else {
                      setState(() => _expanded = root);
                    }
                  },
                ),
            ],
          ),
        ],
      );
    }

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.sm, Insets.lg, Insets.sm),
              child: TextField(
                decoration: InputDecoration(
                  labelText: l10n.categoryPickerSearch,
                  prefixIcon: const Icon(Icons.search),
                ),
                onChanged: (v) => setState(() {
                  _query = v;
                  _expanded = null;
                }),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.label_off_outlined),
              title: Text(l10n.categoryPickerNone),
              selected: selectedId == null,
              onTap: () => _pick(null),
            ),
            Flexible(
              child: SingleChildScrollView(padding: const EdgeInsets.all(Insets.lg), child: body),
            ),
          ],
        ),
      ),
    );
  }
}

/// One root category in the picker grid. When [selected], it gets a border,
/// a check badge and the selected semantics flag (not color alone).
class _RootTile extends StatelessWidget {
  const _RootTile({required this.category, required this.selected, required this.onTap});

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.finanColors;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final radius = BorderRadius.circular(Radii.md);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? scheme.secondaryContainer : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: selected ? BorderSide(color: scheme.primary, width: 2) : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(Insets.xs),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Badge(
                  isLabelVisible: selected,
                  backgroundColor: scheme.primary,
                  label: Icon(Icons.check, size: 12, color: scheme.onPrimary),
                  child: TokenAvatar(
                    icon: AppIcons.of(category.icon),
                    color: colors.token(category.colorToken),
                    size: 44,
                  ),
                ),
                const SizedBox(height: Insets.xs),
                Text(
                  category.name,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: selected
                      ? theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: scheme.onSecondaryContainer,
                        )
                      : theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
