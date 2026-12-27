import '../../../core/money/currency.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/notifications/fnv1a.dart';
import '../../../core/notifications/notice_hub.dart';
import '../../../core/utils/dates.dart';
import 'notice_policy.dart';
import 'notification_scheduler.dart';
import 'pending_occurrence.dart';
import 'recurring_rule.dart';

/// Notice texts. Domain-side contract; presentation implements it from
/// `AppLocalizations` so the domain never imports Flutter.
abstract interface class NoticeTexts {
  /// Title of the notice on the due date.
  String dueTitle();

  /// Body of the due-date notice: rule [name] and short [date], never an
  /// amount. [automatic]: the rule posts by itself.
  String dueBody(String name, String date, {required bool automatic});

  /// Title of the day 15/25/30 notices.
  String title();

  /// Title of the last-chance (day 45) notice.
  String lastChanceTitle();

  /// Body without amount: rule [name], short [date], lowercase [reason].
  String body(String name, String date, String reason);

  /// Body with amount, only for last-chance and never in privacy mode.
  String lastChanceBody(String name, String date, String reason, String amount);

  /// Lowercase reason fragment. [from] and [to] are currency codes, used by
  /// rate reasons only (rule currency to base currency).
  String reason(PendingReason reason, {required String from, required String to});
}

/// Builds the OS notices for open pending items.
abstract final class NoticeBuilder {
  /// Upper bound of notices handed to the OS (Android caps alarms per app).
  static const maxScheduled = NoticeHub.maxScheduled;

  /// Only notices strictly after [now], for the oldest open item of each
  /// rule (the only one that can be resolved), soonest first and at most
  /// [maxScheduled]. [baseCurrency] feeds the rate reasons.
  static List<ScheduledNotice> build(
    List<(PendingOccurrence, RecurringRule)> items, {
    required DateTime now,
    required bool privacyMode,
    required NoticeTexts texts,
    required MoneyFormatter formatter,
    required String baseCurrency,
  }) {
    final heads = <String, (PendingOccurrence, RecurringRule)>{};
    for (final entry in items) {
      final current = heads[entry.$1.ruleId];
      if (current == null || entry.$1.dueOn.compareTo(current.$1.dueOn) < 0) {
        heads[entry.$1.ruleId] = entry;
      }
    }
    final out = <ScheduledNotice>[];
    for (final (item, rule) in heads.values) {
      final date = LocalDates.short(LocalDates.parse(item.dueOn));
      final reason = texts.reason(item.reason, from: rule.currencyCode, to: baseCurrency);
      for (final stage in NoticeStage.values) {
        if (stage.index < item.noticesSent) continue;
        final at = NoticePolicy.noticeAt(item.enteredOn, stage);
        if (!at.isAfter(now)) continue;
        final last = stage == NoticeStage.lastChance;
        final currency = Currency.tryParse(rule.currencyCode);
        final showAmount = last && !privacyMode && currency != null;
        out.add(
          ScheduledNotice(
            id: noticeId(item.ruleId, item.dueOn, stage),
            at: at,
            title: last ? texts.lastChanceTitle() : texts.title(),
            body: showAmount
                ? texts.lastChanceBody(
                    rule.name,
                    date,
                    reason,
                    formatter.formatMinor(rule.amountMinor, currency),
                  )
                : texts.body(rule.name, date, reason),
          ),
        );
      }
    }
    out.sort((a, b) => a.at.compareTo(b.at));
    return out.length > maxScheduled ? out.sublist(0, maxScheduled) : out;
  }

  /// FNV-1a 32-bit of `ruleId|dueOn|stage`, masked to a positive int.
  static int noticeId(String ruleId, String dueOn, NoticeStage s) =>
      noticeIdOf('$ruleId|$dueOn|${s.name}');
}
