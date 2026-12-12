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
  ///
  /// French rows get a fresh level payment unless [levelPaymentMinor] is
  /// given: then that payment is kept (principal + interest of every row but
  /// the last), which is how an undo gets back the rows of the earlier rate
  /// to the minor unit instead of re-deriving the payment from the balance.
  static List<PlannedInstallment> afterRateChange({
    required List<LoanInstallment> installments,
    required String effectiveOn,
    required int newRateBp,
    required Loan loan,
    required int remainingPrincipalMinor,
    int? levelPaymentMinor,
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
        var rebuilt = Amortization.rebuild(
          open: planned,
          principalMinor: remainingPrincipalMinor,
          interestMinor: 0,
          rateBp: newRateBp,
          method: InterestMethod.french,
          frequency: loan.frequency,
          intervalDays: loan.intervalDays,
        );
        if (levelPaymentMinor != null && newRateBp > 0 && remainingPrincipalMinor > 0) {
          // replan keeps the payment of the first open row (reduce-term mode).
          final withPayment = Amortization.replan(
            open: [
              PlannedInstallment(
                seq: planned.first.seq,
                dueOn: planned.first.dueOn,
                principalMinor: levelPaymentMinor,
                interestMinor: 0,
              ),
              ...planned.skip(1),
            ],
            remainingPrincipalMinor: remainingPrincipalMinor,
            rateBp: newRateBp,
            method: InterestMethod.french,
            frequency: loan.frequency,
            intervalDays: loan.intervalDays,
            mode: ExtraPaymentMode.reduceTerm,
          );
          // A payment that clears the balance early would drop rows: not a
          // schedule of the same length, so keep the re-derived one.
          if (withPayment.length == planned.length) rebuilt = withPayment;
        }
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

  /// The rate changes a replan priced at `rateFor(firstDueOn, …)` leaves
  /// out: those with `effectiveOn >= firstDueOn` (rateFor counts only
  /// `effectiveOn < dueOn`), oldest first. Each must be re-applied with
  /// [afterRateChange] to the rows due after it.
  static List<LoanRateChange> laterThan(String firstDueOn, List<LoanRateChange> changes) => [
    for (final c in changes)
      if (c.effectiveOn.compareTo(firstDueOn) >= 0) c,
  ]..sort((a, b) => a.effectiveOn.compareTo(b.effectiveOn));

  /// French [rows] (open, nothing paid, oldest first) replanned at the rate in
  /// force on the first, with every change of [laterThan] re-applied in date
  /// order exactly as [afterRateChange] does for a rate change. Other methods
  /// come back unchanged: their replan keeps the interest stored on the rows.
  static List<PlannedInstallment> withLaterChanges({
    required List<PlannedInstallment> rows,
    required List<LoanRateChange> changes,
    required Loan loan,
  }) {
    if (rows.isEmpty || loan.interestMethod != InterestMethod.french) return rows;
    var out = rows;
    for (final c in laterThan(rows.first.dueOn, changes)) {
      final remaining = out
          .where((p) => p.dueOn.compareTo(c.effectiveOn) > 0)
          .fold<int>(0, (a, p) => a + p.principalMinor);
      final replaced = {
        for (final p in afterRateChange(
          installments: [
            for (final p in out)
              LoanInstallment(
                id: '${p.seq}',
                loanId: loan.id,
                seq: p.seq,
                dueOn: p.dueOn,
                principalMinor: p.principalMinor,
                interestMinor: p.interestMinor,
                insuranceMinor: p.insuranceMinor,
                status: InstallmentStatus.due,
              ),
          ],
          effectiveOn: c.effectiveOn,
          newRateBp: c.rateBp,
          loan: loan,
          remainingPrincipalMinor: remaining,
        ))
          p.seq: p,
      };
      out = [for (final p in out) replaced[p.seq] ?? p];
    }
    return out;
  }

  /// Annual rate that applies to the installment of [dueOn]: the last of
  /// [changes] with `effectiveOn < dueOn`, else [baseRateBp] (the loan's own).
  static int rateFor(String dueOn, int baseRateBp, List<LoanRateChange> changes) {
    LoanRateChange? best;
    for (final c in changes) {
      if (c.effectiveOn.compareTo(dueOn) >= 0) continue;
      if (best == null || c.effectiveOn.compareTo(best.effectiveOn) > 0) best = c;
    }
    return best?.rateBp ?? baseRateBp;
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
