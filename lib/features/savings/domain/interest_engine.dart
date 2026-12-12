import 'package:finan_app/core/money/money.dart' show kMaxAbsMinor;
import 'package:finan_app/core/money/rounding.dart';
import 'package:finan_app/core/utils/dates.dart';
import 'package:finan_app/features/savings/domain/rate_schedule.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';

/// A movement of the balance that earns interest, applied at the start of
/// [date] (it earns from that same day).
typedef BalanceChange = ({String date, int deltaMinor});

/// Interest of one closed period.
typedef PeriodClose = ({String date, int grossMinor, int withholdingMinor, int netMinor});

/// One row of a balance projection. [outOfRange]: the balance or the
/// interest passed [kMaxAbsMinor] by then; the amounts are meaningless.
typedef ProjectionRow = ({int months, int balanceMinor, int interestNetMinor, bool outOfRange});

/// The interest settings the engine needs from a savings profile.
final class InterestTerms {
  const InterestTerms({
    required this.compounding,
    this.dayCount = 360,
    this.withholdingBp = 1000,
    required this.kind,
    this.maturityOn,
    this.renewTermMonths,
    this.reinvest = true,
  });

  factory InterestTerms.of(SavingsProfile profile) => InterestTerms(
    compounding: profile.compounding,
    dayCount: profile.dayCount,
    withholdingBp: profile.withholdingBp,
    kind: profile.kind,
    maturityOn: profile.maturityOn,
    renewTermMonths: profile.autoRenew == true ? profile.termMonths : null,
    reinvest:
        !(profile.kind == SavingsKind.certificate && profile.payout == CertificatePayout.account),
  );

  final Compounding compounding;
  final int dayCount;
  final int withholdingBp;
  final SavingsKind kind;

  /// Certificates only: from this day on nothing accrues.
  final String? maturityOn;

  /// Auto-renewing certificates: after [maturityOn] the next term of this
  /// many months applies (counted from [maturityOn], see
  /// [CertificateMath.nextTerm]) instead of accruing nothing.
  final int? renewTermMonths;

  /// False for a certificate whose interest is paid to another account: the
  /// close net never joins the balance that earns (the principal stays).
  final bool reinvest;
}

final class InterestRun {
  const InterestRun({
    required this.closes,
    required this.pendingGrossMinor,
    required this.pendingNetMinor,
    required this.endBalanceMinor,
  });

  final List<PeriodClose> closes;

  /// Interest accrued after the last close, rounded as if closed on `to`.
  final int pendingGrossMinor;
  final int pendingNetMinor;
  final int endBalanceMinor;
}

/// Daily-accrual interest estimate. Integer / BigInt only: no floating
/// point, and nothing is rounded until a period closes.
abstract final class InterestEngine {
  /// Simulates every day of `from..to` (inclusive). Each day first applies
  /// that date's [changes], then accrues `balance * rateBp` (a negative
  /// balance accrues 0). [changes] dated outside `from..to` are ignored:
  /// [openingBalanceMinor] must already include every change before `from`.
  static InterestRun run({
    required int openingBalanceMinor,
    required String from,
    required String to,
    List<BalanceChange> changes = const [],
    required RateSchedule rates,
    required InterestTerms terms,
    required bool capitalize,
  }) {
    final deltas = <String, int>{};
    for (final c in changes) {
      deltas[c.date] = (deltas[c.date] ?? 0) + c.deltaMinor;
    }
    final sim = _Simulation(openingBalanceMinor, terms, capitalize: capitalize);
    _forEachDay(from, to, (day) => sim.step(day, deltas[day.iso] ?? 0, rates.rateOn(day.iso)));
    return InterestRun(
      closes: List.unmodifiable(sim.closes),
      pendingGrossMinor: sim.pendingGross,
      pendingNetMinor: sim.pendingNet,
      endBalanceMinor: sim.balance,
    );
  }

