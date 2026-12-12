import 'package:finan_app/features/loans/domain/amortization.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_schedule_changes.dart';
import 'package:finan_app/features/loans/domain/loan_terms_extra.dart';
import 'package:finan_app/features/loans/domain/payment_split.dart';

/// Interest saved by an extra principal payment, per mode.
abstract final class ExtraPaymentSavings {
  /// Mirrors how the repository replans after an extra payment: partial
  /// installments keep their values, the `due` ones are replanned over what
  /// is left. Flat and none never save interest (fixed on the original
  /// principal); neither does French at rate 0. [payments] give the paid
  /// parts of partial rows (R25). The replan uses the rate in force on the
  /// first open row ([rateChanges], else the loan's own), then re-applies the
  /// changes dated inside the open rows, as the repository.
  static ({int reduceTerm, int lowerInstallment}) compute({
    required Loan loan,
    required List<LoanInstallment> installments,
    required int principalMinor,
    required List<LoanPayment> payments,
    List<LoanRateChange> rateChanges = const [],
  }) {
    const none = (reduceTerm: 0, lowerInstallment: 0);
    final remaining = loan.remainingPrincipalMinor;
    if (principalMinor <= 0 || remaining <= 0) return none;
    if (loan.interestMethod != InterestMethod.french) return none;

    final dues = [
      for (final i in installments)
        if (i.status == InstallmentStatus.due) i,
    ]..sort((a, b) => a.seq.compareTo(b.seq));
    if (dues.isEmpty) return none;
    final rateBp = LoanScheduleChanges.rateFor(dues.first.dueOn, loan.interestRateBp, rateChanges);
    if (rateBp <= 0) return none;
    var partialPrincipal = 0;
    for (final i in installments) {
      if (i.status == InstallmentStatus.partial) {
        final paid = PaymentSplit.paid(i, recorded: PaymentSplit.recorded(i.id, payments));
        partialPrincipal += PaymentSplit.remaining(i, paid: paid).principalMinor;
      }
    }
    final applied = principalMinor < remaining ? principalMinor : remaining;
    final target = remaining - applied - partialPrincipal;
    final before = [
      for (final d in dues)
        PlannedInstallment(
          seq: d.seq,
          dueOn: d.dueOn,
          principalMinor: d.principalMinor,
          interestMinor: d.interestMinor,
        ),
    ];
    if (target <= 0) {
      final all = Amortization.interestSaving(before, const []);
      return (reduceTerm: all, lowerInstallment: all);
    }
    int saving(ExtraPaymentMode mode) => Amortization.interestSaving(
      before,
      LoanScheduleChanges.withLaterChanges(
        rows: Amortization.replan(
          open: before,
          remainingPrincipalMinor: target,
          rateBp: rateBp,
          method: loan.interestMethod,
          frequency: loan.frequency,
          intervalDays: loan.intervalDays,
          mode: mode,
        ),
        changes: rateChanges,
        loan: loan,
      ),
    );
    return (
      reduceTerm: saving(ExtraPaymentMode.reduceTerm),
      lowerInstallment: saving(ExtraPaymentMode.lowerInstallment),
    );
  }
}
