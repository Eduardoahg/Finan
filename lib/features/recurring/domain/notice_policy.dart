import '../../../core/utils/dates.dart';

/// Reminder stages after an occurrence enters the inbox.
enum NoticeStage {
  first(15),
  second(25),
  third(30),
  lastChance(45);

  const NoticeStage(this.day);

  /// Days after `enteredOn`.
  final int day;
}

/// Notice schedule and expiry. All times are local; day math uses calendar
/// addition (never `Duration`) so DST shifts do not move the 09:00 slot.
abstract final class NoticePolicy {
  static const noticeHour = 9;
  static const expiryHoursAfterLastChance = 48;

  static DateTime noticeAt(String enteredOn, NoticeStage s) => _at(enteredOn, s.day);

  static DateTime expiresAt(String enteredOn) =>
      _at(enteredOn, NoticeStage.lastChance.day + expiryHoursAfterLastChance ~/ 24);

  /// Stages with index >= [noticesSent] whose notice time has passed, in
  /// order. Empty if the clock is before [enteredOn].
  static List<NoticeStage> dueStages(String enteredOn, int noticesSent, DateTime now) {
    if (now.isBefore(LocalDates.parse(enteredOn))) return const [];
    return [
      for (final s in NoticeStage.values)
        if (s.index >= noticesSent && !noticeAt(enteredOn, s).isAfter(now)) s,
    ];
  }

  static bool isExpired(String enteredOn, DateTime now) {
    if (now.isBefore(LocalDates.parse(enteredOn))) return false;
    return !now.isBefore(expiresAt(enteredOn));
  }

  static DateTime _at(String enteredOn, int days) {
    final d = LocalDates.parse(enteredOn);
    return DateTime(d.year, d.month, d.day + days, noticeHour);
  }
}
