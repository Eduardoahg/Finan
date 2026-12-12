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
      daysLeft: daysBetween(today, maturity),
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
}
