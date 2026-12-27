import 'package:finan_app/core/money/rounding.dart';
import 'package:finan_app/core/utils/dates.dart';
import 'package:finan_app/features/loans/domain/loan.dart';

/// One planned installment (not yet persisted). [insuranceMinor] is charged
/// on top of principal and interest; it does not take part in the schedule math.
class PlannedInstallment {
  const PlannedInstallment({
    required this.seq,
    required this.dueOn,
    required this.principalMinor,
    required this.interestMinor,
    this.insuranceMinor = 0,
  });

  final int seq;
  final String dueOn;
  final int principalMinor;
  final int interestMinor;
  final int insuranceMinor;

  @override
  bool operator ==(Object other) =>
      other is PlannedInstallment &&
      other.seq == seq &&
      other.dueOn == dueOn &&
      other.principalMinor == principalMinor &&
      other.interestMinor == interestMinor &&
      other.insuranceMinor == insuranceMinor;

  @override
  int get hashCode => Object.hash(seq, dueOn, principalMinor, interestMinor, insuranceMinor);

  @override
  String toString() =>
      'PlannedInstallment(seq: $seq, dueOn: $dueOn, principalMinor: $principalMinor, '
      'interestMinor: $interestMinor, insuranceMinor: $insuranceMinor)';
}

/// Pure schedule math for loans. Integer / BigInt only: no floating point.
abstract final class Amortization {
  /// Due dates for [count] installments; the first returned date is
  /// [firstDueOn] (seq [startSeq]) and each next one is one period later.
  /// Monthly keeps the day of [firstDueOn], clamped to short months.
  static List<String> dueDates({
    required LoanFrequency frequency,
    int? intervalDays,
    required String firstDueOn,
    required int count,
    int startSeq = 1,
  }) {
    // startSeq only labels the installments; dates always start at firstDueOn.
    assert(startSeq >= 1, 'startSeq must be >= 1');
    final start = LocalDates.parse(firstDueOn);
    return [for (var i = 0; i < count; i++) _shift(start, frequency, intervalDays, i)];
  }

  /// First due date when the user gives none: one period after [startOn].
  static String firstDueOnDefault(LoanFrequency f, int? intervalDays, String startOn) =>
      _shift(LocalDates.parse(startOn), f, intervalDays, 1);

  static String _shift(DateTime start, LoanFrequency f, int? intervalDays, int step) {
    switch (f) {
      case LoanFrequency.weekly:
        return LocalDates.format(DateTime(start.year, start.month, start.day + 7 * step));
      case LoanFrequency.biweekly:
        return LocalDates.format(DateTime(start.year, start.month, start.day + 14 * step));
      case LoanFrequency.custom:
        final n = _days(intervalDays);
        return LocalDates.format(DateTime(start.year, start.month, start.day + n * step));
      case LoanFrequency.monthly:
        final total = (start.month - 1) + step;
        final year = start.year + total ~/ 12;
        final month = total % 12 + 1;
        final last = DateTime(year, month + 1, 0).day;
        return LocalDates.format(DateTime(year, month, start.day > last ? last : start.day));
    }
  }

  static int _days(int? intervalDays) {
    if (intervalDays == null || intervalDays < 1) {
      throw ArgumentError.value(intervalDays, 'intervalDays', 'Required (>= 1) for custom');
    }
    return intervalDays;
  }

  /// Rate per period as an exact fraction (nu, den).
  static (BigInt, BigInt) _rate(int rateBp, LoanFrequency f, int? intervalDays) {
    final bp = BigInt.from(rateBp);
    switch (f) {
      case LoanFrequency.monthly:
        return (bp, BigInt.from(10000 * 12));
      case LoanFrequency.biweekly:
        return (bp, BigInt.from(10000 * 26));
      case LoanFrequency.weekly:
        return (bp, BigInt.from(10000 * 52));
      case LoanFrequency.custom:
        return (bp * BigInt.from(_days(intervalDays)), BigInt.from(10000 * 365));
    }
  }

