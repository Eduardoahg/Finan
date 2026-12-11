import '../../../core/notifications/fnv1a.dart';
import '../../../core/utils/dates.dart';
import '../../dashboard/domain/net_worth.dart';
import '../../recurring/domain/notification_scheduler.dart';
import 'loan.dart';

/// Notice texts for loans and cards. Never receives amounts. Domain-side
/// contract; presentation implements it from `AppLocalizations`.
abstract interface class LoanNoticeTexts {
  String installmentSoonTitle();

  String installmentTodayTitle();

  /// [date] is the short due date.
  String installmentBody(String loanName, String date);

  String cardSoonTitle();

  String cardBody(String cardName, String date);
}

/// Builds the OS notices for open loan installments and card payments.
abstract final class LoanNoticeBuilder {
  static const noticeHour = 9;

  /// Days before the due date of the early notice.
  static const leadDays = 5;

  /// [open] are unpaid installments; only those of active loans with status
  /// due/partial get notices (5 days before and on the due day, 09:00 local).
  /// [cards] are cards with debt (see `upcomingCardPayments`): one notice
  /// 5 days before the next due date or, when that moment is already past,
  /// before the following cycle's due date. Only instants after [now]. No amounts.
  static ({List<ScheduledNotice> loans, List<ScheduledNotice> cards}) build({
    required List<(Loan, LoanInstallment)> open,
    required List<UpcomingPayment> cards,
    required DateTime now,
    required LoanNoticeTexts texts,
  }) {
    final loans = <ScheduledNotice>[];
    for (final (loan, inst) in open) {
      if (loan.status != LoanStatus.active) continue;
      if (inst.status != InstallmentStatus.due && inst.status != InstallmentStatus.partial) {
        continue;
      }
      final DateTime due;
      try {
        due = LocalDates.parse(inst.dueOn);
      } on FormatException {
        continue;
      }
      final date = LocalDates.short(due);
      final body = texts.installmentBody(loan.name, date);
      void add(String tag, int daysBefore, String title) {
        final at = _at(due, -daysBefore);
        if (!at.isAfter(now)) return;
        loans.add(
          ScheduledNotice(
            id: noticeIdOf('loan|${inst.id}|$tag'),
            at: at,
            title: title,
            body: body,
          ),
        );
      }

      add('soon', leadDays, texts.installmentSoonTitle());
      add('today', 0, texts.installmentTodayTitle());
    }

    final cardNotices = <ScheduledNotice>[];
    for (final payment in cards) {
      final day = payment.card.account.paymentDueDay;
      final dues = [
        payment.dueOn,
        if (day != null) nextDueDate(DateTime(payment.dueOn.year, payment.dueOn.month + 1), day),
      ];
      for (final due in dues) {
        final at = _at(due, -leadDays);
        if (!at.isAfter(now)) continue;
        cardNotices.add(
          ScheduledNotice(
            id: noticeIdOf('card|${payment.card.account.id}|${LocalDates.format(due)}'),
            at: at,
            title: texts.cardSoonTitle(),
            body: texts.cardBody(payment.card.account.name, LocalDates.short(due)),
          ),
        );
        break;
      }
    }
    loans.sort((a, b) => a.at.compareTo(b.at));
    cardNotices.sort((a, b) => a.at.compareTo(b.at));
    return (loans: loans, cards: cardNotices);
  }

  /// Calendar math (not Duration) so DST does not move the 09:00 slot.
  static DateTime _at(DateTime day, int offsetDays) =>
      DateTime(day.year, day.month, day.day + offsetDays, noticeHour);
}
