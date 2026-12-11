import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';

/// Payment buttons of the detail. Paying needs an active loan; "Dar por
/// perdido" only shows for receivables; "Deshacer último pago" shows
/// whenever [onUndo] is given (also on paid or written-off loans).
class LoanActions extends StatelessWidget {
  const LoanActions({
    super.key,
    required this.loan,
    required this.onPay,
    required this.onExtra,
    required this.onRepay,
    required this.onWriteOff,
    this.onUndo,
  });

  final Loan loan;
  final VoidCallback onPay;
  final VoidCallback onExtra;
  final VoidCallback onRepay;
  final VoidCallback onWriteOff;
  final VoidCallback? onUndo;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final active = loan.status == LoanStatus.active;
    final undo = onUndo;
    if (!active && undo == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: Insets.md),
      child: Wrap(
        spacing: Insets.sm,
        runSpacing: Insets.sm,
        children: [
          if (active && loan.termCount == null)
            FilledButton.icon(
              onPressed: onRepay,
              icon: const Icon(Icons.payments_outlined),
              label: Text(l10n.loanActionRepay),
            ),
          if (active && loan.termCount != null) ...[
            FilledButton.icon(
              onPressed: onPay,
              icon: const Icon(Icons.payments_outlined),
              label: Text(l10n.loanActionPay),
            ),
            OutlinedButton.icon(
              onPressed: onExtra,
              icon: const Icon(Icons.add_card_outlined),
              label: Text(l10n.loanActionExtra),
            ),
          ],
          if (active && loan.direction == LoanDirection.receivable)
            OutlinedButton.icon(
              onPressed: onWriteOff,
              icon: const Icon(Icons.cancel_outlined),
              label: Text(l10n.loanActionWriteOff),
            ),
          if (undo != null)
            TextButton.icon(
              onPressed: undo,
              icon: const Icon(Icons.undo),
              label: Text(l10n.loanActionUndo),
            ),
        ],
      ),
    );
  }
}
