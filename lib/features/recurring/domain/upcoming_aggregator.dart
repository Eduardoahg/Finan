import '../../../core/money/currency.dart';
import '../../../core/money/fx_converter.dart';
import '../../../core/utils/dates.dart';
import '../../transactions/domain/transaction_entry.dart';
import 'recurring_rule.dart';
import 'schedule.dart';

class UpcomingOutflowsByDay {
  const UpcomingOutflowsByDay({
    required this.byDay,
    required this.totalBaseMinor,
    required this.withoutRateCount,
  });

  /// Local date -> outflow in base minor units.
  final Map<String, int> byDay;
  final int totalBaseMinor;

  /// Occurrences left out for lack of a rate.
  final int withoutRateCount;
}

class UpcomingOutflowsByCategory {
  const UpcomingOutflowsByCategory({
    required this.byCategory,
    required this.totalBaseMinor,
    required this.withoutRateCount,
  });

  /// Category id (null = uncategorised) -> outflow in base minor units.
  final Map<String?, int> byCategory;
  final int totalBaseMinor;
  final int withoutRateCount;
}

/// Outflows of the next [days] days (`[today, today + days - 1]`). Only
/// active `expense` rules count; transfers and income never do.
abstract final class UpcomingAggregator {
  static UpcomingOutflowsByDay outflowsByDay({
    required List<RecurringRule> rules,
    required String today,
    required String baseCurrency,
    required Map<String, int> latestRatesToBase,
    int days = 90,
  }) {
    final byDay = <String, int>{};
    var total = 0;
    var missing = 0;
    _visit(rules, today, days, baseCurrency, latestRatesToBase, (rule, date, base) {
      if (base == null) {
        missing++;
        return;
      }
      byDay.update(date, (v) => v + base, ifAbsent: () => base);
      total += base;
    });
    return UpcomingOutflowsByDay(byDay: byDay, totalBaseMinor: total, withoutRateCount: missing);
  }

  static UpcomingOutflowsByCategory byCategory({
    required List<RecurringRule> rules,
    required String today,
    required String baseCurrency,
    required Map<String, int> latestRatesToBase,
    int days = 90,
  }) {
    final byCat = <String?, int>{};
    var total = 0;
    var missing = 0;
    _visit(rules, today, days, baseCurrency, latestRatesToBase, (rule, date, base) {
      if (base == null) {
        missing++;
        return;
      }
      byCat.update(rule.categoryId, (v) => v + base, ifAbsent: () => base);
      total += base;
    });
    return UpcomingOutflowsByCategory(
      byCategory: byCat,
      totalBaseMinor: total,
      withoutRateCount: missing,
    );
  }

  static void _visit(
    List<RecurringRule> rules,
    String today,
    int days,
    String baseCurrency,
    Map<String, int> rates,
    void Function(RecurringRule rule, String date, int? baseMinor) onOccurrence,
  ) {
    final start = LocalDates.parse(today);
    final to = LocalDates.format(DateTime(start.year, start.month, start.day + days - 1));
    final base = Currency.of(baseCurrency);
    for (final rule in rules) {
      if (rule.kind != TransactionKind.expense || rule.status != RecurringStatus.active) {
        continue;
      }
      final due = rule.nextDueOn;
      if (due == null) continue;
      final dates = Schedule.between(rule.schedule, from: today, to: to, startingAt: due);
      int? converted;
      if (rule.currencyCode == base.code) {
        converted = rule.amountMinor;
      } else {
        final rate = rates[rule.currencyCode];
        final from = Currency.tryParse(rule.currencyCode);
        if (rate != null && rate > 0 && from != null) {
          converted = FxConverter.convert(
            amountMinor: rule.amountMinor,
            from: from,
            to: base,
            rateE8: rate,
          );
        }
      }
      for (final date in dates) {
        onOccurrence(rule, date, converted);
      }
    }
  }
}