  /// Projects [balanceMinor] from the day after [today] to `today + N`
  /// months (clamped to the end of the month) for each N in
  /// [horizonsMonths], in one pass up to the largest horizon. Adds
  /// [monthlyContributionMinor] on day 1 of each month, keeps [rateBp]
  /// constant and capitalizes closes. `interestNetMinor` is the sum of the
  /// closed nets plus the pending net. Rows keep the caller's order. Once
  /// the balance or the interest passes [kMaxAbsMinor] the simulation stops
  /// and that row and the later ones are `outOfRange`.
  static List<ProjectionRow> project({
    required int balanceMinor,
    required String today,
    required List<int> horizonsMonths,
    int monthlyContributionMinor = 0,
    required int rateBp,
    required InterestTerms terms,
  }) {
    if (horizonsMonths.isEmpty) return const [];
    final rowsByEnd = <String, List<int>>{};
    var lastEnd = today;
    for (var i = 0; i < horizonsMonths.length; i++) {
      final months = horizonsMonths[i];
      if (months < 1) {
        throw ArgumentError.value(months, 'horizonsMonths', 'Must be >= 1');
      }
      final end = addMonthsClamped(today, months);
      (rowsByEnd[end] ??= []).add(i);
      if (end.compareTo(lastEnd) > 0) lastEnd = end;
    }

    final rows = List<ProjectionRow?>.filled(horizonsMonths.length, null);
    final sim = _Simulation(balanceMinor, terms, capitalize: true, guardRange: true);
    _forEachDay(addDays(today, 1), lastEnd, (day) {
      sim.step(day, day.day == 1 ? monthlyContributionMinor : 0, rateBp);
      final indexes = rowsByEnd[day.iso];
      if (indexes == null) return;
      for (final i in indexes) {
        rows[i] = (
          months: horizonsMonths[i],
          balanceMinor: sim.balance,
          interestNetMinor: sim.outOfRange ? 0 : sim.closedNet + sim.pendingNet,
          outOfRange: sim.outOfRange,
        );
      }
    });
    return [for (final row in rows) row!];
  }

  /// Smallest N in 1..[maxMonths] whose [project] balance at `today + N`
  /// months is at least [targetMinor], or null. Same simulation as
  /// [project] with every horizon 1..[maxMonths], but it stops as soon as
  /// the target is reached. Past [kMaxAbsMinor] (out of range) the target
  /// counts as reached if the balance got there, else null.
  static int? firstMonthReaching({
    required int balanceMinor,
    required int targetMinor,
    required String today,
    required int maxMonths,
    int monthlyContributionMinor = 0,
    required int rateBp,
    required InterestTerms terms,
  }) {
    final sim = _Simulation(balanceMinor, terms, capitalize: true, guardRange: true);
    var from = addDays(today, 1);
    for (var months = 1; months <= maxMonths; months++) {
      final end = addMonthsClamped(today, months);
      _forEachDay(
        from,
        end,
        (day) => sim.step(day, day.day == 1 ? monthlyContributionMinor : 0, rateBp),
      );
      if (sim.balance >= targetMinor) return months;
      if (sim.outOfRange) return null;
      from = addDays(end, 1);
    }
    return null;
  }
}

/// Certificate (fixed-term deposit) math. Interest accrues from `startOn`
/// to the day before `maturityOn`, on a fixed principal.
abstract final class CertificateMath {
  /// `startOn + termMonths`, clamped to the end of the month.
  static String maturity(String startOn, int termMonths) => addMonthsClamped(startOn, termMonths);

  static PeriodClose atMaturity({
    required int principalMinor,
    required String startOn,
    required String maturityOn,
    required RateSchedule rates,
    required InterestTerms terms,
  }) {
    final lastDay = addDays(maturityOn, -1);
    final acc = _accrued(principalMinor, startOn, lastDay, rates);
    return _close(lastDay, acc, terms);
  }

  /// Interest earned up to yesterday if cancelled [today]. The penalty
  /// applies to the gross; the withholding to gross minus penalty.
  static ({int grossMinor, int penaltyMinor, int withholdingMinor, int netMinor}) cancelToday({
    required int principalMinor,
    required String startOn,
    required String maturityOn,
    required RateSchedule rates,
    required InterestTerms terms,
    required String today,
    required int earlyPenaltyBp,
  }) {
    final yesterday = addDays(today, -1);
    final lastAccrual = addDays(maturityOn, -1);
    final to = yesterday.compareTo(lastAccrual) < 0 ? yesterday : lastAccrual;
    final acc = _accrued(principalMinor, startOn, to, rates);
    final gross = _gross(acc, terms);
    final penalty = _portion(gross, earlyPenaltyBp);
    final withholding = _portion(gross - penalty, terms.withholdingBp);
    return (
      grossMinor: gross,
      penaltyMinor: penalty,
      withholdingMinor: withholding,
      netMinor: gross - penalty - withholding,
    );
  }

