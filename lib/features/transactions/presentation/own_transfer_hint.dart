import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';

/// Nudges whoever picked "Entre mis cuentas" to pay someone else as an expense.
class OwnTransferHint extends StatelessWidget {
  const OwnTransferHint({super.key, required this.onUseExpense});

  final VoidCallback onUseExpense;

  @override
  Widget build(BuildContext context) {
    final colors = context.finanColors;
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.transfer.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: colors.transfer),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Insets.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 20, color: colors.transfer),
                const SizedBox(width: Insets.sm),
                Expanded(
                  child: Text(l10n.txTransferHint, style: Theme.of(context).textTheme.bodyMedium),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: onUseExpense, child: Text(l10n.txTransferHintAction)),
            ),
          ],
        ),
      ),
    );
  }
}
