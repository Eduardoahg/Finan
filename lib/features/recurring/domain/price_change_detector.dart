import '../../../core/money/rounding.dart';

/// Detects a price change between a rule's amount and the last posted one.
abstract final class PriceChangeDetector {
  /// Change in basis points (1 % = 100 bp), half-even; null when equal or
  /// when the rule amount is not positive.
  static int? changeBp({required int ruleAmountMinor, required int lastPostedMinor}) {
    if (ruleAmountMinor <= 0 || ruleAmountMinor == lastPostedMinor) return null;
    final numerator = BigInt.from(lastPostedMinor - ruleAmountMinor) * BigInt.from(10000);
    return divRoundHalfEven(numerator, BigInt.from(ruleAmountMinor)).toInt();
  }
}
