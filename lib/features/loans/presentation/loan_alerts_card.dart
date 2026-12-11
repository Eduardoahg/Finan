import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';
import '../providers.dart';

/// Inicio card with the installments of active loans that are overdue or
/// due within `LoanDueAlerts.alertDays` days. Hidden when there is none.
class LoanAlertsCard extends ConsumerWidget {
  const LoanAlertsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shown = ref.watch(loanDueAlertsProvider);
    if (shown.isEmpty) return const SizedBox.shrink();

    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    String when(int days) => switch (days) {
      < 0 => l10n.loanAlertOverdue,
      0 => l10n.dueToday,
      1 => l10n.dueTomorrow,
      _ => l10n.loanAlertDueInDays(days),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(
          l10n.loanAlertsTitle,
          trailing: TextButton(
            key: const ValueKey('loan-alerts-see-all'),
            onPressed: () => context.push(Routes.loans),
            child: Text(l10n.actionSeeAll),
          ),
        ),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < shown.length; i++) ...[
                if (i > 0) const Divider(indent: 56),
                ListTile(
                  leading: Icon(Icons.event_busy_outlined, color: colors.warning),
                  title: Text(shown[i].loan.name),
                  subtitle: Text(
                    '${shown[i].loan.direction == LoanDirection.payable ? l10n.loanAlertPay : l10n.loanAlertCollect}'
                    ' · ${when(shown[i].days)}',
                    style: text.bodySmall?.copyWith(color: colors.warning),
                  ),
                  trailing: AmountText(
                    shown[i].installment.totalMinor - shown[i].installment.paidMinor,
                    shown[i].loan.currencyCode,
                  ),
                  onTap: () => context.push(Routes.loan(shown[i].loan.id)),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
