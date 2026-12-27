import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/optional_time_field.dart';
import '../../../l10n/l10n.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../domain/recurring_rule.dart';
import 'schedule_label.dart';

enum RecurringTileAction { pause, resume, delete }

/// One row of the rules list: amount, schedule, next due date, mode chip
/// and the pause/resume/delete menu.
class RecurringRuleTile extends StatelessWidget {
  const RecurringRuleTile({
    super.key,
    required this.rule,
    required this.onTap,
    required this.onAction,
  });

  final RecurringRule rule;
  final VoidCallback onTap;
  final ValueChanged<RecurringTileAction> onAction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final (IconData icon, Color tint, AmountTone tone) = switch (rule.kind) {
      TransactionKind.income => (Icons.south_west, colors.income, AmountTone.income),
      TransactionKind.transfer => (Icons.swap_horiz, colors.transfer, AmountTone.transfer),
      _ => (Icons.north_east, colors.expense, AmountTone.expense),
    };
    final next = rule.nextDueOn;
    final minute = rule.noticeMinute;
    final String nextText;
    if (next == null) {
      nextText = l10n.recurringNoNextDue;
    } else {
      final date = LocalDates.short(LocalDates.parse(next));
      nextText = minute == null
          ? l10n.recurringNextDue(date)
          : l10n.recurringNextDueWithNotice(date, OptionalTimeField.format(context, minute));
    }

    return ListTile(
      leading: TokenAvatar(icon: icon, color: tint),
      title: Text(rule.name, overflow: TextOverflow.ellipsis),
      isThreeLine: true,
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScheduleLabel(rule.schedule),
          Text(nextText, style: text.bodySmall),
          const SizedBox(height: Insets.xs),
          Wrap(
            spacing: Insets.xs,
            children: [
              _Chip(
                label: rule.mode == RecurringMode.autoPost
                    ? l10n.recurringModeAuto
                    : l10n.recurringModeAsk,
                icon: rule.mode == RecurringMode.autoPost
                    ? Icons.bolt_outlined
                    : Icons.touch_app_outlined,
              ),
              if (rule.status == RecurringStatus.paused)
                _Chip(label: l10n.recurringStatusPaused, icon: Icons.pause_circle_outline),
              if (rule.status == RecurringStatus.ended)
                _Chip(label: l10n.recurringStatusEnded, icon: Icons.check_circle_outline),
            ],
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AmountText(
            rule.kind == TransactionKind.expense ? -rule.amountMinor : rule.amountMinor,
            rule.currencyCode,
            tone: tone,
          ),
          PopupMenuButton<RecurringTileAction>(
            tooltip: l10n.recurringMenuTooltip(rule.name),
            onSelected: onAction,
            itemBuilder: (context) => [
              if (rule.status == RecurringStatus.active)
                PopupMenuItem(value: RecurringTileAction.pause, child: Text(l10n.recurringPause)),
              if (rule.status == RecurringStatus.paused)
                PopupMenuItem(value: RecurringTileAction.resume, child: Text(l10n.recurringResume)),
              PopupMenuItem(value: RecurringTileAction.delete, child: Text(l10n.recurringDelete)),
            ],
          ),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(icon, size: 14),
    label: Text(label),
    visualDensity: VisualDensity.compact,
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    padding: EdgeInsets.zero,
  );
}
