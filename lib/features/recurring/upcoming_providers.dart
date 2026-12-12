import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/utils/clock.dart';
import '../../core/utils/dates.dart';
import '../accounts/providers.dart';
import '../categories/domain/category.dart';
import '../categories/providers.dart';
import '../exchange_rates/providers.dart';
import '../loans/data/insurance_category.dart';
import '../loans/data/interest_category.dart';
import '../loans/domain/installment_movements.dart';
import '../loans/domain/loan.dart';
import '../loans/providers.dart';
import '../settings/providers.dart';
import '../transactions/domain/transaction_entry.dart';
import '../transactions/domain/transaction_filter.dart';
import '../transactions/providers.dart';
import 'domain/annual_cost_calculator.dart';
import 'domain/projection_calculator.dart';
import 'domain/recurring_rule.dart';
import 'domain/schedule.dart';
import 'domain/scheduled_movement.dart';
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

/// Open loan installments seen as scheduled movements.
class UpcomingLoanSchedule {
  const UpcomingLoanSchedule({
    required this.open,
    required this.movements,
    required this.withoutRate,
  });

  /// Open installments of active loans, with their loan (the
  /// "Próximos" list). Only those with a payment account become
  /// [movements]: without one no account moves.
  final List<(Loan, LoanInstallment)> open;
  final List<ScheduledMovement> movements;

  /// Installments left out for lack of a loan -> account currency rate.
  final List<(Loan, LoanInstallment)> withoutRate;

  static const empty = UpcomingLoanSchedule(open: [], movements: [], withoutRate: []);

  /// Payable installments without rate due in `[today, today + days - 1]`
  /// (overdue ones count as today). Receivable ones are no outflow.
  int withoutRatePayableWithin(String today, int days) {
    final start = LocalDates.parse(today);
    final last = LocalDates.format(DateTime(start.year, start.month, start.day + days - 1));
    return withoutRate
        .where((e) => e.$1.direction == LoanDirection.payable && e.$2.dueOn.compareTo(last) <= 0)
        .length;
  }
}

/// Loan installments as movements; null while inputs load.
@riverpod
UpcomingLoanSchedule? upcomingLoanSchedule(Ref ref) {
  final open = ref.watch(openInstallmentsProvider).value;
  final base = ref.watch(upcomingBaseCurrencyProvider);
  final rates = ref.watch(latestRatesToBaseProvider).value;
  final recorded = ref.watch(recordedInstallmentPartsProvider).value;
  if (open == null || base == null || rates == null || recorded == null) return null;
  final qualifying = [
    for (final e in open)
      if (e.$1.status == LoanStatus.active && InstallmentMovements.remainingMinor(e.$2) > 0) e,
  ];
  if (qualifying.isEmpty) return UpcomingLoanSchedule.empty;
  final accountCurrency = {
    for (final a in ref.watch(accountsByIdProvider).values) a.id: a.currencyCode,
  };
  final categories = ref.watch(categoriesProvider(includeArchived: true)).value ?? const [];
  String? interestId(CategoryKind kind) {
    for (final c in categories) {
      if (c.kind == kind && c.name.toLowerCase() == InterestCategory.name.toLowerCase()) {
        return c.id;
      }
    }
    return null;
  }

  String? insuranceId() {
    for (final c in categories) {
      if (c.kind == CategoryKind.expense &&
          c.parentId == null &&
          c.name.toLowerCase() == InsuranceCategory.name.toLowerCase()) {
        return c.id;
      }
    }
    return null;
  }

  final pairs = <(String, String)>{
    for (final (loan, _) in qualifying)
      if (accountCurrency[loan.paymentAccountId] case final to?) (loan.currencyCode, to),
  };
  final result = InstallmentMovements.forLoans(
    open: qualifying,
    today: ref.watch(upcomingTodayProvider),
    rateE8ByPair: InstallmentMovements.pairRates(
      pairs: pairs,
      latestRatesToBase: rates,
      baseCurrency: base,
    ),
    accountCurrency: accountCurrency,
    recordedParts: recorded,
    insuranceCategoryId: insuranceId(),
    interestCategoryIds: {
      LoanDirection.payable: interestId(CategoryKind.expense),
      LoanDirection.receivable: interestId(CategoryKind.income),
    },
  );
  final missing = {for (final i in result.withoutRate) i.id};
  return UpcomingLoanSchedule(
    open: qualifying,
    movements: result.movements,
    withoutRate: [
      for (final e in qualifying)
        if (missing.contains(e.$2.id)) e,
    ],
  );
}

