import 'package:freezed_annotation/freezed_annotation.dart';

part 'notification_scheduler.freezed.dart';

/// A system notification to schedule at [at] (local time).
@freezed
abstract class ScheduledNotice with _$ScheduledNotice {
  const factory ScheduledNotice({
    required int id,
    required DateTime at,
    required String title,
    required String body,
  }) = _ScheduledNotice;
}

/// Schedules OS notifications for "Por confirmar" reminders. [sync] replaces
/// the whole set: anything not in [notices] is cancelled.
abstract interface class NotificationScheduler {
  Future<void> sync(List<ScheduledNotice> notices);
}

/// Does nothing. Used on platforms without notification support and until a
/// real scheduler is installed.
class NoopNotificationScheduler implements NotificationScheduler {
  const NoopNotificationScheduler();

  @override
  Future<void> sync(List<ScheduledNotice> notices) async {}
}