  /// Splits [total] into [n] parts; the first parts take the remainder.
  static List<int> _allocate(int total, int n) {
    if (n <= 0) return const [];
    final base = total ~/ n;
    final rem = total % n;
    return [for (var i = 0; i < n; i++) base + (i < rem ? 1 : 0)];
  }

  /// Interest for one period on [balanceMinor] at [rateBp] (annual), half-even.
  static int periodInterest({
    required int balanceMinor,
    required int rateBp,
    required LoanFrequency frequency,
    int? intervalDays,
  }) => _interestOn(balanceMinor, _rate(rateBp, frequency, intervalDays));

  /// Interest-only rows (principal 0, interest = remaining x period rate) from
  /// [firstDueOn] (date of [startSeq]) through [throughOn] inclusive, at least
  /// [minCount] rows.
  static List<PlannedInstallment> interestOnlyRows({
    required int remainingPrincipalMinor,
    required int rateBp,
    required LoanFrequency frequency,
    int? intervalDays,
    required String firstDueOn,
    required int startSeq,
    required String throughOn,
    int minCount = 1,
  }) {
    final start = LocalDates.parse(firstDueOn);
    final interest = periodInterest(
      balanceMinor: remainingPrincipalMinor,
      rateBp: rateBp,
      frequency: frequency,
      intervalDays: intervalDays,
    );
    final rows = <PlannedInstallment>[];
    for (var i = 0; ; i++) {
      final due = _shift(start, frequency, intervalDays, i);
      // ISO dates compare correctly as strings.
      if (i >= minCount && due.compareTo(throughOn) > 0) break;
      if (i < minCount || due.compareTo(throughOn) <= 0) {
        rows.add(
          PlannedInstallment(
            seq: startSeq + i,
            dueOn: due,
            principalMinor: 0,
            interestMinor: interest,
          ),
        );
      }
    }
    return rows;
  }

  static int _interestOn(int balance, (BigInt, BigInt) r) =>
      divRoundHalfEven(BigInt.from(balance) * r.$1, r.$2).toInt();

  /// French level payment for [balance] over [n] periods, half-even.
  static int _frenchPayment(int balance, (BigInt, BigInt) r, int n) {
    final nu = r.$1;
    final den = r.$2;
    final grow = (den + nu).pow(n);
    final numerator = BigInt.from(balance) * nu * grow;
    final denominator = den * (grow - den.pow(n));
    return divRoundHalfEven(numerator, denominator).toInt();
  }

  static List<PlannedInstallment> plan({
    required int principalMinor,
    required int rateBp,
    required InterestMethod method,
    required LoanFrequency frequency,
    int? intervalDays,
    required int termCount,
    required String firstDueOn,
  }) {
    if (termCount < 1) throw ArgumentError.value(termCount, 'termCount', 'Must be >= 1');
    if (method == InterestMethod.interestOnly) {
      throw ArgumentError.value(method, 'method', 'Interest-only has no schedule yet');
    }
    final dates = dueDates(
      frequency: frequency,
      intervalDays: intervalDays,
      firstDueOn: firstDueOn,
      count: termCount,
    );
    final rate = _rate(rateBp, frequency, intervalDays);

    if (method == InterestMethod.french && rateBp > 0) {
      final pay = _frenchPayment(principalMinor, rate, termCount);
      return _frenchRows(
        seqs: [for (var i = 1; i <= termCount; i++) i],
        dates: dates,
        balance: principalMinor,
        rate: rate,
        payments: List.filled(termCount, pay),
      );
    }

    final principals = _allocate(principalMinor, termCount);
    var interests = List.filled(termCount, 0);
    if (method == InterestMethod.flat && rateBp > 0) {
      final total = divRoundHalfEven(
        BigInt.from(principalMinor) * rate.$1 * BigInt.from(termCount),
        rate.$2,
      ).toInt();
      interests = _allocate(total, termCount);
    }
    return [
      for (var i = 0; i < termCount; i++)
        PlannedInstallment(
          seq: i + 1,
          dueOn: dates[i],
          principalMinor: principals[i],
          interestMinor: interests[i],
        ),
    ];
  }

