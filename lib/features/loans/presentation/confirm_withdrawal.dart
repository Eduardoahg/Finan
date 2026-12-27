import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/logging/app_logger.dart';
import '../../accounts/domain/account.dart';
import '../../savings/domain/savings_profile.dart';
import '../../savings/domain/withdrawal_lock.dart';
import '../../savings/presentation/withdrawal_lock.dart';
import '../../savings/providers.dart';
import '../domain/loan.dart';
import 'guarantee_shortfall.dart';
import 'loan_payment_context.dart';

/// Asks before [amountMinor] leaves [account] on the local date [on] when it
/// is locked savings, or when loans pledge more than what stays.
/// It warns, it does not block: true when there is nothing to warn about or
/// the user records it anyway. A failed read means no known lock.
/// [returnedMinor] is what the edited entry had already taken out.
Future<bool> confirmWithdrawal(
  BuildContext context,
  WidgetRef ref, {
  required Account account,
  required int amountMinor,
  required String on,
  int returnedMinor = 0,
}) async {
  // Only savings accounts can be locked or pledged.
  if (account.type != AccountType.savings) return true;
  final (profile, shortfall) = await (
    _profile(ref, account.id),
    guaranteeShortfall(
      ref,
      accountId: account.id,
      withdrawMinor: amountMinor,
      returnedMinor: returnedMinor,
    ),
  ).wait;
  final lock = WithdrawalLock.reason(profile, on);
  if (!context.mounted) return false;
  if (lock == null && shortfall == null) return true;
  return confirmLockedWithdrawal(
    context,
    lock: lock,
    guaranteeShortfallMinor: shortfall,
    currencyCode: account.currencyCode,
  );
}

/// The listener keeps the auto-disposed provider alive while it loads.
Future<SavingsProfile?> _profile(WidgetRef ref, String accountId) async {
  final profile = ref.listenManual(savingsProfileProvider(accountId).future, (_, _) {});
  try {
    return await profile.read();
  } on Object catch (error, stack) {
    AppLogger.error('Savings profile read failed before a withdrawal', error, stack);
    return null;
  } finally {
    profile.close();
  }
}

/// [confirmWithdrawal] for a payment of [accountMinor] out of the loan's
/// payment account. Collecting a loan brings money in, so it never asks.
Future<bool> confirmLoanPayment(
  BuildContext context,
  WidgetRef ref,
  LoanPaymentContext loan, {
  required int accountMinor,
  required String paidOn,
}) async {
  if (loan.loan.direction != LoanDirection.payable) return true;
  return confirmWithdrawal(
    context,
    ref,
    account: loan.account,
    amountMinor: accountMinor,
    on: paidOn,
  );
}
