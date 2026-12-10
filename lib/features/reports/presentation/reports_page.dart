import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/shell.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../categories/providers.dart';
import '../../income_sources/providers.dart';
import '../../settings/providers.dart';
import '../domain/report_models.dart';
import '../providers.dart';
import 'horizontal_bars.dart';
import 'monthly_flow_chart.dart';

class ReportsPage extends ConsumerWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compact = MediaQuery.sizeOf(context).width < Breakpoints.medium;
    final wide = MediaQuery.sizeOf(context).width >= Breakpoints.expanded;
    final period = ref.watch(selectedReportPeriodProvider);
    final base = ref.watch(appSettingsProvider).value?.baseCurrency;
    if (base == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    const breakdowns = [_ExpenseByCategory(), _IncomeBySource()];

    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.reportsTitle),
        actions: [if (compact) const PrivacyToggleButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Insets.lg, 0, Insets.lg, Insets.xxl),
        children: [
          ConstrainedContent(
            maxWidth: 1180,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Filters sit in one row above the charts.
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final p in ReportPeriod.values)
                        Padding(
                          padding: const EdgeInsets.only(right: Insets.sm),
                          child: ChoiceChip(
                            label: Text(p.label(context.l10n)),
                            selected: p == period,
                            onSelected: (_) =>
                                ref.read(selectedReportPeriodProvider.notifier).select(p),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: Insets.sm),
                Text(context.l10n.reportsNote(base), style: Theme.of(context).textTheme.bodySmall),
                _MonthlySection(base: base),
                if (wide)
                  const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _ExpenseByCategory()),
                      SizedBox(width: Insets.xl),
                      Expanded(child: _IncomeBySource()),
                    ],
                  )
                else
                  ...breakdowns,
                const _ByCurrency(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlySection extends ConsumerStatefulWidget {
  const _MonthlySection({required this.base});
  final String base;

  @override
  ConsumerState<_MonthlySection> createState() => _MonthlySectionState();
}

class _MonthlySectionState extends ConsumerState<_MonthlySection> {
  bool _table = false;

  @override
  Widget build(BuildContext context) {
    final months = ref.watch(monthlyTotalsProvider).value;
    final text = Theme.of(context).textTheme;
    final income = months?.fold<int>(0, (s, m) => s + m.incomeBaseMinor) ?? 0;
    final expense = months?.fold<int>(0, (s, m) => s + m.expenseBaseMinor) ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          context.l10n.reportsMonthly,
          trailing: SegmentedButton<bool>(
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: [
              ButtonSegment(
                value: false,
                icon: const Icon(Icons.bar_chart, size: 18),
                tooltip: context.l10n.reportsChart,
              ),
              ButtonSegment(
                value: true,
                icon: const Icon(Icons.table_rows_outlined, size: 18),
                tooltip: context.l10n.reportsTable,
              ),
            ],
            selected: {_table},
            onSelectionChanged: (s) => setState(() => _table = s.first),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Insets.lg),
            child: months == null
                ? const SizedBox(height: 280, child: Center(child: CircularProgressIndicator()))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: Insets.xxl,
                        runSpacing: Insets.md,
                        children: [
                          _Total(
                            context.l10n.income,
                            AmountText(income, widget.base, tone: AmountTone.income),
                          ),
                          _Total(
                            context.l10n.expenses,
                            AmountText(expense, widget.base, tone: AmountTone.expense),
                          ),
                          _Total(
                            context.l10n.balance,
                            AmountText(
                              income - expense,
                              widget.base,
                              tone: AmountTone.signed,
                              style: AppTextStyles.amountLarge,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Insets.xl),
                      if (_table)
                        _MonthTable(months: months, base: widget.base)
                      else if (income == 0 && expense == 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: Insets.xxl),
                          child: Text(
                            context.l10n.reportsEmptyPeriod,
                            textAlign: TextAlign.center,
                            style: text.bodySmall,
                          ),
                        )
                      else
                        MonthlyFlowChart(months: months, currencyCode: widget.base),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _MonthTable extends StatelessWidget {
  const _MonthTable({required this.months, required this.base});
  final List<MonthTotals> months;
  final String base;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget cell(Widget child, {bool end = true}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: Insets.sm, horizontal: Insets.xs),
      child: Align(alignment: end ? Alignment.centerRight : Alignment.centerLeft, child: child),
    );
    return Table(
      columnWidths: const {0: FlexColumnWidth(1.2)},
      border: TableBorder(horizontalInside: BorderSide(color: context.finanColors.outline)),
      children: [
        TableRow(
          children: [
            cell(Text(context.l10n.month, style: text.labelSmall), end: false),
            cell(Text(context.l10n.income, style: text.labelSmall)),
            cell(Text(context.l10n.expenses, style: text.labelSmall)),
            cell(Text(context.l10n.balance, style: text.labelSmall)),
          ],
        ),
        for (final m in months.reversed)
          TableRow(
            children: [
              cell(Text(LocalDates.monthYear(LocalDates.parse('${m.month}-01'))), end: false),
              cell(AmountText(m.incomeBaseMinor, base)),
              cell(AmountText(m.expenseBaseMinor, base)),
              cell(
                AmountText(m.incomeBaseMinor - m.expenseBaseMinor, base, tone: AmountTone.signed),
              ),
            ],
          ),
      ],
    );
  }
}

class _ExpenseByCategory extends ConsumerWidget {
  const _ExpenseByCategory();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = ref.watch(expenseByCategoryProvider).value;
    final categories = ref.watch(categoriesByIdProvider);
    final base = ref.watch(appSettingsProvider).value!.baseCurrency;
    return _BreakdownCard(
      title: context.l10n.reportsByCategory,
      empty: context.l10n.reportsNoExpenses,
      base: base,
      color: context.finanColors.expense,
      items: totals == null
          ? null
          : [
              for (final t in totals)
                (
                  label: t.categoryId == null
                      ? context.l10n.reportsNoCategory
                      : categories[t.categoryId]?.name ?? context.l10n.reportsDeletedCategory,
                  valueMinor: t.baseMinor,
                  caption: context.l10n.transactionCount(t.count),
                ),
            ],
    );
  }
}

class _IncomeBySource extends ConsumerWidget {
  const _IncomeBySource();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = ref.watch(incomeBySourceProvider).value;
    final sources = ref.watch(incomeSourcesByIdProvider);
    final base = ref.watch(appSettingsProvider).value!.baseCurrency;
    return _BreakdownCard(
      title: context.l10n.reportsBySource,
      empty: context.l10n.reportsNoIncome,
      base: base,
      color: context.finanColors.income,
      items: totals == null
          ? null
          : [
              for (final t in totals)
                (
                  label: t.incomeSourceId == null
                      ? context.l10n.reportsNoSource
                      : sources[t.incomeSourceId]?.name ?? context.l10n.reportsDeletedSource,
                  valueMinor: t.baseMinor,
                  caption: sources[t.incomeSourceId]?.kind.label,
                ),
            ],
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  const _BreakdownCard({
    required this.title,
    required this.empty,
    required this.base,
    required this.color,
    required this.items,
  });

  final String title;
  final String empty;
  final String base;
  final Color color;
  final List<BarItem>? items;

  @override
  Widget build(BuildContext context) {
    final list = items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(title),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Insets.lg),
            child: list == null
                ? const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()))
                : list.isEmpty
                ? Text(empty, style: Theme.of(context).textTheme.bodySmall)
                : HorizontalBars(items: list, currencyCode: base, color: color),
          ),
        ),
      ],
    );
  }
}

