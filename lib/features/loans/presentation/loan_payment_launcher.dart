import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';
import '../domain/loan_terms_extra.dart';
import '../providers.dart';
import 'change_rate_sheet.dart';
import 'extra_payment_sheet.dart';
import 'insurance_sheet.dart';
import 'pay_installment_sheet.dart';
import 'unscheduled_payment_sheet.dart';

/// Opens a payment sheet: a bottom sheet on phones, a dialog elsewhere.
Future<T?> _showSheet<T>(BuildContext context, Widget child) {
  if (MediaQuery.sizeOf(context).width < Breakpoints.medium) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => child,
    );
  }
  return showDialog<T>(
    context: context,
    builder: (_) => Dialog(
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child),
    ),
  );
}

bool _hasAccount(BuildContext context, Loan loan) {
  if (loan.paymentAccountId != null) return true;
  showMessage(context, context.l10n.loanPayNoAccount);
  return false;
}

/// "Registrar pago". An excess over the installment is paid as principal
/// in the same sheet and the same save.
Future<void> payInstallment(BuildContext context, Loan loan) async {
  if (!_hasAccount(context, loan)) return;
  final done = await _showSheet<bool>(context, PayInstallmentSheet(loanId: loan.id));
  if (done == true && context.mounted) showMessage(context, context.l10n.loanPaySaved);
}

/// "Abono extra".
Future<void> payExtra(BuildContext context, Loan loan) async {
  if (!_hasAccount(context, loan)) return;
  final done = await _showSheet<bool>(context, ExtraPaymentSheet(loanId: loan.id));
  if (done == true && context.mounted) showMessage(context, context.l10n.loanExtraSaved);
}

/// Adds, reprices or ends an insurance in a sheet; the saved message is the
/// same for the three.
Future<void> manageInsurance(
  BuildContext context,
  Loan loan,
  InsuranceSheetMode mode, {
  LoanInsurance? insurance,
}) async {
  final done = await _showSheet<bool>(
    context,
    InsuranceSheet(loan: loan, mode: mode, insurance: insurance),
  );
  if (done == true && context.mounted) showMessage(context, context.l10n.loanInsuranceSaved);
}

/// "Cambiar tasa".
Future<void> changeRate(BuildContext context, Loan loan) async {
  final done = await _showSheet<bool>(context, ChangeRateSheet(loan: loan));
  if (done == true && context.mounted) showMessage(context, context.l10n.loanRateSaved);
}

/// "Deshacer último cambio de tasa": the repository refuses it once an
/// installment due after the change has a payment.
Future<void> undoRateChange(BuildContext context, WidgetRef ref, Loan loan) async {
  final l10n = context.l10n;
  final result = await ref.read(loanRepositoryProvider).undoLastRateChange(loan.id);
  if (!context.mounted) return;
  switch (result) {
    case Ok():
      showMessage(context, l10n.loanRateUndone);
    case Err():
      showMessage(context, l10n.loanRateUndoFailed);
  }
}

/// "Registrar abono" (loan without term).
Future<void> recordUnscheduled(BuildContext context, Loan loan) async {
  if (!_hasAccount(context, loan)) return;
  final done = await _showSheet<bool>(context, UnscheduledPaymentSheet(loanId: loan.id));
  if (done == true && context.mounted) showMessage(context, context.l10n.loanExtraSaved);
}

Future<bool> _confirm(
  BuildContext context,
  String title,
  String body,
  String confirm, {
  Widget? detail,
}) async {
  final l10n = context.l10n;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: detail == null
          ? Text(body)
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(body),
                const SizedBox(height: Insets.md),
                detail,
              ],
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.loanDialogCancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: context.finanColors.warning,
            foregroundColor: context.finanColors.surface,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return ok == true;
}

/// "Dar por perdido" (receivable only), after confirmation.
Future<void> writeOffLoan(BuildContext context, WidgetRef ref, Loan loan) async {
  final l10n = context.l10n;
  final confirmed = await _confirm(
    context,
    l10n.loanWriteOffTitle,
    l10n.loanWriteOffBody(loan.name),
    l10n.loanActionWriteOff,
  );
  if (!confirmed || !context.mounted) return;
  final result = await ref.read(loanRepositoryProvider).writeOff(loan.id);
  if (!context.mounted) return;
  switch (result) {
    case Ok():
      showMessage(context, l10n.loanWrittenOff);
    case Err(:final failure):
      handleFailure(context, failure);
  }
}

/// "Deshacer último pago", after a confirmation that names [target] (the
/// payment the repository will revert: its date and total, R32).
Future<void> undoLastPayment(
  BuildContext context,
  WidgetRef ref,
  Loan loan,
  LoanPayment target,
) async {
  final l10n = context.l10n;
  final total =
      target.principalMinor + target.interestMinor + target.feeMinor + target.insuranceMinor;
  final confirmed = await _confirm(
    context,
    l10n.loanUndoTitle,
    l10n.loanUndoBody,
    l10n.loanUndoConfirm,
    detail: Row(
      children: [
        Expanded(
          child: Text(l10n.loanUndoTarget(LocalDates.short(LocalDates.parse(target.paidOn)))),
        ),
        AmountText(total, loan.currencyCode),
      ],
    ),
  );
  if (!confirmed || !context.mounted) return;
  final result = await ref.read(loanRepositoryProvider).deleteLastPayment(loan.id);
  if (!context.mounted) return;
  switch (result) {
    case Ok():
      showMessage(context, l10n.loanUndone);
    case Err(:final failure):
      handleFailure(context, failure);
  }
}
