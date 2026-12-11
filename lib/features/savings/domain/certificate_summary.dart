import '../../../core/utils/dates.dart';
import 'interest_engine.dart';
import 'rate_schedule.dart';
import 'savings_profile.dart';

/// What the certificate card shows for the term in effect on `today`.
final class CertificateSummary {
  const CertificateSummary({
    required this.termStart,
    required this.maturityOn,
    required this.principalMinor,
    required this.atMaturity,
    required this.cancelNetMinor,
    required this.daysLeft,
    required this.renewed,
    required this.matured,
  });

  /// First day of the term in effect (`startOn`, or the last renewal).
  final String termStart;
  final String maturityOn;
  final int principalMinor;
  final PeriodClose atMaturity;

  /// Net interest if cancelled today (penalty and withholding applied).
  final int cancelNetMinor;

  /// Days from today to [maturityOn]; 0 or less once it matured.
  final int daysLeft;

  /// True when [termStart] is an automatic renewal (display only: the app
  /// never writes it).
  final bool renewed;

  /// Matured without auto-renew: nothing is left to cancel.
  final bool matured;

  /// [principalMinor]: real balance at the close of the profile's
  /// `startOn`. With auto-renew, the term in effect is the one given by
  /// [CertificateMath.termInEffect] (on a maturity day the next term has
  /// already started). It is computed for display only: with `reinvest`
  /// each term starts from the previous principal plus its estimated net,
  /// with `account` from the same principal.
  static CertificateSummary? of({
    required SavingsProfile profile,
    required int principalMinor,
    required RateSchedule rates,
    required String today,
  }) {
    final startOn = profile.startOn;
    final maturityOn = profile.maturityOn;
    final term = profile.termMonths;
    if (profile.kind != SavingsKind.certificate ||
        startOn == null ||
        maturityOn == null ||
        term == null ||
        term < 1) {
      return null;
    }
    final terms = InterestTerms.of(profile);
    final autoRenew = profile.autoRenew == true;
    final current = CertificateMath.termInEffect(
      maturityOn: maturityOn,
      termMonths: term,
      autoRenew: autoRenew,
      date: today,
    );
    var start = startOn;
    var maturity = maturityOn;
    var principal = principalMinor;
    var close = _close(principal, start, maturity, rates, terms);
    var renewed = false;
    // Walk the renewals one term at a time up to the term in effect.
    while (maturity != current) {
      renewed = true;
      if (terms.reinvest) principal += close.netMinor;
      start = maturity;
      maturity = CertificateMath.nextTerm(maturityOn: maturityOn, termMonths: term, today: start);
      close = _close(principal, start, maturity, rates, terms);
    }
    final cancel = CertificateMath.cancelToday(
      principalMinor: principal,
      startOn: start,
      maturityOn: maturity,
      rates: rates,
      terms: terms,
      today: today,
      earlyPenaltyBp: profile.earlyPenaltyBp ?? 0,
    );
    return CertificateSummary(
      termStart: start,
      maturityOn: maturity,
      principalMinor: principal,
      atMaturity: close,
      cancelNetMinor: cancel.netMinor,
      daysLeft: _daysBetween(today, maturity),
      renewed: renewed,
      matured: !autoRenew && maturity.compareTo(today) <= 0,
    );
  }

  static PeriodClose _close(
    int principal,
    String start,
    String maturity,
    RateSchedule rates,
    InterestTerms terms,
  ) => CertificateMath.atMaturity(
    principalMinor: principal,
    startOn: start,
    maturityOn: maturity,
    rates: rates,
    terms: terms,
  );

  static int _daysBetween(String from, String to) {
    final a = LocalDates.parse(from);
    final b = LocalDates.parse(to);
    return DateTime.utc(
      b.year,
      b.month,
      b.day,
    ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
  }
}

/// Net accrued in the current christmas cycle and the day it is delivered.
typedef ChristmasEstimate = ({int netMinor, String deliverOn});

/// The christmas savings cycle in effect on `today`: from 1 January (or the
/// opening date, if later) to 15 December.
abstract final class ChristmasCycle {
  /// First day of the cycle that contains [today], or null between 16 and
  /// 31 December (no cycle runs then).
  static String? start({required String today, required String openingDate}) {
    final d = LocalDates.parse(today);
    if (d.month == 12 && d.day > 15) return null;
    final jan1 = '${today.substring(0, 4)}-01-01';
    return openingDate.compareTo(jan1) > 0 ? openingDate : jan1;
  }

  /// The day the cycle containing [today] is delivered.
  static String deliverOn(String today) {
    final d = LocalDates.parse(today);
    final year = d.month == 12 && d.day > 15 ? d.year + 1 : d.year;
    return '$year-12-15';
  }

  /// Net interest accrued in the cycle from [from] to [today] on the real
  /// daily balance ([openingBalanceMinor] at the start of [from]).
  static int accruedNet({
    required int openingBalanceMinor,
    required List<BalanceChange> changes,
    required String from,
    required String today,
    required RateSchedule rates,
    required InterestTerms terms,
  }) {
    if (from.compareTo(today) > 0) return 0;
    final run = InterestEngine.run(
      openingBalanceMinor: openingBalanceMinor,
      from: from,
      to: today,
      changes: changes,
      rates: rates,
      terms: terms,
      capitalize: false,
    );
    return run.closes.fold(0, (sum, c) => sum + c.netMinor) + run.pendingNetMinor;
  }
}
