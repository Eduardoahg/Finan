import '../../../core/notifications/fnv1a.dart';
import '../../../core/utils/dates.dart';
import '../../accounts/domain/account.dart';
import '../../goals/domain/goal.dart';
import '../../goals/domain/goal_pace.dart';
import '../../recurring/domain/notification_scheduler.dart';
import 'interest_engine.dart';
import 'savings_alerts.dart';
import 'savings_profile.dart';

/// Hub source name of the goal and certificate notices.
const savingsNoticeSource = 'savings';

/// Notice texts for goals and certificates. Never receives amounts.
/// Domain-side contract; presentation implements it from `AppLocalizations`.
abstract interface class SavingsNoticeTexts {
  String goalBehindTitle();

  String goalBehindBody(String goalName);

  String certificateSoonTitle();

  String certificateTodayTitle();

  /// [date] is the short maturity date.
  String certificateBody(String accountName, String date);
}

/// Builds the OS notices for behind goals and maturing certificates.
abstract final class SavingsNoticeBuilder {
  static const noticeHour = 9;

  /// Days before the maturity of the early certificate notice.
  static const leadDays = 5;

  /// Behind goals: one notice on day 1 of next month for a goal that will
  /// be behind on that day (rebuilt on every sync, so it disappears once
  /// the goal is back on pace). Certificates:
  /// 5 days before and on the maturity in effect
  /// ([CertificateMath.termInEffect]); an auto-renewing one also gets the
  /// following term's. Behind goals whose deadline falls before that day 1
  /// get none. All at 09:00 local, only instants after [now].
  /// No amounts. Sorted by instant.
  static List<ScheduledNotice> build({
    required List<Goal> goals,
    required List<(Account, SavingsProfile)> certificates,
    required DateTime now,
    required SavingsNoticeTexts texts,
  }) {
    final today = LocalDates.format(now);
    final notices = <ScheduledNotice>[];

    final firstOfNext = DateTime(now.year, now.month + 1, 1, noticeHour);
    final firstOfNextDay = LocalDates.format(firstOfNext);
    for (final g in goals) {
      final bool behind;
      try {
        // Judged on the day the notice fires, not today.
        behind = GoalPace.isBehind(g, firstOfNextDay);
      } on FormatException {
        continue;
      }
      // On day 1 a deadline before it has passed: the goal is no longer
      // behind but past its deadline, which has no OS notice.
      if (!behind || g.deadline!.compareTo(firstOfNextDay) < 0) continue;
      notices.add(
        ScheduledNotice(
          id: noticeIdOf('savings|goal|${g.id}|$firstOfNextDay'),
          at: firstOfNext,
          title: texts.goalBehindTitle(),
          body: texts.goalBehindBody(g.name),
        ),
      );
    }

    for (final (account, profile) in certificates) {
      final terms = alertableCertificate(account, profile);
      if (terms == null) continue;
      final (:maturityOn, :termMonths, :autoRenew) = terms;
      final List<(String, DateTime)> maturities;
      try {
        // Maturity in effect, as on the Inicio card: on an auto-renewing
        // certificate's maturity day the next term has already started.
        final first = CertificateMath.termInEffect(
          maturityOn: maturityOn,
          termMonths: termMonths,
          autoRenew: autoRenew,
          date: today,
        );
        if (autoRenew) {
          final second = CertificateMath.nextTerm(
            maturityOn: maturityOn,
            termMonths: termMonths,
            today: first,
          );
          maturities = [(first, LocalDates.parse(first)), (second, LocalDates.parse(second))];
        } else {
          maturities = [(first, LocalDates.parse(first))];
        }
      } on FormatException {
        continue;
      }
      for (final (m, due) in maturities) {
        final body = texts.certificateBody(account.name, LocalDates.short(due));
        void add(String tag, int daysBefore, String title) {
          final at = _at(due, -daysBefore);
          if (!at.isAfter(now)) return;
          notices.add(
            ScheduledNotice(
              id: noticeIdOf('savings|cert|${account.id}|$m|$tag'),
              at: at,
              title: title,
              body: body,
            ),
          );
        }

        add('soon', leadDays, texts.certificateSoonTitle());
        add('today', 0, texts.certificateTodayTitle());
      }
    }
    notices.sort((a, b) => a.at.compareTo(b.at));
    return notices;
  }

  /// Calendar math (not Duration) so DST does not move the 09:00 slot.
  static DateTime _at(DateTime day, int offsetDays) =>
      DateTime(day.year, day.month, day.day + offsetDays, noticeHour);
}
