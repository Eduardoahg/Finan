import 'package:finan_app/features/loans/domain/amortization.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_terms_extra.dart';

/// Schedule recalculation for rate changes and per-installment insurance.
/// Integer / BigInt only; half-even rounding.
abstract final class LoanScheduleChanges {
  /// New rows for the installments a rate change affects: status `due`, nothing
  /// paid and `dueOn > effectiveOn`. Same `seq` / `dueOn`; paid or partly paid
  /// installments are never touched. [remainingPrincipalMinor] is the
  /// principal still to be spread over those rows.
  static List<PlannedInstallment> afterRateChange({
    required List<LoanInstallment> installments,
    required String effectiveOn,
    required int newRateBp,
    required Loan loan,
    required int remainingPrincipalMinor,
  }) {
    if (loan.interestMethod == InterestMethod.none) {
      throw ArgumentError.value(loan.interestMethod, 'loan', 'Loan has no interest to change');
    }
    final open = [
      for (final i in installments)
        if (i.status == InstallmentStatus.due &&
            i.paidMinor == 0 &&
            i.dueOn.compareTo(effectiveOn) > 0)
          i,
    ]..sort((a, b) => a.seq.compareTo(b.seq));
    if (open.isEmpty) return const [];

    final planned = [
      for (final i in open)
        PlannedInstallment(
          seq: i.seq,
          dueOn: i.dueOn,
          principalMinor: i.principalMinor,
          interestMinor: i.interestMinor,
          insuranceMinor: i.insuranceMinor,
        ),
    ];
    int interestOn(int balance) => Amortization.periodInterest(
      balanceMinor: balance,
      rateBp: newRateBp,
      frequency: loan.frequency,
      intervalDays: loan.intervalDays,
    );
    PlannedInstallment withInterest(PlannedInstallment p, int interest) => PlannedInstallment(
      seq: p.seq,
      dueOn: p.dueOn,
      principalMinor: p.principalMinor,
      interestMinor: interest,
      insuranceMinor: p.insuranceMinor,
    );

    switch (loan.interestMethod) {
      case InterestMethod.french:
        final rebuilt = Amortization.rebuild(
          open: planned,
          principalMinor: remainingPrincipalMinor,
          interestMinor: 0,
          rateBp: newRateBp,
          method: InterestMethod.french,
          frequency: loan.frequency,
          intervalDays: loan.intervalDays,
        );
        final insuranceBySeq = {for (final p in planned) p.seq: p.insuranceMinor};
        return [
          for (final r in rebuilt)
            PlannedInstallment(
              seq: r.seq,
              dueOn: r.dueOn,
              principalMinor: r.principalMinor,
              interestMinor: r.interestMinor,
              insuranceMinor: insuranceBySeq[r.seq] ?? 0,
            ),
        ];
      case InterestMethod.flat:
        final interest = interestOn(loan.principalMinor);
        return [for (final p in planned) withInterest(p, interest)];
      case InterestMethod.interestOnly:
        final interest = interestOn(remainingPrincipalMinor);
        return [for (final p in planned) withInterest(p, interest)];
      case InterestMethod.none:
        throw ArgumentError.value(loan.interestMethod, 'loan', 'Loan has no interest to change');
    }
  }

  /// Insurance due with the installment of [dueOn]: sum of the policies with
  /// `effectiveOn <= dueOn` and (`endsOn == null` or `dueOn < endsOn`).
  static int insuranceFor(String dueOn, List<LoanInsurance> insurances) {
    var sum = 0;
    for (final i in insurances) {
      if (i.effectiveOn.compareTo(dueOn) > 0) continue;
      final end = i.endsOn;
      if (end != null && dueOn.compareTo(end) >= 0) continue;
      sum += i.amountMinor;
    }
    return sum;
  }
}
