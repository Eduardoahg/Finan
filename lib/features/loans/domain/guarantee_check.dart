/// Savings pledged as loan collateral: how far a withdrawal would dip below
/// the committed amount. Only used to warn; it never blocks.
abstract final class GuaranteeCheck {
  /// What would be left below [committedMinor] once the balance is
  /// [balanceAfterMinor]; 0 when it still covers the commitment.
  static int shortfall({required int balanceAfterMinor, required int committedMinor}) {
    if (committedMinor <= 0) return 0;
    final gap = committedMinor - balanceAfterMinor;
    return gap > 0 ? gap : 0;
  }
}
