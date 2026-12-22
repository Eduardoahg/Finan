import '../../../core/money/rounding.dart';
import 'insight.dart';

/// Works out what is worth telling about the person's spending. Pure and
/// local: no AI, nothing leaves the device. Every amount is an `int` in the
/// base currency; ratios use `BigInt` so Web stays exact.
abstract final class InsightsEngine {
  static const maxInsights = 3;

  /// Days before today (inclusive) that count as "recent" for a large expense.
  static const recentDays = 7;

  /// Days before the recent window used to learn what is usual.
  static const historyDays = 90;

  /// The earliest local date [compute] reads, for [today].
  static DateTime windowStart(DateTime today) {
    final months = DateTime(today.year, today.month - 3);
    final days = DateTime(today.year, today.month, today.day - recentDays - historyDays);
    return months.isBefore(days) ? months : days;
  }

  /// At most [maxInsights], most important first: a large expense, a
  /// category spike, a possible subscription, then many small expenses.
  static List<Insight> compute(List<ExpenseFact> facts, {required DateTime today}) {
    if (facts.isEmpty) return const [];
    final day = DateTime(today.year, today.month, today.day);
    return [
      ?_largeExpense(facts, day),
      ?_categorySpike(facts, day),
      ?_subscription(facts, day),
      ?_smallFrequent(facts, day),
    ].take(maxInsights).toList(growable: false);
  }

