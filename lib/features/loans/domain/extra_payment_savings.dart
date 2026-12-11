import 'package:finan_app/features/loans/domain/amortization.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/payment_split.dart';

/// Interest saved by an extra principal payment, per mode.
abstract final class ExtraPaymentSavings {
  /// Mirrors how the repository replans after an extra payment: partial
  /// installments keep their values, the `due` ones are replanned over what
  /// is left. Flat and none never save interest (fixed on the original
  /// principal); neither does French at rate 0.
  static ({int reduceTerm, int lowerInstallment}) compute({
    required Loan loan,
    required List<LoanInstallment> installments,
    required int principalMinor,
  }) {
    const none = (reduceTerm: 0, lowerInstallment: 0);
    final remaining = loan.remainingPrincipalMinor;
    if (principalMinor <= 0 || remaining <= 0) return none;
    if (loan.interestMethod != InterestMethod.french || loan.interestRateBp <= 0) return none;

    final dues = [
      for (final i in installments)
        if (i.status == InstallmentStatus.due) i,
    ]..sort((a, b) => a.seq.compareTo(b.seq));
    if (dues.isEmpty) return none;
    var partialPrincipal = 0;
    for (final i in installments) {
      if (i.status == InstallmentStatus.partial) {
        partialPrincipal += PaymentSplit.remaining(i).principalMinor;
      }
    }
    final applied = principalMinor < remaining ? principalMinor : remaining;
    final target = remaining - applied - partialPrincipal;
    final before = [
      for (final d in dues)
        (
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
      Amortization.replan(
        open: before,
        remainingPrincipalMinor: target,
        rateBp: loan.interestRateBp,
        method: loan.interestMethod,
        frequency: loan.frequency,
        intervalDays: loan.intervalDays,
        mode: mode,
      ),
    );
    return (
      reduceTerm: saving(ExtraPaymentMode.reduceTerm),
      lowerInstallment: saving(ExtraPaymentMode.lowerInstallment),
    );
  }
}
