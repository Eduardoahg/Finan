import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../domain/card_cycle.dart';
import '../providers.dart';
import 'min_payment_dialog.dart';

/// Days before the payment date from which "A pagar" turns amber.
const _soonDays = 5;

/// Statement cycle of a credit card: "Este ciclo" (spent since the cut,
/// next cut) and "A pagar" (closed statement, payment date, minimum payment
/// and "Pagar tarjeta").
class CardCycleCard extends ConsumerWidget {
  const CardCycleCard({super.key, required this.account});

  final Account account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cycle = ref.watch(cardCycleProvider(account.id));
    // Makes sure the category for statement interest and fees exists.
    ref.watch(cardChargesCategoryProvider);
    final now = ref.watch(clockProvider).now();
    return switch (cycle) {
      AsyncData(value: final view?) => _CycleContent(
        account: account,
        view: view,
        today: DateTime(now.year, now.month, now.day),
      ),
      AsyncData() => Card(
        child: Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: Row(
            children: [
              const Icon(Icons.info_outline),
              const SizedBox(width: Insets.md),
              Expanded(child: Text(context.l10n.cardCycleNoStatementDay)),
            ],
          ),
        ),
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

class _CycleContent extends StatelessWidget {
  const _CycleContent({required this.account, required this.view, required this.today});

  final Account account;
  final CardCycleView view;
  final DateTime today;

  /// Whole days from [today] to [day]; UTC so a DST change never skews it.
  static int _daysUntil(DateTime day, DateTime today) => DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final code = account.currencyCode;
    final dueOn = view.dueOn;
    final owed = view.dueFromStatementMinor > 0;

    // Amber only with an icon and a text: overdue, or due within 5 days.
    (IconData, String)? alert;
    if (owed && dueOn != null) {
      final days = _daysUntil(dueOn, today);
      if (days < 0) {
        alert = (Icons.error_outline, l10n.loanAlertOverdue);
      } else if (days <= _soonDays) {
        alert = (Icons.schedule, l10n.cardDueIn(days));
      }
    }
    final minPayment = view.minPaymentMinor;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.cardCycleTitle, style: text.titleSmall),
            const SizedBox(height: Insets.sm),
            Text(l10n.cardCycleSpent, style: text.labelSmall),
            const SizedBox(height: Insets.xs),
            AmountText(
              view.spentSinceStatementMinor,
              code,
              style: AppTextStyles.amountLarge,
              textAlign: TextAlign.start,
            ),
            const SizedBox(height: Insets.xs),
            Text(
              l10n.cardCycleNextStatement(LocalDates.short(view.nextStatementOn)),
              style: text.bodySmall,
            ),
            const Divider(height: Insets.xl),
            Text(l10n.cardDueTitle, style: text.titleSmall),
            const SizedBox(height: Insets.sm),
            Text(
              l10n.cardDueAmount(LocalDates.short(view.lastStatementOn)),
              style: text.labelSmall,
            ),
            const SizedBox(height: Insets.xs),
            AmountText(
              view.dueFromStatementMinor,
              code,
              style: AppTextStyles.amountLarge,
              textAlign: TextAlign.start,
            ),
            const SizedBox(height: Insets.xs),
            Text(
              dueOn == null ? l10n.cardDueNoPaymentDay : l10n.cardDueDate(LocalDates.short(dueOn)),
              style: text.bodySmall,
            ),
            if (alert case (final icon, final label)) ...[
              const SizedBox(height: Insets.sm),
              Row(
                children: [
                  Icon(icon, size: 18, color: colors.warning),
                  const SizedBox(width: Insets.sm),
                  Expanded(
                    child: Text(label, style: text.bodySmall?.copyWith(color: colors.warning)),
                  ),
                ],
              ),
            ],
            const SizedBox(height: Insets.md),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.cardMinPayment, style: text.labelSmall),
                      const SizedBox(height: Insets.xs),
                      if (minPayment == null)
                        Text(l10n.cardMinPaymentNone, style: text.bodyMedium)
                      else
                        AmountText(minPayment, code, textAlign: TextAlign.start),
                    ],
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey('card-min-payment'),
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => MinPaymentDialog(
                      account: account,
                      statementOn: view.lastStatementOn,
                      currentMinor: minPayment,
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined),
                  label: Text(l10n.cardMinPaymentEdit),
                ),
              ],
            ),
            const SizedBox(height: Insets.md),
            FilledButton.icon(
              key: const ValueKey('card-pay'),
              onPressed: () => context.push(
                Routes.newTransaction(kind: TransactionKind.transfer, toAccountId: account.id),
              ),
              icon: const Icon(Icons.payments_outlined),
              label: Text(l10n.cardPay),
            ),
          ],
        ),
      ),
    );
  }
}
