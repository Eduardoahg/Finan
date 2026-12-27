import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/notifications/notice_hub.dart';
import '../../../core/utils/clock.dart';
import '../domain/due_notice_builder.dart';
import '../domain/notice_builder.dart';
import '../domain/notice_environment.dart';
import '../domain/notice_policy.dart';
import '../domain/pending_occurrence.dart';
import '../domain/recurring_rule.dart';

/// Hub source name of recurring notices.
const recurringNoticeSource = 'recurring';

/// Keeps `noticesSent` current and pushes the full notice list to the hub.
class NoticeSync {
  NoticeSync(this._db, this._clock, this._hub, this._environment);

  final AppDatabase _db;
  final Clock _clock;
  final NoticeHub _hub;
  final NoticeEnvironment Function()? _environment;

  /// Raises `noticesSent` of open items to the number of stages already due.
  /// Never lowers it, so a clock moved back changes nothing.
  Future<void> updateSent() async {
    final now = _clock.now();
    final n = _db.recurringPendingNotices;
    final open = await (_db.select(n)..where((x) => x.resolvedAt.isNull())).get();
    for (final item in open) {
      final due = NoticeStage.values
          .where((s) => !NoticePolicy.noticeAt(item.enteredOn, s).isAfter(now))
          .length;
      if (due <= item.noticesSent) continue;
      await (_db.update(n)..where((x) => x.ruleId.equals(item.ruleId) & x.dueOn.equals(item.dueOn)))
          .write(RecurringPendingNoticesCompanion(noticesSent: Value(due)));
    }
  }

  /// Builds the due-date notices of [dueRules] and the reminders of every open
  /// item, and hands them to the hub as the `recurring` source.
  /// [items] are the open items with their rules. Failures are logged only.
  Future<void> sync(
    Future<List<(PendingOccurrence, RecurringRule)>> Function() items,
    Future<List<DueNoticeRule>> Function() dueRules,
  ) async {
    final environment = _environment;
    if (environment == null) {
      // Nothing to schedule, but release the hub's wait for this source.
      await _hub.update(recurringNoticeSource, const []);
      return;
    }
    try {
      final env = environment();
      final base = (await _db.select(_db.userSettings).getSingle()).baseCurrency;
      final now = _clock.now();
      final reminders = NoticeBuilder.build(
        await items(),
        now: now,
        privacyMode: env.privacyMode,
        texts: env.texts,
        formatter: env.formatter,
        baseCurrency: base,
      );
      final due = DueNoticeBuilder.build(await dueRules(), now: now, texts: env.texts);
      await _hub.update(recurringNoticeSource, [...due, ...reminders]);
    } on Object catch (error, stackTrace) {
      AppLogger.error('Notice sync failed', error, stackTrace);
    }
  }
}
