import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/icon_picker.dart';
import '../../../l10n/l10n.dart';
import '../domain/category.dart';
import '../providers.dart';

class CategoriesPage extends ConsumerStatefulWidget {
  const CategoriesPage({super.key});

  @override
  ConsumerState<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends ConsumerState<CategoriesPage> {
  CategoryKind _kind = CategoryKind.expense;
  bool _showArchived = false;

  Future<void> _edit({Category? category, Category? parent}) => showDialog<void>(
    context: context,
    builder: (_) => _CategoryDialog(kind: _kind, category: category, parent: parent),
  );

  Future<void> _toggleArchive(Category c) async {
    final result = await ref
        .read(categoryRepositoryProvider)
        .setArchived(c.id, archived: !c.isArchived);
    if (!mounted) return;
    switch (result) {
      case Ok():
        showMessage(
          context,
          c.isArchived ? context.l10n.categoryRestored : context.l10n.categoryArchived,
        );
      case Err(:final failure):
        handleFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.finanColors;
    final categories =
        ref.watch(categoriesProvider(kind: _kind, includeArchived: _showArchived)).value ??
        const [];
    final roots = categories.where((c) => c.isRoot).toList();

    Widget avatar(Category c, double size) =>
        TokenAvatar(icon: AppIcons.of(c.icon), color: colors.token(c.colorToken), size: size);

    Widget tile(Category c, {Category? parent}) => ListTile(
      contentPadding: EdgeInsets.only(left: parent == null ? Insets.lg : 72, right: Insets.xs),
      leading: parent == null ? avatar(c, 36) : avatar(c.lookingLike(parent), 28),
      title: Text(c.name),
      subtitle: c.isArchived ? Text(context.l10n.commonArchived) : null,
      onTap: () => _edit(category: c, parent: parent),
      trailing: PopupMenuButton<String>(
        tooltip: context.l10n.commonOptions,
        onSelected: (v) => switch (v) {
          'sub' => _edit(parent: c),
          'edit' => _edit(category: c, parent: parent),
          _ => _toggleArchive(c),
        },
        itemBuilder: (_) => [
          if (parent == null) PopupMenuItem(value: 'sub', child: Text(context.l10n.categoryAddSub)),
          PopupMenuItem(value: 'edit', child: Text(context.l10n.commonEdit)),
          PopupMenuItem(
            value: 'archive',
            child: Text(c.isArchived ? context.l10n.commonRestore : context.l10n.commonArchive),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.categoriesTitle),
        actions: [
          IconButton(
            tooltip: _showArchived
                ? context.l10n.commonHideArchived
                : context.l10n.commonShowArchived,
            icon: Icon(_showArchived ? Icons.inventory_2 : Icons.inventory_2_outlined),
            onPressed: () => setState(() => _showArchived = !_showArchived),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _edit,
        icon: const Icon(Icons.add),
        label: Text(context.l10n.categoryFieldLabel),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.sm, Insets.lg, 96),
        children: [
          ConstrainedContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<CategoryKind>(
                  segments: [
                    ButtonSegment(value: CategoryKind.expense, label: Text(context.l10n.expenses)),
                    ButtonSegment(value: CategoryKind.income, label: Text(context.l10n.income)),
                  ],
                  selected: {_kind},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) => setState(() => _kind = s.first),
                ),
                const SizedBox(height: Insets.lg),
                for (final root in roots) ...[
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        tile(root),
                        for (final c in categories.where((c) => c.parentId == root.id)) ...[
                          const Divider(indent: 72),
                          tile(c, parent: root),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: Insets.md),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryDialog extends ConsumerStatefulWidget {
  const _CategoryDialog({required this.kind, this.category, this.parent});

  final CategoryKind kind;
  final Category? category;

  /// Category it hangs from; null for a main one.
  final Category? parent;

  @override
  ConsumerState<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends ConsumerState<_CategoryDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.category?.name ?? '');
  late final Category? _look = widget.category?.lookingLike(widget.parent) ?? widget.parent;
  late String _color = _look?.colorToken ?? Category.defaultColor;
  late String? _icon = _look?.icon;
  String? _error;

  bool get _isChild => widget.parent != null;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final existing = widget.category;
    final category =
        existing?.copyWith(name: _name.text, colorToken: _color, icon: _icon) ??
        Category(
          id: '',
          kind: widget.kind,
          name: _name.text,
          parentId: widget.parent?.id,
          colorToken: _color,
          icon: _icon,
          sortOrder: 999,
        );
    final result = await ref.read(categoryRepositoryProvider).save(category);
    if (!mounted) return;
    switch (result) {
      case Ok():
        Navigator.pop(context);
      case Err(:final failure):
        setState(
          () => _error = (failure is ValidationFailure
              ? failure.fieldErrors.values.first
              : failure.message),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.category == null
            ? (_isChild ? context.l10n.categoryNewSub : context.l10n.categoryNew)
            : context.l10n.categoryEdit,
      ),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _name,
                autofocus: true,
                maxLength: 60,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: context.l10n.commonName,
                  errorText: _error,
                  counterText: '',
                ),
                onSubmitted: (_) => _save(),
              ),
              formGap,
              Text(context.l10n.commonColor, style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: Insets.sm),
              ColorTokenPicker(value: _color, onChanged: (c) => setState(() => _color = c)),
              formGap,
              Text(context.l10n.categoryIcon, style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: Insets.sm),
              IconGrid(
                value: _icon,
                color: context.finanColors.token(_color),
                onChanged: (icon) => setState(() => _icon = icon),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l10n.commonCancel)),
        FilledButton(onPressed: _save, child: Text(context.l10n.commonSave)),
      ],
    );
  }
}
