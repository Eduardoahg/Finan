import '../../../core/money/currency.dart';
import '../../../core/money/fx_converter.dart';
import '../../accounts/domain/account.dart';

/// Net worth in base currency using the latest known rates.
///
/// Accounts whose currency has no known rate are left out of the totals and
/// reported in [missingRates], so the UI can say so instead of guessing.
class NetWorthSummary {
  const NetWorthSummary({
    required this.baseCurrency,
    required this.assetsMinor,
    required this.liabilitiesMinor,
    required this.byType,
    required this.missingRates,
  });

  final String baseCurrency;

  /// Sum of positive balances.
  final int assetsMinor;

  /// Sum of negative balances (≤ 0).
  final int liabilitiesMinor;
  final Map<AccountType, int> byType;
  final Set<String> missingRates;

  int get netMinor => assetsMinor + liabilitiesMinor;

  static NetWorthSummary compute({
    required List<AccountWithBalance> accounts,
    required String baseCurrency,
    required Map<String, int> ratesToBase,
  }) {
    final base = Currency.of(baseCurrency);
    var assets = 0;
    var liabilities = 0;
    final byType = <AccountType, int>{};
    final missing = <String>{};

    for (final item in accounts) {
      final a = item.account;
      if (!a.includeInNetWorth) continue;
      final int converted;
      if (a.currencyCode == baseCurrency) {
        converted = item.balanceMinor;
      } else {
        final rate = ratesToBase[a.currencyCode];
        if (rate == null) {
          missing.add(a.currencyCode);
          continue;
        }
        converted = FxConverter.convert(
          amountMinor: item.balanceMinor,
          from: a.currency,
          to: base,
          rateE8: rate,
        );
      }
      if (converted >= 0) {
        assets += converted;
      } else {
        liabilities += converted;
      }
      byType[a.type] = (byType[a.type] ?? 0) + converted;
    }

    return NetWorthSummary(
      baseCurrency: baseCurrency,
      assetsMinor: assets,
      liabilitiesMinor: liabilities,
      byType: byType,
      missingRates: missing,
    );
  }
}

/// A credit card payment that is coming up.
typedef UpcomingPayment = ({AccountWithBalance card, DateTime dueOn, int daysLeft});

/// Next occurrence of [day] on or after [today]; clamps to the month length
/// (day 31 in February → 28/29).
DateTime nextDueDate(DateTime today, int day) {
  DateTime inMonth(int year, int month) {
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day > lastDay ? lastDay : day);
  }

  final start = DateTime(today.year, today.month, today.day);
  final candidate = inMonth(today.year, today.month);
  return candidate.isBefore(start) ? inMonth(today.year, today.month + 1) : candidate;
}

/// Credit cards with debt and a payment day, soonest first.
List<UpcomingPayment> upcomingCardPayments(List<AccountWithBalance> accounts, DateTime today) {
  final start = DateTime(today.year, today.month, today.day);
  final result = <UpcomingPayment>[];
  for (final item in accounts) {
    final day = item.account.paymentDueDay;
    if (!item.account.isCreditCard || day == null || item.balanceMinor >= 0) continue;
    final due = nextDueDate(today, day);
    result.add((card: item, dueOn: due, daysLeft: due.difference(start).inDays));
  }
  result.sort((a, b) => a.dueOn.compareTo(b.dueOn));
  return result;
}
