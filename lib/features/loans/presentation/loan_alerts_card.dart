import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';
import '../providers.dart';

/// Inicio card with the installments of active loans that are overdue or
/// due within [alertDays] days. Hidden when there is none.
class LoanAlertsCard extends ConsumerWidget {
  const LoanAlertsCard({super.key});

  static const alertDays = 5;
  static const maxRows = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(openInstallmentsProvider).value ?? const [];
    final now = ref.watch(clockProvider).now();
    final today = DateTime.utc(now.year, now.month, now.day);

    final alerts = <({Loan loan, LoanInstallment inst, int days})>[];
    for (final (loan, inst) in open) {
      if (loan.status != LoanStatus.active) continue;
      final DateTime due;
      try {
        due = LocalDates.parse(inst.dueOn);
      } on FormatException {
        continue;
      }
      final days = DateTime.utc(due.year, due.month, due.day).difference(today).inDays;
      if (days <= alertDays) alerts.add((loan: loan, inst: inst, days: days));
    }
    if (alerts.isEmpty) return const SizedBox.shrink();
    alerts.sort((a, b) => a.inst.dueOn.compareTo(b.inst.dueOn));

    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    String when(int days) => switch (days) {
      < 0 => l10n.loanAlertOverdue,
      0 => l10n.dueToday,
      1 => l10n.dueTomorrow,
      _ => l10n.loanAlertDueInDays(days),
    };

    final shown = alerts.take(maxRows).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l10n.loanAlertsTitle),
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
                    shown[i].inst.totalMinor - shown[i].inst.paidMinor,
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
