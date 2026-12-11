import '../../../core/utils/dates.dart';
import '../../accounts/domain/account.dart';
import '../../goals/domain/goal.dart';
import '../../goals/domain/goal_pace.dart';
import '../../loans/domain/loan_due_alerts.dart';
import 'interest_engine.dart';
import 'savings_profile.dart';

/// An amber savings alert on Inicio.
sealed class SavingsAlert {
  const SavingsAlert();
}

/// Active goal below its expected pace (see [GoalPace.isBehind]).
final class GoalBehindAlert extends SavingsAlert {
  const GoalBehindAlert(this.goal);

  final Goal goal;
}

/// Active goal whose deadline passed without reaching it.
final class GoalPastDeadlineAlert extends SavingsAlert {
  const GoalPastDeadlineAlert(this.goal);

  final Goal goal;
}

/// Certificate whose maturity in effect is [days] (0..alertDays) away.
final class CertificateDueAlert extends SavingsAlert {
  const CertificateDueAlert({
    required this.accountId,
    required this.accountName,
    required this.days,
  });

  final String accountId;
  final String accountName;
  final int days;
}

/// Rules for the savings alerts on Inicio.
abstract final class SavingsAlerts {
  /// Alerts relative to local [today] (`YYYY-MM-DD`), most urgent first:
  /// past-deadline goals, certificates by days left, behind goals. At most
  /// [LoanDueAlerts.maxRows]. Archived accounts and malformed dates are skipped.
  static List<SavingsAlert> select({
    required List<Goal> goals,
    required List<(Account, SavingsProfile)> certificates,
    required String today,
  }) {
    final past = <Goal>[];
    final behind = <Goal>[];
    for (final g in goals) {
      try {
        if (GoalPace.isPastDeadline(g, today)) {
          past.add(g);
        } else if (GoalPace.isBehind(g, today)) {
          behind.add(g);
        }
      } on FormatException {
        continue;
      }
    }
    int byDeadline(Goal a, Goal b) {
      final c = (a.deadline ?? '').compareTo(b.deadline ?? '');
      return c != 0 ? c : a.name.compareTo(b.name);
    }

    past.sort(byDeadline);
    behind.sort(byDeadline);

    final due = <CertificateDueAlert>[];
    for (final (account, profile) in certificates) {
      final days = certificateDaysLeft(account, profile, today);
      if (days == null || days < 0 || days > LoanDueAlerts.alertDays) continue;
      due.add(CertificateDueAlert(accountId: account.id, accountName: account.name, days: days));
    }
    due.sort((a, b) {
      final c = a.days.compareTo(b.days);
      return c != 0 ? c : a.accountName.compareTo(b.accountName);
    });

    return [
      for (final g in past) GoalPastDeadlineAlert(g),
      ...due,
      for (final g in behind) GoalBehindAlert(g),
    ].take(LoanDueAlerts.maxRows).toList();
  }

  /// Days from [today] to the certificate's maturity in effect
  /// ([CertificateMath.termInEffect]); negative once a non-renewing
  /// certificate matured. Null for non-certificates, archived accounts or
  /// malformed data.
  static int? certificateDaysLeft(Account account, SavingsProfile profile, String today) {
    final terms = alertableCertificate(account, profile);
    if (terms == null) return null;
    try {
      final maturity = CertificateMath.termInEffect(
        maturityOn: terms.maturityOn,
        termMonths: terms.termMonths,
        autoRenew: terms.autoRenew,
        date: today,
      );
      final a = LocalDates.parse(today);
      final b = LocalDates.parse(maturity);
      return DateTime.utc(
        b.year,
        b.month,
        b.day,
      ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
    } on FormatException {
      return null;
    }
  }
}

/// Term data of a certificate that can alert or notify: a certificate
/// profile with its maturity and term set, on a non-archived account. Null
/// otherwise. Shared by the Inicio alerts and the OS notices.
({String maturityOn, int termMonths, bool autoRenew})? alertableCertificate(
  Account account,
  SavingsProfile profile,
) {
  final maturityOn = profile.maturityOn;
  final termMonths = profile.termMonths;
  if (account.isArchived ||
      profile.kind != SavingsKind.certificate ||
      maturityOn == null ||
      termMonths == null ||
      termMonths < 1) {
    return null;
  }
  return (maturityOn: maturityOn, termMonths: termMonths, autoRenew: profile.autoRenew ?? false);
}
