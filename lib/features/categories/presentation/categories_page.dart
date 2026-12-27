import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icons.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/form_fields.dart';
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

  Future<void> _edit({Category? category, String? parentId}) => showDialog<void>(
    context: context,
    builder: (_) => _CategoryDialog(kind: _kind, category: category, parentId: parentId),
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

    Widget tile(Category c, {bool child = false}) => ListTile(
      contentPadding: EdgeInsets.only(left: child ? 72 : Insets.lg, right: Insets.xs),
      leading: child
          ? null
          : TokenAvatar(icon: AppIcons.of(c.icon), color: colors.token(c.colorToken), size: 36),
      title: Text(c.name),
      subtitle: c.isArchived ? Text(context.l10n.commonArchived) : null,
      onTap: () => _edit(category: c),
      trailing: PopupMenuButton<String>(
        tooltip: context.l10n.commonOptions,
        onSelected: (v) => switch (v) {
          'sub' => _edit(parentId: c.id),
          'edit' => _edit(category: c),
          _ => _toggleArchive(c),
        },
        itemBuilder: (_) => [
          if (!child) PopupMenuItem(value: 'sub', child: Text(context.l10n.categoryAddSub)),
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
                          tile(c, child: true),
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
  const _CategoryDialog({required this.kind, this.category, this.parentId});

  final CategoryKind kind;
  final Category? category;
  final String? parentId;

  @override
  ConsumerState<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends ConsumerState<_CategoryDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.category?.name ?? '');
  late String _color = widget.category?.colorToken ?? 'slate';
  late String? _icon = widget.category?.icon;
  String? _error;

  bool get _isChild => (widget.category?.parentId ?? widget.parentId) != null;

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
          parentId: widget.parentId,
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
    final colors = context.finanColors;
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
              if (!_isChild) ...[
                formGap,
                Text(context.l10n.commonColor, style: Theme.of(context).textTheme.labelSmall),
                const SizedBox(height: Insets.sm),
                ColorTokenPicker(value: _color, onChanged: (c) => setState(() => _color = c)),
                formGap,
                Text(context.l10n.categoryIcon, style: Theme.of(context).textTheme.labelSmall),
                const SizedBox(height: Insets.sm),
                Wrap(
                  spacing: Insets.xs,
                  runSpacing: Insets.xs,
                  children: [
                    for (final entry in AppIcons.byKey.entries)
                      IconButton(
                        tooltip: context.l10n.iconName(entry.key),
                        isSelected: _icon == entry.key,
                        style: IconButton.styleFrom(
                          backgroundColor: _icon == entry.key
                              ? colors.token(_color).withValues(alpha: 0.16)
                              : null,
                        ),
                        icon: Icon(
                          entry.value,
                          color: _icon == entry.key ? colors.token(_color) : null,
                        ),
                        onPressed: () => setState(() => _icon = entry.key),
                      ),
                  ],
                ),
              ],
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
