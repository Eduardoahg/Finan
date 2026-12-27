import '../../../core/notifications/fnv1a.dart';
import '../../../core/utils/dates.dart';
import 'notice_builder.dart';
import 'notice_policy.dart';
import 'notification_scheduler.dart';
import 'recurring_rule.dart';
import 'schedule.dart';

/// A rule whose occurrences on or after the local date [from] get a notice.
typedef DueNoticeRule = ({RecurringRule rule, String from});

/// Builds the OS notices of the due date itself. They are scheduled ahead of
/// time because the generator only runs while the app is open.
abstract final class DueNoticeBuilder {
  /// Occurrences scheduled per rule, so that a daily rule does not take the
  /// whole OS budget. They are renewed every time the app opens.
  static const maxPerRule = 5;

  /// Only notices strictly after [now], soonest first. Never carries amounts.
  static List<ScheduledNotice> build(
    List<DueNoticeRule> rules, {
    required DateTime now,
    required NoticeTexts texts,
  }) {
    final out = <ScheduledNotice>[];
    for (final (:rule, :from) in rules) {
      var count = 0;
      var dueOn = Schedule.firstOnOrAfter(rule.schedule, from);
      while (dueOn != null && count < maxPerRule) {
        final at = noticeAt(dueOn, rule.noticeMinute);
        if (at.isAfter(now)) {
          out.add(
            ScheduledNotice(
              id: noticeIdOf('${rule.id}|$dueOn|due'),
              at: at,
              title: texts.dueTitle(),
              body: texts.dueBody(
                rule.name,
                LocalDates.short(LocalDates.parse(dueOn)),
                automatic: rule.mode == RecurringMode.autoPost,
              ),
            ),
          );
          count++;
        }
        dueOn = Schedule.firstAfter(rule.schedule, dueOn);
      }
    }
    return out..sort((a, b) => a.at.compareTo(b.at));
  }

  /// Local time of the notice for [dueOn]: [minute] since midnight, or the
  /// default hour. Calendar fields (never `Duration`) keep it on a DST day.
  static DateTime noticeAt(String dueOn, int? minute) {
    final d = LocalDates.parse(dueOn);
    final m = minute ?? NoticePolicy.noticeHour * 60;
    return DateTime(d.year, d.month, d.day, m ~/ 60, m % 60);
  }
}
