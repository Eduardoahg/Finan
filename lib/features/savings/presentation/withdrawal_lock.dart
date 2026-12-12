import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../l10n/l10n.dart';
import '../domain/withdrawal_lock.dart';
import 'savings_labels.dart';

/// Asks before taking money out of a locked or pledged savings account. It
/// warns, it does not block: returns true when the user chooses to record it
/// anyway. One dialog carries every reason: the savings [lock] and/or the
/// loan guarantee ([guaranteeShortfallMinor] below the committed amount, in
/// [currencyCode]).
Future<bool> confirmLockedWithdrawal(
  BuildContext context, {
  SavingsLockReason? lock,
  int? guaranteeShortfallMinor,
  String? currencyCode,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => WithdrawalLockDialog(
      reason: lock,
      guaranteeShortfallMinor: guaranteeShortfallMinor,
      currencyCode: currencyCode,
    ),
  );
  return confirmed ?? false;
}

class WithdrawalLockDialog extends StatelessWidget {
  const WithdrawalLockDialog({
    super.key,
    this.reason,
    this.guaranteeShortfallMinor,
    this.currencyCode,
  }) : assert(
         reason != null || (guaranteeShortfallMinor != null && currencyCode != null),
         'needs a lock or a guarantee shortfall',
       );

  final SavingsLockReason? reason;
  final int? guaranteeShortfallMinor;
  final String? currencyCode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final lock = reason;
    final shortfall = guaranteeShortfallMinor;
    final lockBody = switch (lock) {
      null => null,
      LockedContributions() => l10n.savingsLockContributionsBody,
      LockedProgrammed(:final until) => l10n.savingsLockProgrammedBody(SavingsFormat.date(until)),
      LockedCertificate(:final maturityOn) => l10n.savingsLockCertificateBody(
        SavingsFormat.date(maturityOn),
      ),
    };
    return AlertDialog(
      icon: Icon(
        lock != null ? Icons.lock_outline : Icons.account_balance_outlined,
        color: context.finanColors.warning,
      ),
      title: Text(lock != null ? l10n.savingsLockDialogTitle : l10n.guaranteeDialogTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (lockBody != null) Text(lockBody),
          if (lockBody != null && shortfall != null) const SizedBox(height: Insets.md),
          if (shortfall != null)
            Wrap(
              spacing: Insets.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(l10n.guaranteeShortfallBefore, style: text.bodyMedium),
                AmountText(
                  shortfall,
                  currencyCode!,
                  style: AppTextStyles.amountSmall,
                  textAlign: TextAlign.start,
                ),
                Text(l10n.guaranteeShortfallAfter, style: text.bodyMedium),
              ],
            ),
        ],
      ),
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
