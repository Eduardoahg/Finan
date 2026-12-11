import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';

/// Payment buttons of the detail. The callbacks come with the payment
/// sheets; while one is null its button is disabled with a tooltip.
class LoanActions extends StatelessWidget {
  const LoanActions({super.key, required this.loan, this.onPay, this.onExtra, this.onRepay});

  final Loan loan;
  final VoidCallback? onPay;
  final VoidCallback? onExtra;
  final VoidCallback? onRepay;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (loan.status != LoanStatus.active) return const SizedBox.shrink();

    Widget button(String label, IconData icon, VoidCallback? onTap, {bool primary = false}) {
      final child = primary
          ? FilledButton.icon(onPressed: onTap, icon: Icon(icon), label: Text(label))
          : OutlinedButton.icon(onPressed: onTap, icon: Icon(icon), label: Text(label));
      return onTap == null ? Tooltip(message: l10n.loanActionSoon, child: child) : child;
    }

    return Wrap(
      spacing: Insets.sm,
      runSpacing: Insets.sm,
      children: loan.termCount == null
          ? [button(l10n.loanActionRepay, Icons.payments_outlined, onRepay, primary: true)]
          : [
              button(l10n.loanActionPay, Icons.payments_outlined, onPay, primary: true),
              button(l10n.loanActionExtra, Icons.add_card_outlined, onExtra),
            ],
    );
  }
}
