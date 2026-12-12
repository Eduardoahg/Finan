import '../../../core/utils/dates.dart';
import 'interest_engine.dart';
import 'rate_schedule.dart';

/// Net accrued in the current christmas cycle and the day it is delivered.
typedef ChristmasEstimate = ({int netMinor, String deliverOn});

/// The christmas savings cycle in effect on `today`: from 1 January (or the
/// opening date, if later) to 15 December.
abstract final class ChristmasCycle {
  /// First day of the cycle that contains [today], or null between 16 and
  /// 31 December (no cycle runs then).
  static String? start({required String today, required String openingDate}) {
    final d = LocalDates.parse(today);
    if (d.month == 12 && d.day > 15) return null;
    final jan1 = '${today.substring(0, 4)}-01-01';
    return openingDate.compareTo(jan1) > 0 ? openingDate : jan1;
  }

  /// The day the cycle containing [today] is delivered.
  static String deliverOn(String today) {
    final d = LocalDates.parse(today);
    final year = d.month == 12 && d.day > 15 ? d.year + 1 : d.year;
    return '$year-12-15';
  }

  /// Net interest accrued in the cycle from [from] to [today] on the real
  /// daily balance ([openingBalanceMinor] at the start of [from]).
  static int accruedNet({
    required int openingBalanceMinor,
    required List<BalanceChange> changes,
    required String from,
    required String today,
    required RateSchedule rates,
    required InterestTerms terms,
  }) {
    if (from.compareTo(today) > 0) return 0;
    final run = InterestEngine.run(
      openingBalanceMinor: openingBalanceMinor,
      from: from,
      to: today,
      changes: changes,
      rates: rates,
      terms: terms,
      capitalize: false,
    );
    return run.closes.fold(0, (sum, c) => sum + c.netMinor) + run.pendingNetMinor;
  }
}
