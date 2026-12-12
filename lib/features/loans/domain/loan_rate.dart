import 'package:finan_app/features/loans/domain/loan.dart';

/// Exact conversion between per-period and annual rates, in basis points.
/// Uses the same periods-per-year convention as `Amortization`
/// (12 / 26 / 52, or 365 / N days for custom). BigInt only.
abstract final class LoanRate {
  /// Annual bp for a [periodBp] rate, or null when it is not an exact int.
  static int? toAnnualBp(int periodBp, LoanFrequency f, int? intervalDays) {
    final r = _ratio(f, intervalDays);
    if (r == null) return null;
    return _exactDiv(BigInt.from(periodBp) * r.$1, r.$2);
  }

  /// Per-period bp for an [annualBp] rate, or null when it is not an exact int.
  static int? toPeriodBp(int annualBp, LoanFrequency f, int? intervalDays) {
    final r = _ratio(f, intervalDays);
    if (r == null) return null;
    return _exactDiv(BigInt.from(annualBp) * r.$2, r.$1);
  }

  /// annual = period * (num / den).
  static (BigInt, BigInt)? _ratio(LoanFrequency f, int? intervalDays) {
    switch (f) {
      case LoanFrequency.monthly:
        return (BigInt.from(12), BigInt.one);
      case LoanFrequency.biweekly:
        return (BigInt.from(26), BigInt.one);
      case LoanFrequency.weekly:
        return (BigInt.from(52), BigInt.one);
      case LoanFrequency.custom:
        if (intervalDays == null || intervalDays < 1) return null;
        return (BigInt.from(365), BigInt.from(intervalDays));
    }
  }

  static int? _exactDiv(BigInt n, BigInt d) {
    if (n % d != BigInt.zero) return null;
    return (n ~/ d).toInt();
  }
}
