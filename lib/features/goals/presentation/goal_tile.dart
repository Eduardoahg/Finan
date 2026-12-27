import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/growing.dart';
import '../../../l10n/l10n.dart';
import '../../savings/presentation/savings_labels.dart';
import '../domain/goal.dart';
import '../domain/goal_pace.dart';
import 'goal_labels.dart';
import 'goal_status_chip.dart';

/// One goal card row: name, progress bar with % as text, saved / target,
/// deadline, suggested monthly pace and the status chip.
class GoalTile extends StatelessWidget {
  const GoalTile({
    super.key,
    required this.goal,
    required this.today,
    required this.onTap,
    this.selected = false,
  });

  final Goal goal;

  /// Local `YYYY-MM-DD`.
  final String today;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final g = goal;
    final percent = GoalVisuals.percent(g);
    final deadline = g.deadline;
    final suggested = g.status == GoalStatus.active && deadline != null
        ? GoalPace.suggestedMonthly(
            targetMinor: g.targetMinor,
            progressMinor: g.progressMinor,
            today: today,
            deadline: deadline,
          )
        : null;

    return Material(
      color: selected ? colors.surfaceMuted : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TokenAvatar(icon: GoalVisuals.icon(g), color: colors.token(g.colorToken)),
              const SizedBox(width: Insets.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            g.name,
                            style: text.titleSmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        GoalStatusChip(goal: g, today: today),
                      ],
                    ),
                    const SizedBox(height: Insets.sm),
                    // Percent as text too: the bar is never the only cue.
                    GrowingProgressBar(
                      percent: percent,
                      color: colors.savings,
                      backgroundColor: colors.surfaceMuted,
                      minHeight: 6,
                    ),
                    const SizedBox(height: Insets.xs),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Text(l10n.goalPercent(percent), style: text.bodySmall)),
                        Flexible(
                          flex: 2,
                          child: Wrap(
                            alignment: WrapAlignment.end,
                            spacing: Insets.xs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              AmountText(
                                g.progressMinor,
                                g.currencyCode,
                                style: AppTextStyles.amountSmall,
                              ),
                              Text(l10n.goalOfTarget, style: text.bodySmall),
                              AmountText(
                                g.targetMinor,
                                g.currencyCode,
                                style: AppTextStyles.amountSmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: Insets.xs),
                    Text(
                      deadline == null
                          ? l10n.goalNoDeadline
                          : l10n.goalDeadline(SavingsFormat.date(deadline)),
                      style: text.bodySmall,
                    ),
                    if (suggested != null)
                      Wrap(
                        spacing: Insets.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(l10n.goalPaceSuggested, style: text.bodySmall),
                          AmountText(
                            suggested,
                            g.currencyCode,
                            style: AppTextStyles.amountSmall,
                            textAlign: TextAlign.start,
                          ),
                          Text(l10n.goalPacePerMonth, style: text.bodySmall),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
