import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// One chip of a [ShortcutStrip].
class ShortcutItem {
  const ShortcutItem({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.count = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  /// Shown as a badge next to the label when above zero.
  final int count;
}

/// A horizontally scrolling row of chips that jump to other screens.
class ShortcutStrip extends StatelessWidget {
  const ShortcutStrip({super.key, required this.label, required this.items});

  /// Accessible name of the whole row.
  final String label;
  final List<ShortcutItem> items;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: label,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(vertical: Insets.sm),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: Insets.sm),
            ActionChip(
              avatar: Icon(items[i].icon),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(items[i].label),
                  if (items[i].count > 0) ...[
                    const SizedBox(width: Insets.xs),
                    Badge(label: Text('${items[i].count}')),
                  ],
                ],
              ),
              onPressed: items[i].onPressed,
            ),
          ],
        ],
      ),
    ),
  );
}
