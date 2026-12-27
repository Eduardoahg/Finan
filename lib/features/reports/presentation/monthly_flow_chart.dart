import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/privacy/privacy_mode.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/motion.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/growing.dart';
import '../../../l10n/l10n.dart';
import '../domain/report_models.dart';

/// Income above the zero line, expenses below it, one bar per month.
///
/// Green vs terracotta fails the protanopia separation check, so identity is
/// carried by position (above/below zero) and the legend, never by hue alone.
/// Coordinates are `double` only as chart geometry; every label is
/// formatted from the integer minor units.
class MonthlyFlowChart extends ConsumerWidget {
  const MonthlyFlowChart({super.key, required this.months, required this.currencyCode});

  final List<MonthTotals> months;
  final String currencyCode;

  static const _formatter = MoneyFormatter();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final hidden = ref.watch(privacyModeProvider);
    final currency = Currency.of(currencyCode);

    var maxIncome = 0;
    var maxExpense = 0;
    for (final m in months) {
      if (m.incomeBaseMinor > maxIncome) maxIncome = m.incomeBaseMinor;
      if (m.expenseBaseMinor > maxExpense) maxExpense = m.expenseBaseMinor;
    }
    final top = (maxIncome == 0 ? 1 : maxIncome) * 1.1;
    final bottom = -(maxExpense == 0 ? 1 : maxExpense) * 1.1;
    final barWidth = months.length > 8 ? 10.0 : 16.0;
    final ring = colors.surface;

    String monthLabel(String key) {
      final date = LocalDates.parse('$key-01');
      final short = LocalDates.short(date).split(' ')[1];
      return months.length > 6 ? short : '$short ${date.year % 100}';
    }

    String money(int minor) => hidden ? '••••' : _formatter.formatMinor(minor, currency);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: Insets.xl,
          runSpacing: Insets.sm,
          children: [
            _LegendItem(color: colors.income, label: context.l10n.chartIncomeLegend),
            _LegendItem(color: colors.expense, label: context.l10n.chartExpenseLegend),
          ],
        ),
        const SizedBox(height: Insets.lg),
        SizedBox(
          height: 240,
          child: Growing(
            builder: (context, grown) => BarChart(
              duration: Motion.of(context, grown < 1 ? Duration.zero : Motion.quick),
              BarChartData(
                maxY: top,
                minY: bottom,
                alignment: BarChartAlignment.spaceAround,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: value == 0 ? colors.textSecondary : colors.outline,
                    strokeWidth: value == 0 ? 1 : 0.5,
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: !hidden,
                      reservedSize: 44,
                      getTitlesWidget: (value, meta) {
                        if (value == meta.max || value == meta.min) return const SizedBox.shrink();
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            compactAmount(value.round(), currency.exponent),
                            style: text.labelSmall?.copyWith(fontFeatures: AppTextStyles.tabular),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= months.length) return const SizedBox.shrink();
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(monthLabel(months[i].month), style: text.labelSmall),
                        );
                      },
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  handleBuiltInTouches: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => colors.textPrimary,
                    tooltipBorderRadius: BorderRadius.circular(Radii.sm),
                    fitInsideHorizontally: true,
                    fitInsideVertically: true,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final m = months[group.x];
                      final style = text.bodySmall!.copyWith(
                        color: colors.background,
                        fontFeatures: AppTextStyles.tabular,
                      );
                      return BarTooltipItem(
                        '${LocalDates.monthYear(LocalDates.parse('${m.month}-01'))}\n',
                        style.copyWith(fontWeight: FontWeight.w600),
                        children: [
                          TextSpan(
                            text: context.l10n.chartTooltip(
                              money(m.incomeBaseMinor),
                              money(m.expenseBaseMinor),
                              money(m.incomeBaseMinor - m.expenseBaseMinor),
                            ),
                            style: style,
                          ),
                        ],
                      );
                    },
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < months.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          fromY: -months[i].expenseBaseMinor * grown,
                          toY: months[i].incomeBaseMinor * grown,
                          width: barWidth,
                          color: Colors.transparent,
                          borderRadius: BorderRadius.zero,
                          rodStackItems: [
                            BarChartRodStackItem(
                              -months[i].expenseBaseMinor * grown,
                              0,
                              colors.expense,
                              borderSide: BorderSide(color: ring, width: 1),
                            ),
                            BarChartRodStackItem(
                              0,
                              months[i].incomeBaseMinor * grown,
                              colors.income,
                              borderSide: BorderSide(color: ring, width: 1),
                            ),
                          ],
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
      ),
      const SizedBox(width: Insets.sm),
      Flexible(child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
    ],
  );
}
