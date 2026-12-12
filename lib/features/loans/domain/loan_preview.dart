import 'amortization.dart';
import 'loan.dart';
import 'loan_charges.dart';
import 'loan_schedule_changes.dart';
import 'loan_terms_extra.dart';

/// Schedule preview for the loan form: the plan the repository would create.
abstract final class LoanPreview {
  static const int maxPrincipalForPreview = 1 << 52;

  /// Planned installments for [d], or an empty list while the inputs cannot
  /// form a schedule (no term, no capital, missing interval...).
  static List<PlannedInstallment> compute(LoanDraft d) {
    final term = d.termCount;
    if (term == null || term < 1 || term > 600) return const [];
    if (d.principalMinor <= 0 || d.principalMinor > maxPrincipalForPreview) return const [];
    if (d.interestRateBp < 0) return const [];
    final days = d.intervalDays;
    if (d.frequency == LoanFrequency.custom && (days == null || days < 1)) return const [];
    final first = d.firstDueOn ?? Amortization.firstDueOnDefault(d.frequency, days, d.startOn);
    final rows = Amortization.plan(
      principalMinor: d.principalMinor,
      rateBp: d.interestRateBp,
      method: d.interestMethod,
      frequency: d.frequency,
      intervalDays: d.frequency == LoanFrequency.custom ? days : null,
      termCount: term,
      firstDueOn: first,
    );
    if (d.insurances.isEmpty) return rows;
    final policies = [
      for (final (i, ins) in d.insurances.indexed)
        LoanInsurance(
          id: '$i',
          loanId: '',
          kind: ins.kind,
          label: ins.label,
          amountMinor: ins.amountMinor,
          effectiveOn: ins.effectiveOn,
          endsOn: ins.endsOn,
        ),
    ];
    return [
      for (final r in rows)
        PlannedInstallment(
          seq: r.seq,
          dueOn: r.dueOn,
          principalMinor: r.principalMinor,
          interestMinor: r.interestMinor,
          insuranceMinor: LoanScheduleChanges.insuranceFor(r.dueOn, policies),
        ),
    ];
  }

  /// "Recibes" / "Pagarás en total" of [d] over its preview [rows]; null when
  /// there is nothing to compare (no term, interest-only, no rows).
  static ({int receivedMinor, int totalToPayMinor})? realCost(
    LoanDraft d,
    List<PlannedInstallment> rows,
  ) {
    if (rows.isEmpty) return null;
    final loan = Loan(
      id: '',
      name: d.name,
      direction: d.direction,
      accountId: '',
      principalMinor: d.principalMinor,
      currencyCode: d.currencyCode,
      interestRateBp: d.interestRateBp,
      interestMethod: d.interestMethod,
      startOn: d.startOn,
      termCount: d.termCount,
      frequency: d.frequency,
      status: LoanStatus.active,
      remainingPrincipalMinor: d.principalMinor,
      closingCostMinor: d.closingCostMinor,
    );
    return LoanCharges.realCost(
      loan: loan,
      installments: [
        for (final r in rows)
          LoanInstallment(
            id: '${r.seq}',
            loanId: '',
            seq: r.seq,
            dueOn: r.dueOn,
            principalMinor: r.principalMinor,
            interestMinor: r.interestMinor,
            insuranceMinor: r.insuranceMinor,
            status: InstallmentStatus.due,
          ),
      ],
      payments: const [],
    );
  }

  /// Sum of the interest of [rows].
  static int totalInterest(List<PlannedInstallment> rows) =>
      rows.fold(0, (sum, r) => sum + r.interestMinor);
}
