import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money/currency.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/privacy/privacy_mode.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/providers.dart';
import '../domain/projection_calculator.dart';
import '../upcoming_providers.dart';

/// Projected daily balance of one account over the next 90 days, with a
/// vertical mark and a text line on the first negative day.
///
/// Coordinates are `double` only as chart geometry; every label is
/// formatted from the integer minor units.
class ProjectionLineChart extends ConsumerStatefulWidget {
  const ProjectionLineChart({super.key});

  @override
  ConsumerState<ProjectionLineChart> createState() => _ProjectionLineChartState();
}

class _ProjectionLineChartState extends ConsumerState<ProjectionLineChart> {
  static const _formatter = MoneyFormatter();
  static const _chartHeight = 220.0;
  static const _axisInterval = 30.0;

  String? _accountId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final hidden = ref.watch(privacyModeProvider);
    final accounts = ref.watch(accountsProvider()).value;
    final projection = ref.watch(upcomingProjectionProvider);
    if (accounts == null || projection == null) {
      return const SizedBox(
        height: _chartHeight,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (accounts.isEmpty) return Text(l10n.upcomingNoAccounts, style: text.bodySmall);

    final account = _selected(accounts, projection);
    final series = projection[account.id]!;
    final currency = Currency.of(account.currencyCode);
    final daily = series.daily;
    final negativeOn = series.firstNegativeOn;
    final negativeIndex = negativeOn == null ? -1 : daily.indexWhere((d) => d.date == negativeOn);

    String money(int minor) => hidden ? l10n.amountHidden : _formatter.formatMinor(minor, currency);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButton<String>(
          isExpanded: true,
          value: account.id,
          hint: Text(l10n.upcomingChartAccount),
          items: [
            for (final a in accounts)
              DropdownMenuItem(
                value: a.account.id,
                child: Text(
                  '${a.account.name} (${a.account.currencyCode})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (id) => setState(() => _accountId = id),
        ),
        const SizedBox(height: Insets.md),
        SizedBox(
          height: _chartHeight,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: (daily.length - 1).toDouble(),
              borderData: FlBorderData(show: false),
              gridData: FlGridData(
                drawVerticalLine: false,
                getDrawingHorizontalLine: (_) => FlLine(color: colors.outline, strokeWidth: 0.5),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(),
                rightTitles: const AxisTitles(),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: !hidden,
                    reservedSize: 48,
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
                    interval: _axisInterval,
                    getTitlesWidget: (value, meta) {
                      final i = value.toInt();
                      if (i < 0 || i >= daily.length) return const SizedBox.shrink();
                      final label = LocalDates.short(LocalDates.parse(daily[i].date));
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(label.split(' ').take(2).join(' '), style: text.labelSmall),
                      );
                    },
                  ),
                ),
              ),
              extraLinesData: ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(y: 0, color: colors.textSecondary, strokeWidth: 1),
                ],
                verticalLines: [
                  if (negativeIndex >= 0)
                    VerticalLine(
                      x: negativeIndex.toDouble(),
                      color: colors.warning,
                      strokeWidth: 2,
                      dashArray: const [4, 4],
                    ),
                ],
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => colors.textPrimary,
                  getTooltipItems: (spots) => [
                    for (final s in spots)
                      LineTooltipItem(
                        '${LocalDates.short(LocalDates.parse(daily[s.spotIndex].date))}\n'
                        '${money(daily[s.spotIndex].balanceMinor)}',
                        TextStyle(color: colors.surface, fontFeatures: AppTextStyles.tabular),
                      ),
                  ],
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: [
                    for (var i = 0; i < daily.length; i++)
                      FlSpot(i.toDouble(), daily[i].balanceMinor.toDouble()),
                  ],
                  color: colors.transfer,
                  barWidth: 2,
                  dotData: const FlDotData(show: false),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Insets.md),
        Row(
          children: [
            Icon(
              negativeOn == null ? Icons.check_circle_outline : Icons.warning_amber_rounded,
              size: 18,
              color: negativeOn == null ? colors.textSecondary : colors.warning,
            ),
            const SizedBox(width: Insets.sm),
            Expanded(
              child: Text(
                negativeOn == null
                    ? l10n.upcomingNoNegative
                    : l10n.upcomingNegativeOn(LocalDates.short(LocalDates.parse(negativeOn))),
                style: text.bodySmall,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// The chosen account; by default the first one that goes negative.
  Account _selected(List<AccountWithBalance> accounts, Map<String, AccountProjection> projection) {
    for (final a in accounts) {
      if (a.account.id == _accountId && projection.containsKey(a.account.id)) return a.account;
    }
    final candidates = accounts.where((a) => projection.containsKey(a.account.id)).toList();
    final negative = candidates.where((a) => projection[a.account.id]!.firstNegativeOn != null);
    return (negative.isNotEmpty ? negative : candidates).first.account;
  }
}
