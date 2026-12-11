import '../../../core/notifications/fnv1a.dart';
import '../../../core/utils/dates.dart';
import '../../accounts/domain/account.dart';
import '../../goals/domain/goal.dart';
import '../../goals/domain/goal_pace.dart';
import '../../recurring/domain/notification_scheduler.dart';
import 'interest_engine.dart';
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

  /// Behind goals: one notice on day 1 of next month (rebuilt on every
  /// sync, so it disappears once the goal is back on pace). Certificates:
  /// 5 days before and on the maturity day; an auto-renewing one also gets
  /// the following term's. All at 09:00 local, only instants after [now].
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
    for (final g in goals) {
      final bool behind;
      try {
        behind = GoalPace.isBehind(g, today);
      } on FormatException {
        continue;
      }
      if (!behind) continue;
      notices.add(
        ScheduledNotice(
          id: noticeIdOf('savings|goal|${g.id}|${LocalDates.format(firstOfNext)}'),
          at: firstOfNext,
          title: texts.goalBehindTitle(),
          body: texts.goalBehindBody(g.name),
        ),
      );
    }

    for (final (account, profile) in certificates) {
      final maturityOn = profile.maturityOn;
      final termMonths = profile.termMonths;
      if (account.isArchived ||
          profile.kind != SavingsKind.certificate ||
          maturityOn == null ||
          termMonths == null ||
          termMonths < 1) {
        continue;
      }
      final List<(String, DateTime)> maturities;
      try {
        if (profile.autoRenew ?? false) {
          // First maturity on or after today (its 09:00 may still be ahead),
          // then the one after it.
          final first = CertificateMath.nextTerm(
            maturityOn: maturityOn,
            termMonths: termMonths,
            today: addDays(today, -1),
          );
          final second = CertificateMath.nextTerm(
            maturityOn: maturityOn,
            termMonths: termMonths,
            today: first,
          );
          maturities = [(first, LocalDates.parse(first)), (second, LocalDates.parse(second))];
        } else {
          maturities = [(maturityOn, LocalDates.parse(maturityOn))];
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
