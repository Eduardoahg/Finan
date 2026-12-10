import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/utils/clock.dart';
import '../../core/utils/dates.dart';
import '../accounts/providers.dart';
import '../exchange_rates/providers.dart';
import '../settings/providers.dart';
import '../transactions/domain/transaction_entry.dart';
import '../transactions/domain/transaction_filter.dart';
import '../transactions/providers.dart';
import 'domain/annual_cost_calculator.dart';
import 'domain/projection_calculator.dart';
import 'domain/recurring_rule.dart';
import 'domain/schedule.dart';
import 'domain/upcoming_aggregator.dart';
import 'providers.dart';

part 'upcoming_providers.g.dart';

/// Days covered by the projection, the list and the category bars.
const upcomingHorizonDays = 90;

/// 13 weeks starting on a Monday can reach 97 days past today.
const _heatmapDays = 98;

/// Local `YYYY-MM-DD` of today.
@riverpod
String upcomingToday(Ref ref) => LocalDates.format(ref.watch(clockProvider).now());

/// Transactions dated after today. Balances already include them.
@riverpod
Stream<List<TransactionEntry>> upcomingFutureDated(Ref ref) {
  final today = LocalDates.parse(ref.watch(upcomingTodayProvider));
  final tomorrow = DateTime(today.year, today.month, today.day + 1);
  return ref
      .watch(transactionRepositoryProvider)
      .watchTransactions(filter: TransactionFilter(from: tomorrow), limit: 2000);
}

/// Daily balance projection per account id; null while inputs load.
@riverpod
Map<String, AccountProjection>? upcomingProjection(Ref ref) {
  final accounts = ref.watch(accountsProvider()).value;
  final rules = ref.watch(recurringRulesProvider).value;
  final pending = ref.watch(pendingOccurrencesProvider).value;
  final future = ref.watch(upcomingFutureDatedProvider).value;
  if (accounts == null || rules == null || pending == null || future == null) return null;
  return ProjectionCalculator.project(
    accounts: {
      for (final a in accounts)
        a.account.id: ProjectionAccount(
          currencyCode: a.account.currencyCode,
          balanceMinor: a.balanceMinor,
          type: a.account.type,
        ),
    },
    rules: rules,
    pending: pending,
    futureDated: future,
    today: ref.watch(upcomingTodayProvider),
    days: upcomingHorizonDays,
  );
}

/// Expense outflows per day in base currency (calendar window).
@riverpod
UpcomingOutflowsByDay? upcomingOutflows(Ref ref, {int days = _heatmapDays}) {
  final inputs = _aggregatorInputs(ref);
  if (inputs == null) return null;
  return UpcomingAggregator.outflowsByDay(
    rules: inputs.rules,
    today: ref.watch(upcomingTodayProvider),
    baseCurrency: inputs.base,
    latestRatesToBase: inputs.rates,
    days: days,
  );
}

@riverpod
UpcomingOutflowsByCategory? upcomingByCategory(Ref ref, int days) {
  final inputs = _aggregatorInputs(ref);
  if (inputs == null) return null;
  return UpcomingAggregator.byCategory(
    rules: inputs.rules,
    today: ref.watch(upcomingTodayProvider),
    baseCurrency: inputs.base,
    latestRatesToBase: inputs.rates,
    days: days,
  );
}

@riverpod
AnnualCostSummary? upcomingAnnualCost(Ref ref) {
  final inputs = _aggregatorInputs(ref);
  if (inputs == null) return null;
  return AnnualCostCalculator.compute(
    rules: inputs.rules,
    today: ref.watch(upcomingTodayProvider),
    baseCurrency: inputs.base,
    latestRatesToBase: inputs.rates,
  );
}

/// Base currency code; null while settings load.
@riverpod
String? upcomingBaseCurrency(Ref ref) => ref.watch(appSettingsProvider).value?.baseCurrency;

typedef UpcomingOccurrence = ({String date, RecurringRule rule});

/// Occurrences of active rules in the next [upcomingHorizonDays] days.
@riverpod
List<UpcomingOccurrence> upcomingOccurrences(Ref ref) {
  final rules = ref.watch(recurringRulesProvider).value ?? const <RecurringRule>[];
  final today = ref.watch(upcomingTodayProvider);
  final start = LocalDates.parse(today);
  final to = LocalDates.format(
    DateTime(start.year, start.month, start.day + upcomingHorizonDays - 1),
  );
  final out = <UpcomingOccurrence>[];
  for (final rule in rules) {
    final due = rule.nextDueOn;
    if (rule.status != RecurringStatus.active || due == null) continue;
    for (final date in Schedule.between(rule.schedule, from: today, to: to, startingAt: due)) {
      out.add((date: date, rule: rule));
    }
  }
  out.sort((a, b) {
    final byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : a.rule.name.compareTo(b.rule.name);
  });
  return out;
}

/// What the "Próximos 7 días" card on Inicio shows.
class UpcomingWeekSummary {
  const UpcomingWeekSummary({
    required this.outflowBaseMinor,
    required this.baseCurrency,
    required this.withoutRateCount,
    required this.pendingCount,
    this.negativeAccountName,
    this.negativeOn,
  });

  final int outflowBaseMinor;
  final String baseCurrency;
  final int withoutRateCount;
  final int pendingCount;

  /// First account projected below zero, and the day it happens.
  final String? negativeAccountName;
  final String? negativeOn;

  bool get hasNegative => negativeOn != null;
}

/// Null while inputs load, or when there is nothing to show.
@riverpod
UpcomingWeekSummary? upcomingWeek(Ref ref) {
  final inputs = _aggregatorInputs(ref);
  final pending = ref.watch(pendingOccurrencesProvider).value;
  final projection = ref.watch(upcomingProjectionProvider);
  final accounts = ref.watch(accountsProvider()).value;
  if (inputs == null || pending == null) return null;
  final week = UpcomingAggregator.outflowsByDay(
    rules: inputs.rules,
    today: ref.watch(upcomingTodayProvider),
    baseCurrency: inputs.base,
    latestRatesToBase: inputs.rates,
    days: 7,
  );
  String? negativeOn;
  String? negativeName;
  if (projection != null && accounts != null) {
    for (final a in accounts) {
      final on = projection[a.account.id]?.firstNegativeOn;
      if (on != null && (negativeOn == null || on.compareTo(negativeOn) < 0)) {
        negativeOn = on;
        negativeName = a.account.name;
      }
    }
  }
  final hasRules = inputs.rules.any((r) => r.status == RecurringStatus.active);
  if (!hasRules && pending.isEmpty) return null;
  return UpcomingWeekSummary(
    outflowBaseMinor: week.totalBaseMinor,
    baseCurrency: inputs.base,
    withoutRateCount: week.withoutRateCount,
    pendingCount: pending.length,
    negativeAccountName: negativeName,
    negativeOn: negativeOn,
  );
}

({List<RecurringRule> rules, String base, Map<String, int> rates})? _aggregatorInputs(Ref ref) {
  final rules = ref.watch(recurringRulesProvider).value;
  final base = ref.watch(upcomingBaseCurrencyProvider);
  final rates = ref.watch(latestRatesToBaseProvider).value;
  if (rules == null || base == null || rates == null) return null;
  return (rules: rules, base: base, rates: rates);
}
