import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Colors to pick one from, each with its name for screen readers and as a
/// tooltip.
class ColorSwatches extends StatelessWidget {
  const ColorSwatches({
    super.key,
    required this.tokens,
    required this.colorOf,
    required this.value,
    required this.onChanged,
  });

  final List<String> tokens;
  final Color Function(String token) colorOf;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.finanColors;
    return Wrap(
      spacing: Insets.sm,
      runSpacing: Insets.sm,
      children: [
        for (final token in tokens)
          Tooltip(
            message: context.l10n.colorName(token),
            excludeFromSemantics: true,
            child: Semantics(
              label: context.l10n.colorName(token),
              selected: token == value,
              button: true,
              child: InkWell(
                key: ValueKey('color-$token'),
                onTap: () => onChanged(token),
                borderRadius: BorderRadius.circular(Radii.md),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colorOf(token),
                    borderRadius: BorderRadius.circular(Radii.md),
                    border: Border.all(
                      color: token == value ? colors.textPrimary : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: token == value
                      ? Icon(Icons.check, size: 18, color: colors.background)
                      : null,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
