import '../../../core/money/currency.dart';
import '../../../core/money/fx_converter.dart';
import '../../../core/utils/dates.dart';
import '../../transactions/domain/transaction_entry.dart';
import 'recurring_rule.dart';
import 'schedule.dart';

/// Annual cost of one rule; [annualBaseMinor] is null without a rate.
typedef AnnualCostItem = ({RecurringRule rule, int annualMinor, int? annualBaseMinor});

class AnnualCostSummary {
  const AnnualCostSummary({
    required this.items,
    required this.totalBaseMinor,
    required this.withoutRateCount,
  });

  final List<AnnualCostItem> items;
  final int totalBaseMinor;
  final int withoutRateCount;
}

abstract final class AnnualCostCalculator {
  /// Exact cost of every active expense rule over the 365 days from [today]
  /// (occurrences counted with [Schedule], from the rule's `nextDueOn`).
  /// [latestRatesToBase] maps currency code to a rate x 1e8.
  static AnnualCostSummary compute({
    required List<RecurringRule> rules,
    required String today,
    required String baseCurrency,
    required Map<String, int> latestRatesToBase,
  }) {
    final start = LocalDates.parse(today);
    final to = LocalDates.format(DateTime(start.year, start.month, start.day + 364));
    final base = Currency.of(baseCurrency);
    final items = <AnnualCostItem>[];
    var total = 0;
    var withoutRate = 0;
    for (final rule in rules) {
      if (rule.kind != TransactionKind.expense || rule.status != RecurringStatus.active) {
        continue;
      }
      final count = Schedule.between(
        rule.schedule,
        from: today,
        to: to,
        startingAt: rule.nextDueOn,
      ).length;
      final annual = rule.amountMinor * count;
      final converted = _toBase(annual, rule.currencyCode, base, latestRatesToBase);
      if (converted == null) {
        withoutRate++;
      } else {
        total += converted;
      }
      items.add((rule: rule, annualMinor: annual, annualBaseMinor: converted));
    }
    return AnnualCostSummary(items: items, totalBaseMinor: total, withoutRateCount: withoutRate);
  }

  static int? _toBase(int minor, String code, Currency base, Map<String, int> rates) {
    if (code == base.code) return minor;
    final rate = rates[code];
    final from = Currency.tryParse(code);
    if (rate == null || rate <= 0 || from == null) return null;
    return FxConverter.convert(amountMinor: minor, from: from, to: base, rateE8: rate);
  }
}
