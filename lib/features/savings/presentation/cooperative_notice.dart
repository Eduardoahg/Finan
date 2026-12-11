import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';

/// Informative line shown for cooperative savings (icon + text, never
/// color alone).
class CooperativeNotice extends StatelessWidget {
  const CooperativeNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.finanColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, size: 18, color: colors.warning),
        const SizedBox(width: Insets.sm),
        Expanded(
          child: Text(
            context.l10n.savingsCooperativeNotice,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