  static String _date(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String _month(DateTime d) => _date(d).substring(0, 7);

  static String _monthAgo(DateTime today, int k) => _month(DateTime(today.year, today.month - k));

  static int _dayOf(String occurredOn) => int.parse(occurredOn.substring(8, 10));

  static int _median(List<int> values) {
    final sorted = [...values]..sort();
    final mid = sorted.length ~/ 2;
    if (sorted.length.isOdd) return sorted[mid];
    return divRoundHalfEven(
      BigInt.from(sorted[mid - 1]) + BigInt.from(sorted[mid]),
      BigInt.two,
    ).toInt();
  }

  static BigInt _big(int v) => BigInt.from(v);

  /// Average monthly expenses over the three full months before today's.
  static int _monthlyAverage(List<ExpenseFact> facts, DateTime today) {
    final months = {for (var k = 1; k <= 3; k++) _monthAgo(today, k)};
    var total = BigInt.zero;
    for (final f in facts) {
      if (months.contains(f.occurredOn.substring(0, 7))) total += _big(f.baseMinor);
    }
    return divRoundHalfEven(total, BigInt.from(3)).toInt();
  }

  static LargeExpense? _largeExpense(List<ExpenseFact> facts, DateTime today) {
    final recentFrom = _date(DateTime(today.year, today.month, today.day - recentDays + 1));
    final historyFrom = _date(
      DateTime(today.year, today.month, today.day - recentDays - historyDays + 1),
    );
    final todayKey = _date(today);
    final monthly = _monthlyAverage(facts, today);
    if (monthly <= 0) return null;

    final history = <String?, List<int>>{};
    for (final f in facts) {
      if (f.occurredOn.compareTo(historyFrom) >= 0 && f.occurredOn.compareTo(recentFrom) < 0) {
        (history[f.categoryId] ??= []).add(f.baseMinor);
      }
    }
    LargeExpense? best;
    for (final f in facts) {
      if (f.occurredOn.compareTo(recentFrom) < 0 || f.occurredOn.compareTo(todayKey) > 0) continue;
      final samples = history[f.categoryId];
      if (samples == null || samples.length < 5) continue;
      final median = _median(samples);
      if (median <= 0) continue;
      final amount = _big(f.baseMinor);
      if (amount < _big(median) * BigInt.from(3)) continue;
      // Also big for the month, not only for a cheap category.
      if (amount * BigInt.from(10) < _big(monthly)) continue;
      if (best == null || f.baseMinor > best.baseMinor) {
        best = LargeExpense(
          occurredOn: f.occurredOn,
          baseMinor: f.baseMinor,
          categoryId: f.categoryId,
          timesTypical: (amount ~/ _big(median)).toInt(),
        );
      }
    }
    return best;
  }

  static CategorySpike? _categorySpike(List<ExpenseFact> facts, DateTime today) {
    if (today.day < 5) return null;
    final current = _month(today);
    final past = [for (var k = 1; k <= 3; k++) _monthAgo(today, k)];
    final cur = <String, int>{};
    final prev = <String, Map<String, int>>{};
    var allPrev = BigInt.zero;
    for (final f in facts) {
      if (_dayOf(f.occurredOn) > today.day) continue;
      final month = f.occurredOn.substring(0, 7);
      if (past.contains(month)) allPrev += _big(f.baseMinor);
      final cat = f.categoryId;
      if (cat == null) continue;
      if (month == current) {
        cur[cat] = (cur[cat] ?? 0) + f.baseMinor;
      } else if (past.contains(month)) {
        final byMonth = prev[cat] ??= {};
        byMonth[month] = (byMonth[month] ?? 0) + f.baseMinor;
      }
    }
    final allAverage = divRoundHalfEven(allPrev, BigInt.from(3));
    if (allAverage <= BigInt.zero) return null;

    CategorySpike? best;
    for (final MapEntry(key: cat, value: now) in cur.entries) {
      final months = prev[cat];
      if (months == null || months.values.where((v) => v > 0).length < 2) continue;
      final average = divRoundHalfEven(
        months.values.fold(BigInt.zero, (a, v) => a + _big(v)),
        BigInt.from(3),
      );
      if (average <= BigInt.zero) continue;
      final diff = _big(now) - average;
      // At least 25 % more, and worth at least 5 % of a usual month so far.
      if (_big(now) * BigInt.from(100) < average * BigInt.from(125)) continue;
      if (diff * BigInt.from(20) < allAverage) continue;
      if (best == null || diff > _big(best.currentMinor - best.averageMinor)) {
        best = CategorySpike(
          categoryId: cat,
          currentMinor: now,
          averageMinor: average.toInt(),
          increaseBp: divRoundHalfEven(diff * BigInt.from(10000), average).toInt(),
        );
      }
    }
    return best;
  }

  static String _normalized(String text) =>
      text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  static PossibleSubscription? _subscription(List<ExpenseFact> facts, DateTime today) {
    final window = [for (var k = 3; k >= 0; k--) _monthAgo(today, k)];
    final groups = <String, List<ExpenseFact>>{};
    for (final f in facts) {
      if (!window.contains(f.occurredOn.substring(0, 7))) continue;
      final key = f.counterpartyId != null
          ? 'c:${f.counterpartyId}'
          : (_normalized(f.description).isEmpty ? null : 'd:${_normalized(f.description)}');
      if (key == null) continue;
      (groups[key] ??= []).add(f);
    }

    PossibleSubscription? best;
    for (final group in groups.values) {
      if (group.any((f) => f.fromRule)) continue;
      final perMonth = <String, int>{};
      for (final f in group) {
        final m = f.occurredOn.substring(0, 7);
        perMonth[m] = (perMonth[m] ?? 0) + 1;
      }
      // Once a month, and in each of the three full months before this one.
      if (perMonth.values.any((n) => n > 1)) continue;
      if (!window.take(3).every(perMonth.containsKey)) continue;
      final typical = _median([for (final f in group) f.baseMinor]);
      if (typical <= 0) continue;
      final steady = group.every(
        (f) => (_big(f.baseMinor) - _big(typical)).abs() * BigInt.from(10) <= _big(typical),
      );
      if (!steady) continue;
      final latest = group.reduce((a, b) => a.occurredOn.compareTo(b.occurredOn) >= 0 ? a : b);
      if (best == null || typical > best.typicalMinor) {
        best = PossibleSubscription(
          counterpartyId: latest.counterpartyId,
          description: latest.description.trim(),
          typicalMinor: typical,
          months: perMonth.length,
        );
      }
    }
    return best;
  }

  static SmallFrequent? _smallFrequent(List<ExpenseFact> facts, DateTime today) {
    final current = _month(today);
    final todayKey = _date(today);
    var monthTotal = BigInt.zero;
    final byCat = <String?, ({int count, int total})>{};
    for (final f in facts) {
      if (f.occurredOn.substring(0, 7) != current || f.occurredOn.compareTo(todayKey) > 0) continue;
      monthTotal += _big(f.baseMinor);
      final c = byCat[f.categoryId];
      byCat[f.categoryId] = (count: (c?.count ?? 0) + 1, total: (c?.total ?? 0) + f.baseMinor);
    }
    if (monthTotal <= BigInt.zero) return null;

    SmallFrequent? best;
    for (final MapEntry(key: cat, value: v) in byCat.entries) {
      if (v.count < 10) continue;
      // Together at least 10 % of the month; each one on average at most 5 %.
      if (_big(v.total) * BigInt.from(10) < monthTotal) continue;
      if (_big(v.total) * BigInt.from(20) > monthTotal * _big(v.count)) continue;
      if (best == null || v.count > best.count) {
        best = SmallFrequent(categoryId: cat, count: v.count, totalMinor: v.total);
      }
    }
    return best;
  }
}
