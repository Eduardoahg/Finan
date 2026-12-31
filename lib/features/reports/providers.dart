import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import 'data/drift_reports_repository.dart';
import 'domain/report_models.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
ReportsRepository reportsRepository(Ref ref) =>
    DriftReportsRepository(ref.watch(appDatabaseProvider));

/// Period currently selected on the reports screen.
@Riverpod(keepAlive: true)
class SelectedReportPeriod extends _$SelectedReportPeriod {
  @override
  ReportPeriod build() => ReportPeriod.last6Months;

  void select(ReportPeriod period) => state = period;
}

@riverpod
DateRange reportRange(Ref ref) =>
    ref.watch(selectedReportPeriodProvider).range(ref.watch(clockProvider).now());

@riverpod
Stream<List<MonthTotals>> monthlyTotals(Ref ref) =>
    ref.watch(reportsRepositoryProvider).watchMonthly(ref.watch(reportRangeProvider));

/// The last six months, whatever period the reports show.
@riverpod
Stream<List<MonthTotals>> lastMonthsTotals(Ref ref) => ref
    .watch(reportsRepositoryProvider)
    .watchMonthly(ReportPeriod.last6Months.range(ref.watch(clockProvider).now()));

@riverpod
Stream<List<CategoryTotal>> expenseByCategory(Ref ref) =>
    ref.watch(reportsRepositoryProvider).watchExpenseByCategory(ref.watch(reportRangeProvider));

@riverpod
Stream<List<SourceTotal>> incomeBySource(Ref ref) =>
    ref.watch(reportsRepositoryProvider).watchIncomeBySource(ref.watch(reportRangeProvider));

@riverpod
Stream<List<CurrencyTotal>> totalsByCurrency(Ref ref) =>
    ref.watch(reportsRepositoryProvider).watchByCurrency(ref.watch(reportRangeProvider));
