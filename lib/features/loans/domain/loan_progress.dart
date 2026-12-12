import 'loan.dart';

/// Pure presentation math for loans. Integer / BigInt only.
abstract final class LoanProgress {
  /// Paid share of the principal as a whole percent (floored, 0..100).
  static int paidPercent(Loan loan) {
    if (loan.principalMinor <= 0) return 0;
    final paid = (loan.principalMinor - loan.remainingPrincipalMinor).clamp(0, loan.principalMinor);
    // BigInt: `paid * 100` is not exact above 2^53 on the web.
    return (BigInt.from(paid) * BigInt.from(100) ~/ BigInt.from(loan.principalMinor)).toInt();
  }

  /// First installment that is still open (due or partial), by sequence.
  static LoanInstallment? nextOpen(List<LoanInstallment> installments) {
    LoanInstallment? best;
    for (final i in installments) {
      final open = i.status == InstallmentStatus.due || i.status == InstallmentStatus.partial;
      if (open && (best == null || i.seq < best.seq)) best = i;
    }
    return best;
  }

  /// Annual rate in basis points as text, from integer math: 1250 -> "12.5".
  static String rateText(int bp) {
    final whole = bp ~/ 100;
    final frac = (bp % 100).toString().padLeft(2, '0').replaceFirst(RegExp(r'0+$'), '');
    return frac.isEmpty ? '$whole' : '$whole.$frac';
  }

  /// The last three scheduled payments (installments and extras, in
  /// recording order) paid no principal: the debt is not going down.
  static bool interestOnlyStuck(List<LoanPayment> payments) {
    final relevant = [
      for (final p in payments)
        if (p.kind == LoanPaymentKind.installment || p.kind == LoanPaymentKind.extra) p,
    ];
    if (relevant.length < 3) return false;
    return relevant.sublist(relevant.length - 3).every((p) => p.principalMinor == 0);
  }
}
