import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../../loans/domain/card_plan_kind.dart';
import '../../loans/domain/loan.dart';
import '../../loans/domain/loan_progress.dart';
import '../../loans/providers.dart';

/// "Cuotas": the card's plans (installment purchases and extra financing)
/// with installments paid, next installment and what is left to pay.
class CardPlansCard extends ConsumerWidget {
  const CardPlansCard({super.key, required this.account});

  final Account account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final plans = ref.watch(cardPlansProvider(account.id)).value ?? const <Loan>[];
    // Active plans first, the newest on top (repository order).
    final sorted = [
      ...plans.where((p) => p.status == LoanStatus.active),
      ...plans.where((p) => p.status != LoanStatus.active),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: SectionLabel(l10n.cardPlansTitle)),
            // An archived card takes no new plans.
            if (!account.isArchived)
              TextButton.icon(
                key: const ValueKey('card-plan-add'),
                onPressed: () => context.push(Routes.newCardPlan(account.id)),
                icon: const Icon(Icons.add),
                label: Text(l10n.cardPlansAdd),
              ),
          ],
        ),
        if (sorted.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Insets.md),
            child: Text(l10n.cardPlansEmpty, textAlign: TextAlign.center),
          )
        else
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < sorted.length; i++) ...[
                  if (i > 0) const Divider(indent: Insets.lg),
                  _PlanTile(cardId: account.id, plan: sorted[i]),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _PlanTile extends ConsumerWidget {
  const _PlanTile({required this.cardId, required this.plan});

  final String cardId;
  final Loan plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final installments = ref.watch(loanInstallmentsProvider(plan.id)).value ?? const [];

    final paid = installments.where((i) => i.status == InstallmentStatus.paid).length;
    final total = plan.termCount ?? installments.length;
    final next = LoanProgress.nextOpen(installments);
    var leftMinor = 0;
    var manual = false;
    for (final i in installments) {
      final open = i.status == InstallmentStatus.due || i.status == InstallmentStatus.partial;
      if (!open) continue;
      leftMinor += i.totalMinor - i.paidMinor;
      if (i.autoPostSkipped) manual = true;
    }
    final kind = switch (plan.cardPlanKind) {
      CardPlanKind.extraFinancing => l10n.cardPlanKindExtraFinancing,
      _ => l10n.cardPlanKindInstallmentPurchase,
    };

    return ListTile(
      onTap: () => context.push(Routes.cardPlan(cardId, plan.id)),
      title: Text(plan.name, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(kind, style: text.bodySmall),
          Text(l10n.cardPlanProgress(paid, total), style: text.bodySmall),
          if (next != null)
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${l10n.cardPlanNext(LocalDates.short(LocalDates.parse(next.dueOn)))} · ',
                  style: text.bodySmall,
                ),
                AmountText(
                  next.totalMinor - next.paidMinor,
                  plan.currencyCode,
                  textAlign: TextAlign.start,
                ),
              ],
            )
          else if (plan.status == LoanStatus.paid)
            Text(l10n.cardPlanDone, style: text.bodySmall),
          if (manual) ...[
            const SizedBox(height: Insets.xs),
            Row(
              children: [
                Icon(Icons.pan_tool_outlined, size: 16, color: colors.warning),
                const SizedBox(width: Insets.xs),
                Expanded(
                  child: Text(
                    l10n.cardPlanManualNotice,
                    style: text.bodySmall?.copyWith(color: colors.warning),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          AmountText(leftMinor, plan.currencyCode),
          Text(l10n.cardPlanLeft, style: text.bodySmall),
        ],
      ),
    );
  }
}