/// Totals in the original currency, for multi-currency users.
class _ByCurrency extends ConsumerWidget {
  const _ByCurrency();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = ref.watch(totalsByCurrencyProvider).value ?? const [];
    if (totals.length < 2) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(context.l10n.reportsByCurrency),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < totals.length; i++) ...[
                if (i > 0) const Divider(),
                ListTile(
                  title: Text(totals[i].currencyCode),
                  subtitle: Row(
                    children: [
                      Flexible(
                        child: AmountText(
                          totals[i].incomeMinor,
                          totals[i].currencyCode,
                          tone: AmountTone.income,
                          style: AppTextStyles.amountSmall,
                          textAlign: TextAlign.start,
                        ),
                      ),
                      const SizedBox(width: Insets.lg),
                      Flexible(
                        child: AmountText(
                          totals[i].expenseMinor,
                          totals[i].currencyCode,
                          tone: AmountTone.expense,
                          style: AppTextStyles.amountSmall,
                          textAlign: TextAlign.start,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Total extends StatelessWidget {
  const _Total(this.label, this.value);
  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelSmall),
      const SizedBox(height: Insets.xs),
      value,
    ],
  );
}

extension on ReportPeriod {
  String label(AppLocalizations l10n) => switch (this) {
    ReportPeriod.thisMonth => l10n.periodThisMonth,
    ReportPeriod.lastMonth => l10n.periodLastMonth,
    ReportPeriod.last3Months => l10n.periodLast3Months,
    ReportPeriod.last6Months => l10n.periodLast6Months,
    ReportPeriod.last12Months => l10n.periodLast12Months,
    ReportPeriod.thisYear => l10n.periodThisYear,
  };
}