  /// Builds French rows with [payments] per installment. The last row takes
  /// the whole remaining balance as principal.
  static List<PlannedInstallment> _frenchRows({
    required List<int> seqs,
    required List<String> dates,
    required int balance,
    required (BigInt, BigInt) rate,
    required List<int> payments,
    bool dropWhenPaid = false,
  }) {
    final rows = <PlannedInstallment>[];
    var bal = balance;
    for (var i = 0; i < seqs.length; i++) {
      if (bal <= 0 && dropWhenPaid) break;
      final interest = _interestOn(bal, rate);
      final isLast = i == seqs.length - 1;
      var principal = payments[i] - interest;
      if (principal < 0) principal = 0;
      if (isLast || principal >= bal) principal = bal;
      rows.add(
        PlannedInstallment(
          seq: seqs[i],
          dueOn: dates[i],
          principalMinor: principal,
          interestMinor: interest,
        ),
      );
      bal -= principal;
    }
    return rows;
  }

  /// Principal still owed after the first [k] installments are paid.
  static int remainingAfter(List<PlannedInstallment> plan, int k) {
    var sum = 0;
    for (var i = k; i < plan.length; i++) {
      sum += plan[i].principalMinor;
    }
    return sum;
  }

  /// Recomputes the open installments after an extra payment left
  /// [remainingPrincipalMinor]. Keeps seq/dueOn of the installments that stay.
  static List<PlannedInstallment> replan({
    required List<PlannedInstallment> open,
    required int remainingPrincipalMinor,
    required int rateBp,
    required InterestMethod method,
    required LoanFrequency frequency,
    int? intervalDays,
    required ExtraPaymentMode mode,
  }) {
    if (open.isEmpty || remainingPrincipalMinor <= 0) return const [];
    final seqs = [for (final o in open) o.seq];
    final dates = [for (final o in open) o.dueOn];

    if (method == InterestMethod.french && rateBp > 0) {
      final rate = _rate(rateBp, frequency, intervalDays);
      final int pay;
      if (mode == ExtraPaymentMode.reduceTerm) {
        pay = open.first.principalMinor + open.first.interestMinor;
      } else {
        pay = _frenchPayment(remainingPrincipalMinor, rate, open.length);
      }
      return _frenchRows(
        seqs: seqs,
        dates: dates,
        balance: remainingPrincipalMinor,
        rate: rate,
        payments: List.filled(open.length, pay),
        dropWhenPaid: mode == ExtraPaymentMode.reduceTerm,
      );
    }

    // flat / none (and french at rate 0): interest stays as scheduled.
    if (mode == ExtraPaymentMode.lowerInstallment) {
      final principals = _allocate(remainingPrincipalMinor, open.length);
      return [
        for (var i = 0; i < open.length; i++)
          PlannedInstallment(
            seq: open[i].seq,
            dueOn: open[i].dueOn,
            principalMinor: principals[i],
            interestMinor: open[i].interestMinor,
          ),
      ];
    }

    // reduceTerm: strip principal from the last installments first. Interest
    // of dropped installments is spread over the kept ones so total interest
    // (and the saving, 0) stays as fixed on the original principal.
    final principals = [for (final o in open) o.principalMinor];
    var cut = principals.fold<int>(0, (a, b) => a + b) - remainingPrincipalMinor;
    if (cut < 0) cut = 0;
    var keep = open.length;
    while (keep > 0 && cut > 0) {
      final take = cut < principals[keep - 1] ? cut : principals[keep - 1];
      principals[keep - 1] -= take;
      cut -= take;
      if (principals[keep - 1] == 0) keep--;
    }
    if (keep == 0) return const [];
    var dropped = 0;
    for (var i = keep; i < open.length; i++) {
      dropped += open[i].interestMinor;
    }
    final extra = _allocate(dropped, keep);
    return [
      for (var i = 0; i < keep; i++)
        PlannedInstallment(
          seq: open[i].seq,
          dueOn: open[i].dueOn,
          principalMinor: principals[i],
          interestMinor: open[i].interestMinor + extra[i],
        ),
    ];
  }

