import 'interest_engine.dart';
import 'rate_schedule.dart';
import 'savings_profile.dart';
import 'savings_repository.dart';

typedef ComparisonRow = ({String month, int estimatedNetMinor, int realMinor});

/// Estimated vs. recorded interest, month by month.
abstract final class InterestComparison {
  /// First day of the oldest month shown: what to pass as `from` to
  /// `SavingsRepository.watchActivity`.
  static String fromDate({required String today, int months = 6}) =>
      addMonthsClamped('${today.substring(0, 7)}-01', -(months - 1));

  /// The last [months] months up to the month of [today], oldest first. Each
  /// month is simulated on its own on the real daily balance, closing on its
  /// last day whatever the profile's compounding, so the table compares like
  /// with like. The current month is estimated up to [today] (rounded as if
  /// closed). [startOn]: a certificate accrues from that day only.
  static List<ComparisonRow> lastMonths({
    required AccountActivity activity,
    required RateSchedule rates,
    required InterestTerms terms,
    required String today,
    int months = 6,
    String? startOn,
  }) {
    final first = fromDate(today: today, months: months);
    final monthly = InterestTerms(
      compounding: Compounding.monthly,
      dayCount: terms.dayCount,
      withholdingBp: terms.withholdingBp,
      kind: terms.kind,
      maturityOn: terms.maturityOn,
    );
    final changes = [...activity.changes]..sort((a, b) => a.date.compareTo(b.date));
    final rows = <ComparisonRow>[];
    for (var i = 0; i < months; i++) {
      final monthStart = addMonthsClamped(first, i);
      final month = monthStart.substring(0, 7);
      final monthEnd = addMonthsClamped(monthStart, 1);
      final lastDay = _dayBefore(monthEnd);
      final to = lastDay.compareTo(today) < 0 ? lastDay : today;
      final runFrom = startOn != null && startOn.compareTo(monthStart) > 0 ? startOn : monthStart;
      var estimated = 0;
      if (runFrom.compareTo(to) <= 0) {
        var opening = activity.openingBalanceMinor;
        for (final c in changes) {
          if (c.date.compareTo(runFrom) < 0) opening += c.deltaMinor;
        }
        final run = InterestEngine.run(
          openingBalanceMinor: opening,
          from: runFrom,
          to: to,
          changes: changes,
          rates: rates,
          terms: monthly,
          capitalize: false,
        );
        estimated = run.closes.fold(0, (sum, c) => sum + c.netMinor) + run.pendingNetMinor;
      }
      rows.add((
        month: month,
        estimatedNetMinor: estimated,
        realMinor: activity.realInterestByMonth[month] ?? 0,
      ));
    }
    return rows;
  }

  static String _dayBefore(String date) {
    final d = DateTime.utc(
      int.parse(date.substring(0, 4)),
      int.parse(date.substring(5, 7)),
      int.parse(date.substring(8, 10)) - 1,
    );
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year.toString().padLeft(4, '0')}-$m-$day';
  }
}
