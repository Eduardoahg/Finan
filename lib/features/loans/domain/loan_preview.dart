import 'amortization.dart';
import 'loan.dart';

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
    return Amortization.plan(
      principalMinor: d.principalMinor,
      rateBp: d.interestRateBp,
      method: d.interestMethod,
      frequency: d.frequency,
      intervalDays: d.frequency == LoanFrequency.custom ? days : null,
      termCount: term,
      firstDueOn: first,
    );
  }

  /// Sum of the interest of [rows].
  static int totalInterest(List<PlannedInstallment> rows) =>
      rows.fold(0, (sum, r) => sum + r.interestMinor);
}
