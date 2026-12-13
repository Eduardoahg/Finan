import '../../../core/money/currency.dart';
import '../../../core/money/fx_converter.dart';
import '../../../core/utils/dates.dart';
import '../../accounts/domain/account.dart';
import '../../cards/domain/card_cycle.dart';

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

/// A credit card payment that is coming up. [daysLeft] is negative when the
/// due date has passed and the statement is still unpaid. [dueMinor] is the
/// closed statement's unpaid debt (positive).
typedef UpcomingPayment = ({AccountWithBalance card, DateTime dueOn, int daysLeft, int dueMinor});

/// Next occurrence of [day] on or after [today]; clamps to the month length
/// (day 31 in February -> 28/29).
DateTime nextDueDate(DateTime today, int day) {
  final start = DateTime(today.year, today.month, today.day);
  final candidate = LocalDates.clampedDay(today.year, today.month, day);
  return candidate.isBefore(start)
      ? LocalDates.clampedDay(today.year, today.month + 1, day)
      : candidate;
}

/// Credit cards whose closed statement still has an amount due and a payment
/// day, soonest first. A card with debt but nothing left of its statement
/// (only new charges) is not listed. [cycles] by account id.
///
/// A card without a statement day has no cycle: it is listed while it has
/// debt and a payment day, due on the next payment day for its whole debt.
List<UpcomingPayment> upcomingCardPayments(
  List<AccountWithBalance> accounts,
  Map<String, CardCycleView> cycles,
  DateTime today,
) {
  final start = DateTime(today.year, today.month, today.day);
  final result = <UpcomingPayment>[];
  for (final item in accounts) {
    final account = item.account;
    final payDay = account.paymentDueDay;
    if (account.isCreditCard && account.statementDay == null) {
      if (payDay == null || item.balanceMinor >= 0) continue;
      final due = nextDueDate(today, payDay);
      result.add((
        card: item,
        dueOn: due,
        daysLeft: due.difference(start).inDays,
        dueMinor: -item.balanceMinor,
      ));
      continue;
    }
    final cycle = cycles[item.account.id];
    final due = cycle?.dueOn;
    if (!item.account.isCreditCard || cycle == null || due == null) continue;
    if (cycle.dueFromStatementMinor <= 0) continue;
    result.add((
      card: item,
      dueOn: due,
      daysLeft: due.difference(start).inDays,
      dueMinor: cycle.dueFromStatementMinor,
    ));
  }
  result.sort((a, b) => a.dueOn.compareTo(b.dueOn));
  return result;
}
