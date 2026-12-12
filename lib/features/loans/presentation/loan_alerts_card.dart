import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../savings/domain/savings_alerts.dart';
import '../../savings/providers.dart';
import '../domain/loan.dart';
import '../providers.dart';

/// Inicio card with the installments of active loans that are overdue or
/// due within `LoanDueAlerts.alertDays` days, followed by the savings alerts
/// (goals behind or past their deadline, certificates about to mature).
/// Hidden when both lists are empty.
class LoanAlertsCard extends ConsumerWidget {
  const LoanAlertsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shown = ref.watch(loanDueAlertsProvider);
    final savings = ref.watch(savingsAlertsProvider);
    if (shown.isEmpty && savings.isEmpty) return const SizedBox.shrink();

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
          savings.isEmpty ? l10n.loanAlertsTitle : l10n.alertsTitle,
          trailing: shown.isEmpty
              ? null
              : TextButton(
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
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${shown[i].loan.direction == LoanDirection.payable ? l10n.loanAlertPay : l10n.loanAlertCollect}'
                        ' · ${when(shown[i].days)}',
                        style: text.bodySmall?.copyWith(color: colors.warning),
                      ),
                      if (shown[i].days < 0 && (shown[i].accruingLateFeeMinor ?? 0) > 0)
                        // Wraps on narrow tiles instead of overflowing.
                        Wrap(
                          key: ValueKey('loan-alert-late-fee-${shown[i].installment.id}'),
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${l10n.loanAlertLateFee}: ',
                              style: text.bodySmall?.copyWith(color: colors.warning),
                            ),
                            AmountText(
                              shown[i].accruingLateFeeMinor!,
                              shown[i].loan.currencyCode,
                              style: AppTextStyles.amountSmall,
                            ),
                          ],
                        ),
                    ],
                  ),
                  trailing: AmountText(
                    shown[i].installment.totalMinor - shown[i].installment.paidMinor,
                    shown[i].loan.currencyCode,
                  ),
                  onTap: () => context.push(Routes.loan(shown[i].loan.id)),
                ),
              ],
              for (var i = 0; i < savings.length; i++) ...[
                if (i > 0 || shown.isNotEmpty) const Divider(indent: 56),
                _SavingsAlertTile(savings[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// One savings alert row: amber icon plus text (never color alone).
class _SavingsAlertTile extends StatelessWidget {
  const _SavingsAlertTile(this.alert);

  final SavingsAlert alert;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final (IconData icon, String label, String route) = switch (alert) {
      GoalBehindAlert(:final goal) => (
        Icons.schedule,
        l10n.savingsAlertGoalBehind(goal.name),
        Routes.goal(goal.id),
      ),
      GoalPastDeadlineAlert(:final goal) => (
        Icons.event_busy_outlined,
        l10n.savingsAlertGoalPastDeadline(goal.name),
        Routes.goal(goal.id),
      ),
      CertificateDueAlert(:final accountId, :final accountName, :final days) => (
        Icons.event_outlined,
        switch (days) {
          0 => l10n.savingsAlertCertificateToday(accountName),
          1 => l10n.savingsAlertCertificateTomorrow(accountName),
          _ => l10n.savingsAlertCertificateDue(days, accountName),
        },
        Routes.account(accountId),
      ),
    };
    return ListTile(
      leading: Icon(icon, color: colors.warning),
      title: Text(label),
      onTap: () => context.push(route),
    );
  }
}
