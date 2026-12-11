import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/l10n.dart';
import '../domain/withdrawal_lock.dart';
import 'savings_labels.dart';

/// Asks before taking money out of a locked savings account. It warns, it
/// does not block: returns true when the user chooses to record it anyway.
Future<bool> confirmLockedWithdrawal(BuildContext context, SavingsLockReason reason) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => WithdrawalLockDialog(reason: reason),
  );
  return confirmed ?? false;
}

class WithdrawalLockDialog extends StatelessWidget {
  const WithdrawalLockDialog({super.key, required this.reason});

  final SavingsLockReason reason;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final body = switch (reason) {
      LockedContributions() => l10n.savingsLockContributionsBody,
      LockedProgrammed(:final until) => l10n.savingsLockProgrammedBody(SavingsFormat.date(until)),
      LockedCertificate(:final maturityOn) => l10n.savingsLockCertificateBody(
        SavingsFormat.date(maturityOn),
      ),
    };
    return AlertDialog(
      icon: Icon(Icons.lock_outline, color: context.finanColors.warning),
      title: Text(l10n.savingsLockDialogTitle),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.savingsLockCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.savingsLockConfirm),
        ),
      ],
    );
  }
}
