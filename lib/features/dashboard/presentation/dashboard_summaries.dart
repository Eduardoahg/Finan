import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/counting_amount.dart';
import '../../../l10n/l10n.dart';
import '../../appearance/domain/appearance.dart';
import '../../recurring/upcoming_providers.dart';
import '../../settings/providers.dart';
import '../../transactions/providers.dart';
import '../providers.dart';
import 'missing_rates_notice.dart';

/// Top of the home on wide screens: the figures that matter, side by side.
/// A section hidden by the user takes its figures with it.
class DashboardSummaries extends ConsumerWidget {
  const DashboardSummaries({super.key, required this.visible});

  final List<HomeSection> visible;

  /// Window width from which all of them share one row.
  static const _oneRow = 1280.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final worth = ref.watch(netWorthProvider);
    final month = ref.watch(currentMonthTotalsProvider).value;
    final base = ref.watch(appSettingsProvider).value?.baseCurrency;
    final week = ref.watch(upcomingWeekProvider);

    final showsMonth = visible.contains(HomeSection.month);
    final tiles = [
      if (visible.contains(HomeSection.netWorth))
        _Summary(
          label: l10n.dashboardNetWorth,
          amount: worth == null
              ? null
              : CountingAmount(
                  worth.netMinor,
                  worth.baseCurrency,
                  style: AppTextStyles.amountLarge,
                  textAlign: TextAlign.start,
                ),
          details: [
            if (worth != null) ...[
              (l10n.dashboardAssets, worth.assetsMinor, worth.baseCurrency),
              (l10n.dashboardLiabilities, worth.liabilitiesMinor.abs(), worth.baseCurrency),
            ],
          ],
        ),
      if (showsMonth)
        for (final (label, minor, tone) in [
          (l10n.dashboardMonthIncome, month?.incomeBaseMinor, AmountTone.income),
          (l10n.dashboardMonthExpenses, month?.expenseBaseMinor, AmountTone.expense),
        ])
          _Summary(
            label: label,
            amount: minor == null || base == null
                ? null
                : CountingAmount(
                    minor,
                    base,
                    tone: tone,
                    style: AppTextStyles.amountLarge,
                    textAlign: TextAlign.start,
                  ),
          ),
      if (week != null && visible.contains(HomeSection.week))
        _Summary(
          label: l10n.dashboardDueWeek,
          amount: AmountText(
            week.outflowBaseMinor,
            week.baseCurrency,
            style: AppTextStyles.amountLarge,
            textAlign: TextAlign.start,
            color: context.finanColors.warning,
          ),
        ),
    ];
    if (tiles.isEmpty) return const SizedBox.shrink();

    final perRow = MediaQuery.sizeOf(context).width >= _oneRow ? tiles.length : 2;
    final missing = visible.contains(HomeSection.netWorth) ? worth?.missingRates : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var from = 0; from < tiles.length; from += perRow)
          Padding(
            padding: EdgeInsets.only(top: from == 0 ? 0 : Insets.lg),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, tile) in tiles.skip(from).take(perRow).indexed) ...[
                    if (i > 0) const SizedBox(width: Insets.lg),
                    Expanded(child: tile),
                  ],
                ],
              ),
            ),
          ),
        if (missing != null && missing.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: Insets.sm),
            child: MissingRatesNotice(currencies: missing),
          ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.label, required this.amount, this.details = const []});

  final String label;

  /// Null while it loads.
  final Widget? amount;

  /// Smaller figures below: label, amount and currency.
  final List<(String, int, String)> details;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // A long figure gets smaller: cut short it would read as another one.
    Widget whole(Widget child) =>
        FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: child);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: text.labelSmall),
            const SizedBox(height: Insets.xs),
            SizedBox(height: Insets.xxl, child: amount == null ? null : whole(amount!)),
            for (final (name, minor, currency) in details)
              whole(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('$name ', style: text.bodySmall),
                    AmountText(minor, currency, style: AppTextStyles.amountSmall),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