/// Daily balance projection per account id; null while inputs load.
@riverpod
Map<String, AccountProjection>? upcomingProjection(Ref ref) {
  final accounts = ref.watch(accountsProvider()).value;
  final rules = ref.watch(recurringRulesProvider).value;
  final pending = ref.watch(pendingOccurrencesProvider).value;
  final future = ref.watch(upcomingFutureDatedProvider).value;
  final loans = ref.watch(upcomingLoanScheduleProvider);
  if (accounts == null || rules == null || pending == null || future == null || loans == null) {
    return null;
  }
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
    extra: loans.movements,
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
    extra: inputs.loans.movements,
    extraWithoutRate: inputs.loans.withoutRatePayableWithin(ref.watch(upcomingTodayProvider), days),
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
    extra: inputs.loans.movements,
    extraWithoutRate: inputs.loans.withoutRatePayableWithin(ref.watch(upcomingTodayProvider), days),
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

/// One row of the "Próximos" list: a rule occurrence or a loan installment.
sealed class UpcomingItem {
  const UpcomingItem(this.date);

  /// Local `YYYY-MM-DD`; overdue installments show today.
  final String date;

  String get label;
}

class UpcomingRuleItem extends UpcomingItem {
  const UpcomingRuleItem(super.date, this.rule);

  final RecurringRule rule;

  @override
  String get label => rule.name;
}

class UpcomingInstallmentItem extends UpcomingItem {
  const UpcomingInstallmentItem(
    super.date, {
    required this.loan,
    required this.installment,
    required this.withoutRate,
  });

  final Loan loan;
  final LoanInstallment installment;

  /// No rate loan -> payment account currency: not in the projection.
  final bool withoutRate;

  /// What is still owed, in the loan currency.
  int get remainingMinor => InstallmentMovements.remainingMinor(installment);

  @override
  String get label => loan.name;
}

/// Occurrences of active rules and open loan installments in the next
/// [upcomingHorizonDays] days.
@riverpod
List<UpcomingItem> upcomingOccurrences(Ref ref) {
  final rules = ref.watch(recurringRulesProvider).value ?? const <RecurringRule>[];
  final loans = ref.watch(upcomingLoanScheduleProvider) ?? UpcomingLoanSchedule.empty;
  final today = ref.watch(upcomingTodayProvider);
  final start = LocalDates.parse(today);
  final to = LocalDates.format(
    DateTime(start.year, start.month, start.day + upcomingHorizonDays - 1),
  );
  final out = <UpcomingItem>[];
  for (final rule in rules) {
    final due = rule.nextDueOn;
    if (rule.status != RecurringStatus.active || due == null) continue;
    for (final date in Schedule.between(rule.schedule, from: today, to: to, startingAt: due)) {
      out.add(UpcomingRuleItem(date, rule));
    }
  }
  final missing = {for (final e in loans.withoutRate) e.$2.id};
  for (final (loan, inst) in loans.open) {
    final date = inst.dueOn.compareTo(today) < 0 ? today : inst.dueOn;
    if (date.compareTo(to) > 0) continue;
    out.add(
      UpcomingInstallmentItem(
        date,
        loan: loan,
        installment: inst,
        withoutRate: missing.contains(inst.id),
      ),
    );
  }
  out.sort((a, b) {
    final byDate = a.date.compareTo(b.date);
    return byDate != 0 ? byDate : a.label.compareTo(b.label);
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
    extra: inputs.loans.movements,
    extraWithoutRate: inputs.loans.withoutRatePayableWithin(ref.watch(upcomingTodayProvider), 7),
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
  if (!hasRules && pending.isEmpty && inputs.loans.open.isEmpty) return null;
  return UpcomingWeekSummary(
    outflowBaseMinor: week.totalBaseMinor,
    baseCurrency: inputs.base,
    withoutRateCount: week.withoutRateCount,
    pendingCount: pending.length,
    negativeAccountName: negativeName,
    negativeOn: negativeOn,
  );
}

({List<RecurringRule> rules, String base, Map<String, int> rates, UpcomingLoanSchedule loans})?
_aggregatorInputs(Ref ref) {
  final rules = ref.watch(recurringRulesProvider).value;
  final base = ref.watch(upcomingBaseCurrencyProvider);
  final rates = ref.watch(latestRatesToBaseProvider).value;
  final loans = ref.watch(upcomingLoanScheduleProvider);
  if (rules == null || base == null || rates == null || loans == null) return null;
  return (rules: rules, base: base, rates: rates, loans: loans);
}