  /// The first renewal maturity after [today] (`maturityOn` itself if it is
  /// still ahead). Renewals count from [maturityOn] so the day never drifts.
  static String nextTerm({
    required String maturityOn,
    required int termMonths,
    required String today,
  }) {
    if (termMonths < 1) {
      throw ArgumentError.value(termMonths, 'termMonths', 'Must be >= 1');
    }
    var k = 0;
    var next = maturityOn;
    while (next.compareTo(today) <= 0) {
      k++;
      next = addMonthsClamped(maturityOn, k * termMonths);
    }
    return next;
  }

  /// Maturity of the term in effect on [date]. Without [autoRenew] it is
  /// always [maturityOn]. With it, the first renewal maturity after [date]:
  /// on a maturity day the next term has already started (and is locked).
  /// Shared by the certificate card and the withdrawal lock.
  static String termInEffect({
    required String maturityOn,
    required int termMonths,
    required bool autoRenew,
    required String date,
  }) => autoRenew
      ? nextTerm(maturityOn: maturityOn, termMonths: termMonths, today: date)
      : maturityOn;

  static BigInt _accrued(int principalMinor, String from, String to, RateSchedule rates) {
    final principal = BigInt.from(principalMinor);
    var acc = BigInt.zero;
    _forEachDay(from, to, (day) => acc += principal * BigInt.from(rates.rateOn(day.iso)));
    return acc;
  }
}

/// `date + months` ([months] may be negative), with the day clamped to the
/// target month's last day.
String addMonthsClamped(String date, int months) {
  final d = LocalDates.parse(date);
  final total = (d.month - 1) + months;
  // Dart's `%` is non-negative for a positive divisor, so this is floor
  // division also when [total] is negative.
  final monthIndex = total % 12;
  final year = d.year + (total - monthIndex) ~/ 12;
  final month = monthIndex + 1;
  final last = DateTime.utc(year, month + 1, 0).day;
  return LocalDates.format(DateTime.utc(year, month, d.day > last ? last : d.day));
}

typedef _Day = ({String iso, int month, int day, bool lastOfMonth});

DateTime _utc(String date) {
  final d = LocalDates.parse(date);
  return DateTime.utc(d.year, d.month, d.day);
}

/// `date + days` ([days] may be negative).
String addDays(String date, int days) {
  final d = _utc(date);
  return LocalDates.format(DateTime.utc(d.year, d.month, d.day + days));
}

/// Calendar days from [from] to [to]; negative if [to] is before [from].
int daysBetween(String from, String to) => _utc(to).difference(_utc(from)).inDays;

/// Calls [visit] for every day of `from..to` inclusive (none if to < from).
void _forEachDay(String from, String to, void Function(_Day day) visit) {
  var current = _utc(from);
  final end = _utc(to);
  while (!current.isAfter(end)) {
    final next = DateTime.utc(current.year, current.month, current.day + 1);
    visit((
      iso: LocalDates.format(current),
      month: current.month,
      day: current.day,
      lastOfMonth: next.month != current.month,
    ));
    current = next;
  }
}

BigInt _bp(int value) => BigInt.from(value);

int _gross(BigInt acc, InterestTerms terms) =>
    divRoundHalfEven(acc, _bp(10000 * terms.dayCount)).toInt();

/// halfEven(amount * bp / 10 000).
int _portion(int amountMinor, int bp) =>
    divRoundHalfEven(BigInt.from(amountMinor) * _bp(bp), _bp(10000)).toInt();

PeriodClose _close(String date, BigInt acc, InterestTerms terms) {
  final gross = _gross(acc, terms);
  final withholding = _portion(gross, terms.withholdingBp);
  return (
    date: date,
    grossMinor: gross,
    withholdingMinor: withholding,
    netMinor: gross - withholding,
  );
}

