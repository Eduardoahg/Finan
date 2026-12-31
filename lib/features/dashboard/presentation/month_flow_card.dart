import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/counting_amount.dart';
import '../../../l10n/l10n.dart';
import '../../reports/presentation/monthly_flow_chart.dart';
import '../../reports/providers.dart';
import '../../settings/providers.dart';
import '../../transactions/providers.dart';

/// Income and expenses of the last months, with the balance of this one.
class MonthFlowCard extends ConsumerWidget {
  const MonthFlowCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final months = ref.watch(lastMonthsTotalsProvider).value;
    final totals = ref.watch(currentMonthTotalsProvider).value;
    final base = ref.watch(appSettingsProvider).value?.baseCurrency;
    final text = Theme.of(context).textTheme;
    if (months == null || totals == null || base == null) return const SizedBox(height: 360);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: Insets.lg,
              runSpacing: Insets.xs,
              children: [
                Text(context.l10n.dashboardFlow, style: text.titleSmall),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${context.l10n.transactionsMonthBalance} ', style: text.bodySmall),
                    CountingAmount(
                      totals.incomeBaseMinor - totals.expenseBaseMinor,
                      base,
                      tone: AmountTone.signed,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: Insets.lg),
            MonthlyFlowChart(months: months, currencyCode: base),
          ],
        ),
      ),
    );
  }
}
