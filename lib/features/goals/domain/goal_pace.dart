import '../../../core/money/rounding.dart';
import '../../../core/utils/dates.dart';
import '../../savings/domain/interest_engine.dart';
import 'goal.dart';

/// Pace, "behind" and reach-date rules for goals. Pure integer/BigInt math.
abstract final class GoalPace {
  /// Longest simulation: 50 years.
  static const int maxMonths = 600;

  /// Whole calendar months from [from] to [to] (a month counts once the day
  /// of month is reached). Negative if [to] is before [from].
  static int monthsBetween(String from, String to) {
    final a = LocalDates.parse(from);
    final b = LocalDates.parse(to);
    final months = (b.year - a.year) * 12 + (b.month - a.month);
    if (months > 0 && b.day < a.day) return months - 1;
    if (months < 0 && b.day > a.day) return months + 1;
    return months;
  }

  /// Monthly amount to reach the target by [deadline], rounded up to the
  /// minor unit over at least one month. Null if already reached or the
  /// deadline is before [today].
  static int? suggestedMonthly({
    required int targetMinor,
    required int progressMinor,
    required String today,
    required String deadline,
  }) {
    final remaining = targetMinor - progressMinor;
    if (remaining <= 0 || deadline.compareTo(today) < 0) return null;
    final months = monthsBetween(today, deadline);
    final divisor = months < 1 ? 1 : months;
    return (remaining + divisor - 1) ~/ divisor;
  }

  /// `half_even(target × elapsed days / total days)`, null without deadline.
  static int? expectedByToday(Goal g, String today) {
    final deadline = g.deadline;
    if (deadline == null) return null;
    final total = _days(g.startOn, deadline);
    if (total <= 0) return null;
    final elapsed = _days(g.startOn, today).clamp(0, total);
    return divRoundHalfEven(
      BigInt.from(g.targetMinor) * BigInt.from(elapsed),
      BigInt.from(total),
    ).toInt();
  }

  /// Active goal with a future-or-today deadline whose progress is below the
  /// expected pace. A goal past its deadline is [isPastDeadline], not behind.
  static bool isBehind(Goal g, String today) {
    if (g.status != GoalStatus.active || g.deadline == null) return false;
    if (today.compareTo(g.startOn) <= 0 || isPastDeadline(g, today)) return false;
    final expected = expectedByToday(g, today);
    return expected != null && g.progressMinor < expected;
  }

  static bool isPastDeadline(Goal g, String today) {
    final deadline = g.deadline;
    return g.status == GoalStatus.active && deadline != null && deadline.compareTo(today) < 0;
  }

  /// Net of the contributions of the last 3 months (`today - 3 months`,
  /// exclusive, to [today], inclusive) divided by 3, half-even.
  static int averageMonthly(List<GoalContribution> c, String today) {
    final from = addMonthsClamped(today, -3);
    var sum = BigInt.zero;
    for (final x in c) {
      if (x.occurredOn.compareTo(from) > 0 && x.occurredOn.compareTo(today) <= 0) {
        sum += BigInt.from(x.amountMinor);
      }
    }
    return divRoundHalfEven(sum, BigInt.from(3)).toInt();
  }

  /// Date the goal is reached saving [monthlyMinor] a month without
  /// interest. [today] if nothing is missing; null if [monthlyMinor] <= 0 or
  /// it takes more than [maxMonths].
  static String? reachDate({
    required int remainingMinor,
    required int monthlyMinor,
    required String today,
  }) {
    if (remainingMinor <= 0) return today;
    if (monthlyMinor <= 0) return null;
    final months = (remainingMinor + monthlyMinor - 1) ~/ monthlyMinor;
    if (months > maxMonths) return null;
    return addMonthsClamped(today, months);
  }

  /// Like [reachDate] but with the estimated interest, using a single
  /// [InterestEngine.project] call over 1..[maxMonths] months. Null if not
  /// reached within [maxMonths].
  static String? reachDateWithInterest({
    required int progressMinor,
    required int targetMinor,
    required int monthlyMinor,
    required String today,
    required int rateBp,
    required InterestTerms terms,
  }) {
    if (progressMinor >= targetMinor) return today;
    final rows = InterestEngine.project(
      balanceMinor: progressMinor,
      today: today,
      horizonsMonths: [for (var m = 1; m <= maxMonths; m++) m],
      monthlyContributionMinor: monthlyMinor < 0 ? 0 : monthlyMinor,
      rateBp: rateBp,
      terms: terms,
    );
    for (final row in rows) {
      if (row.balanceMinor >= targetMinor) return addMonthsClamped(today, row.months);
    }
    return null;
  }

  static int _days(String from, String to) {
    final a = LocalDates.parse(from);
    final b = LocalDates.parse(to);
    return DateTime.utc(
      b.year,
      b.month,
      b.day,
    ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
  }
}

abstract final class GoalTemplates {
  /// December 15: this year if at least 30 days away, else next year.
  static String christmasDeadline(String today) {
    final year = LocalDates.parse(today).year;
    final thisYear = '$year-12-15';
    final days = DateTime.utc(year, 12, 15)
        .difference(DateTime.utc(year, LocalDates.parse(today).month, LocalDates.parse(today).day))
        .inDays;
    return days >= 30 ? thisYear : '${year + 1}-12-15';
  }
}