/// Day-by-day state shared by [InterestEngine.run] and
/// [InterestEngine.project].
final class _Simulation {
  _Simulation(this.balance, this.terms, {required this.capitalize, this.guardRange = false})
    : _maturity = terms.maturityOn,
      _lastAccrualDay = terms.maturityOn == null ? null : addDays(terms.maturityOn!, -1);

  final InterestTerms terms;
  final bool capitalize;

  /// Projections: stop once an amount passes [kMaxAbsMinor] instead of
  /// overflowing `int` (or losing precision past 2^53 on the web).
  final bool guardRange;

  /// Set by [guardRange]; from then on [step] does nothing.
  bool outOfRange = false;
  String? _maturity;
  String? _lastAccrualDay;

  int balance;
  BigInt _acc = BigInt.zero;
  int closedNet = 0;
  final List<PeriodClose> closes = [];

  int get pendingGross => _gross(_acc, terms);
  int get pendingNet {
    final gross = pendingGross;
    return gross - _portion(gross, terms.withholdingBp);
  }

  /// Auto-renew: moves to the term in effect on [day].
  void _renew(_Day day) {
    final renew = terms.renewTermMonths;
    final maturity = _maturity;
    if (renew == null || maturity == null || day.iso.compareTo(maturity) < 0) return;
    final next = CertificateMath.nextTerm(
      maturityOn: terms.maturityOn!,
      termMonths: renew,
      today: day.iso,
    );
    _maturity = next;
    _lastAccrualDay = addDays(next, -1);
  }

  void step(_Day day, int deltaMinor, int rateBp) {
    if (outOfRange) return;
    _renew(day);
    balance += deltaMinor;
    // An overdrawn balance earns nothing (it does not owe interest either).
    if (_accrues(day) && balance > 0) _acc += BigInt.from(balance) * BigInt.from(rateBp);
    if (guardRange && _pastRange()) {
      outOfRange = true;
      return;
    }
    if (!_closes(day)) return;
    final close = _close(day.iso, _acc, terms);
    closes.add(close);
    closedNet += close.netMinor;
    _acc = BigInt.zero;
    if (capitalize && terms.reinvest && terms.compounding != Compounding.none) {
      balance += close.netMinor;
    }
    if (guardRange && _pastRange()) outOfRange = true;
  }

  /// Accrual whose gross would pass [kMaxAbsMinor].
  late final BigInt _accLimit = BigInt.from(kMaxAbsMinor) * _bp(10000 * terms.dayCount);

  /// Balance, closed interest or the interest accrued so far past
  /// [kMaxAbsMinor]. Each is at most about twice the limit when checked, so
  /// the `int` math before the check stays exact.
  bool _pastRange() =>
      balance.abs() > kMaxAbsMinor || closedNet.abs() > kMaxAbsMinor || _acc > _accLimit;

  bool _accrues(_Day day) {
    final last = _lastAccrualDay;
    if (last != null && day.iso.compareTo(last) > 0) return false;
    // Christmas cycle: 1 Jan..15 Dec; 16..31 Dec belong to no cycle.
    if (terms.kind == SavingsKind.christmas && day.month == 12 && day.day > 15) return false;
    return true;
  }

  bool _closes(_Day day) {
    // With a maturity, the last partial period closes on the last accrual
    // day whatever the compounding, and nothing closes after it.
    final last = _lastAccrualDay;
    if (last != null) {
      final cmp = day.iso.compareTo(last);
      if (cmp > 0) return false;
      if (cmp == 0) return true;
    }
    return _closesByCompounding(day);
  }

  bool _closesByCompounding(_Day day) => switch (terms.compounding) {
    Compounding.none => terms.kind == SavingsKind.christmas && day.month == 12 && day.day == 15,
    Compounding.monthly => day.lastOfMonth,
    Compounding.quarterly => day.lastOfMonth && day.month % 3 == 0,
    Compounding.annual => day.month == 12 && day.day == 31,
    // Without a maturity date there is nothing to close at.
    Compounding.atMaturity => false,
  };
}