  /// Recomputes [open] so its principal adds up to [principalMinor] exactly,
  /// keeping seq/dueOn. Used to undo an extra payment: there is no snapshot
  /// of the schedule before it, so the totals are exact but a row may differ
  /// by rounding from what it was before the extra payment.
  ///
  /// French (rate > 0): level payment over all [open] rows, interest from the
  /// balance. Flat / none: principal and [interestMinor] spread evenly (first
  /// rows take the remainder); [interestMinor] is ignored for French.
  static List<PlannedInstallment> rebuild({
    required List<PlannedInstallment> open,
    required int principalMinor,
    required int interestMinor,
    required int rateBp,
    required InterestMethod method,
    required LoanFrequency frequency,
    int? intervalDays,
  }) {
    if (open.isEmpty || principalMinor <= 0) return const [];
    if (method == InterestMethod.french && rateBp > 0) {
      return replan(
        open: open,
        remainingPrincipalMinor: principalMinor,
        rateBp: rateBp,
        method: method,
        frequency: frequency,
        intervalDays: intervalDays,
        mode: ExtraPaymentMode.lowerInstallment,
      );
    }
    final principals = _allocate(principalMinor, open.length);
    final interests = _allocate(interestMinor < 0 ? 0 : interestMinor, open.length);
    return [
      for (var i = 0; i < open.length; i++)
        PlannedInstallment(
          seq: open[i].seq,
          dueOn: open[i].dueOn,
          principalMinor: principals[i],
          interestMinor: interests[i],
        ),
    ];
  }

  /// Raises each `values[i]` to at least `floors[i]` and takes the same
  /// amount back from the rows with slack above their floor, last rows
  /// first, so the sum stays exact. Throws when Σ floors > Σ values.
  static List<int> raiseToFloors(List<int> values, List<int> floors) {
    if (floors.fold<int>(0, (a, b) => a + b) > values.fold<int>(0, (a, b) => a + b)) {
      throw ArgumentError.value(floors, 'floors', 'Sum exceeds the sum of values');
    }
    final out = [...values];
    var deficit = 0;
    for (var i = 0; i < out.length; i++) {
      if (out[i] < floors[i]) {
        deficit += floors[i] - out[i];
        out[i] = floors[i];
      }
    }
    for (var i = out.length - 1; i >= 0 && deficit > 0; i--) {
      final slack = out[i] - floors[i];
      if (slack <= 0) continue;
      final take = slack < deficit ? slack : deficit;
      out[i] -= take;
      deficit -= take;
    }
    return out;
  }

  /// [total] over rows that should carry [own] each: what is left over goes
  /// evenly on top (first rows take the remainder). When [total] is below the
  /// sum of [own] it is split evenly, so the sum is always exact.
  static List<int> spreadOver(List<int> own, int total) {
    final rest = total - own.fold<int>(0, (a, b) => a + b);
    if (rest < 0) return _allocate(total < 0 ? 0 : total, own.length);
    final extra = _allocate(rest, own.length);
    return [for (var i = 0; i < own.length; i++) own[i] + extra[i]];
  }

  static int interestSaving(List<PlannedInstallment> before, List<PlannedInstallment> after) {
    int sum(List<PlannedInstallment> l) => l.fold<int>(0, (a, b) => a + b.interestMinor);
    return sum(before) - sum(after);
  }
}
