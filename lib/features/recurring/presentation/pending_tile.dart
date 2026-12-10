import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../domain/pending_occurrence.dart';
import '../domain/recurring_rule.dart';

/// One "Por confirmar" item: name, date, reason (text and icon), amount and
/// the Registrar / Editar / Saltar actions. Actions are disabled, with a
/// hint, while an older occurrence of the same rule is still open.
class PendingTile extends StatelessWidget {
  const PendingTile({
    super.key,
    required this.rule,
    required this.item,
    required this.reasonText,
    required this.enabled,
    required this.onPost,
    required this.onEdit,
    required this.onSkip,
  });

  final RecurringRule rule;
  final PendingOccurrence item;
  final String reasonText;
  final bool enabled;
  final VoidCallback onPost;
  final VoidCallback onEdit;
  final VoidCallback onSkip;

  static IconData reasonIcon(PendingReason reason) => switch (reason) {
    PendingReason.awaitingConfirmation => Icons.touch_app_outlined,
    PendingReason.paused => Icons.pause_circle_outline,
    PendingReason.missingRate || PendingReason.staleRate => Icons.currency_exchange,
    PendingReason.missingToAmount => Icons.swap_horiz,
    PendingReason.accountArchived ||
    PendingReason.accountMissing => Icons.account_balance_wallet_outlined,
    PendingReason.categoryMissing => Icons.category_outlined,
    PendingReason.currencyMismatch || PendingReason.invalid => Icons.info_outline,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final warned = item.noticesSent > 0;
    final tint = warned ? colors.warning : colors.textSecondary;
    final tone = switch (rule.kind) {
      TransactionKind.income => AmountTone.income,
      TransactionKind.transfer => AmountTone.transfer,
      _ => AmountTone.expense,
    };
    final date = LocalDates.short(LocalDates.parse(item.dueOn));

    return Padding(
      padding: const EdgeInsets.all(Insets.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TokenAvatar(icon: reasonIcon(item.reason), color: tint),
              const SizedBox(width: Insets.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rule.name, style: text.titleSmall, overflow: TextOverflow.ellipsis),
                    Text(date, style: text.bodySmall),
                    Text(reasonText, style: text.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: Insets.sm),
              AmountText(rule.amountMinor, rule.currencyCode, tone: tone),
            ],
          ),
          if (warned) ...[
            const SizedBox(height: Insets.sm),
            Row(
              children: [
                Icon(Icons.notifications_active_outlined, size: 18, color: colors.warning),
                const SizedBox(width: Insets.sm),
                Expanded(
                  child: Text(
                    l10n.upcomingNoticeSent(item.noticesSent),
                    style: text.bodySmall?.copyWith(color: colors.warning),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: Insets.md),
          Wrap(
            spacing: Insets.sm,
            runSpacing: Insets.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton(
                onPressed: enabled ? onPost : null,
                child: Text(l10n.upcomingActionPost),
              ),
              OutlinedButton(
                onPressed: enabled ? onEdit : null,
                child: Text(l10n.upcomingActionEdit),
              ),
              TextButton(onPressed: enabled ? onSkip : null, child: Text(l10n.upcomingActionSkip)),
            ],
          ),
          if (!enabled) ...[
            const SizedBox(height: Insets.xs),
            Text(l10n.upcomingResolvePreviousFirst, style: text.bodySmall),
          ],
        ],
      ),
    );
  }
}
