import '../../../core/utils/dates.dart';

/// Income and expense of one calendar month, in base currency.
typedef MonthTotals = ({String month, int incomeBaseMinor, int expenseBaseMinor});

/// Expense of a root category (subcategories rolled up), in base currency.
typedef CategoryTotal = ({String? categoryId, int baseMinor, int count});

/// Income of one income source (null = no source), in base currency.
typedef SourceTotal = ({String? incomeSourceId, int baseMinor, int count});

/// Totals in the original currency of the transactions.
typedef CurrencyTotal = ({String currencyCode, int incomeMinor, int expenseMinor});

typedef DateRange = ({DateTime from, DateTime to});

enum ReportPeriod {
  thisMonth,
  lastMonth,
  last3Months,
  last6Months,
  last12Months,
  thisYear;

  /// Inclusive local-date range for [now].
  DateRange range(DateTime now) {
    final monthStart = DateTime(now.year, now.month);
    final monthEnd = DateTime(now.year, now.month + 1, 0);
    return switch (this) {
      thisMonth => (from: monthStart, to: monthEnd),
      lastMonth => (from: DateTime(now.year, now.month - 1), to: DateTime(now.year, now.month, 0)),
      last3Months => (from: DateTime(now.year, now.month - 2), to: monthEnd),
      last6Months => (from: DateTime(now.year, now.month - 5), to: monthEnd),
      last12Months => (from: DateTime(now.year, now.month - 11), to: monthEnd),
      thisYear => (from: DateTime(now.year), to: DateTime(now.year, 12, 31)),
    };
  }
}

/// Every month key (`YYYY-MM`) between [from] and [to], inclusive.
List<String> monthKeys(DateTime from, DateTime to) {
  final keys = <String>[];
  var cursor = DateTime(from.year, from.month);
  final last = DateTime(to.year, to.month);
  while (!cursor.isAfter(last)) {
    keys.add(LocalDates.format(cursor).substring(0, 7));
    cursor = DateTime(cursor.year, cursor.month + 1);
  }
  return keys;
}

/// Fills months without movements with zeros so charts keep a steady axis.
List<MonthTotals> fillMonths(List<MonthTotals> totals, DateTime from, DateTime to) {
  final byMonth = {for (final t in totals) t.month: t};
  return [
    for (final key in monthKeys(from, to))
      byMonth[key] ?? (month: key, incomeBaseMinor: 0, expenseBaseMinor: 0),
  ];
}

abstract interface class ReportsRepository {
  Stream<List<MonthTotals>> watchMonthly(DateRange range);
  Stream<List<CategoryTotal>> watchExpenseByCategory(DateRange range);
  Stream<List<SourceTotal>> watchIncomeBySource(DateRange range);
  Stream<List<CurrencyTotal>> watchByCurrency(DateRange range);
}
