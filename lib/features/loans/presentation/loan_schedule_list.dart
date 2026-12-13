import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../domain/loan.dart';

/// Installment calendar with a text + icon status per row.
class LoanScheduleList extends StatelessWidget {
  const LoanScheduleList({
    super.key,
    required this.loan,
    required this.installments,
    required this.today,
  });

  final Loan loan;
  final List<LoanInstallment> installments;

  /// Local `YYYY-MM-DD`.
  final String today;

  @override
  Widget build(BuildContext context) {
    if (installments.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;

    (IconData, String, Color) status(LoanInstallment i) {
      final open = i.status == InstallmentStatus.due || i.status == InstallmentStatus.partial;
      // Card plans have no overdue state: their installments post by themselves.
      if (open && !loan.isCardPlan && i.dueOn.compareTo(today) < 0) {
        return (Icons.error_outline, l10n.loanInstallmentOverdue, colors.warning);
      }
      // An undone card plan row is not posted by itself any more.
      if (open && loan.isCardPlan && i.autoPostSkipped) {
        return (Icons.pan_tool_outlined, l10n.cardPlanInstallmentManual, colors.warning);
      }
      return switch (i.status) {
        InstallmentStatus.paid => (
          Icons.check_circle_outline,
          l10n.loanInstallmentPaid,
          colors.income,
        ),
        InstallmentStatus.partial => (Icons.timelapse, l10n.loanInstallmentPartial, colors.warning),
        InstallmentStatus.skipped => (
          Icons.remove_circle_outline,
          l10n.loanInstallmentSkipped,
          colors.textSecondary,
        ),
        InstallmentStatus.due => (Icons.schedule, l10n.loanInstallmentDue, colors.textSecondary),
      };
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l10n.loanScheduleTitle),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var n = 0; n < installments.length; n++) ...[
                if (n > 0) const Divider(indent: 56),
                Builder(
                  builder: (context) {
                    final i = installments[n];
                    final (icon, label, tint) = status(i);
                    return ListTile(
                      leading: Icon(icon, color: tint),
                      title: Text(
                        l10n.loanInstallmentLabel(
                          i.seq,
                          LocalDates.short(LocalDates.parse(i.dueOn)),
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label, style: text.bodySmall?.copyWith(color: tint)),
                          if (i.insuranceMinor > 0)
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text('${l10n.loanScheduleInsurance}: ', style: text.bodySmall),
                                AmountText(
                                  i.insuranceMinor,
                                  loan.currencyCode,
                                  textAlign: TextAlign.start,
                                ),
                              ],
                            ),
                        ],
                      ),
                      trailing: AmountText(i.totalMinor, loan.currencyCode),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
