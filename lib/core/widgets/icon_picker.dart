import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'app_icons.dart';
import 'common.dart';

/// Every icon of the catalog, to pick one. With [original] the first one is
/// the icon used when nothing is chosen, and picking it gives null.
class IconGrid extends StatelessWidget {
  const IconGrid({
    super.key,
    required this.value,
    required this.color,
    required this.onChanged,
    this.original,
  });

  final String? value;
  final Color color;
  final ValueChanged<String?> onChanged;
  final IconData? original;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget button(String? key, IconData icon, String name) {
      final selected = key == value;
      return IconButton(
        tooltip: name,
        isSelected: selected,
        style: IconButton.styleFrom(
          backgroundColor: selected ? color.withValues(alpha: 0.16) : null,
        ),
        icon: Icon(icon, color: selected ? color : null),
        onPressed: () => onChanged(key),
      );
    }

    return Wrap(
      spacing: Insets.xs,
      runSpacing: Insets.xs,
      children: [
        if (original case final icon?) button(null, icon, l10n.iconOriginal),
        for (final entry in AppIcons.byKey.entries)
          button(entry.key, entry.value, l10n.iconName(entry.key)),
      ],
    );
  }
}

/// The chosen icon in a form; tapping it opens [IconGrid].
class IconField extends StatelessWidget {
  const IconField({
    super.key,
    required this.value,
    required this.color,
    required this.original,
    required this.onChanged,
  });

  final String? value;
  final Color color;

  /// Shown while nothing is chosen.
  final IconData original;
  final ValueChanged<String?> onChanged;

  Future<void> _pick(BuildContext context) async {
    // A record, so that "the original" is not taken for a cancel.
    final picked = await showDialog<({String? key})>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.categoryIcon),
        content: SizedBox(
          width: 380,
          child: SingleChildScrollView(
            child: IconGrid(
              value: value,
              color: color,
              original: original,
              onChanged: (key) => Navigator.pop(context, (key: key)),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.commonCancel),
          ),
        ],
      ),
    );
    if (picked != null) onChanged(picked.key);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final known = AppIcons.byKey.containsKey(value);
    return InkWell(
      borderRadius: BorderRadius.circular(Radii.md),
      onTap: () => _pick(context),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: l10n.categoryIcon,
          suffixIcon: Icon(Icons.arrow_drop_down, color: context.finanColors.textSecondary),
        ),
        child: Row(
          children: [
            TokenAvatar(
              icon: AppIcons.of(value, fallback: original),
              color: color,
              size: 24,
            ),
            const SizedBox(width: Insets.sm),
            Expanded(child: Text(known ? l10n.iconName(value!) : l10n.iconOriginal)),
          ],
        ),
      ),
    );
  }
}
