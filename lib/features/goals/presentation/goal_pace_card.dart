import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../l10n/l10n.dart';
import '../../savings/presentation/savings_labels.dart';
import '../domain/goal.dart';
import '../providers.dart';

/// Pace of an active goal: suggested monthly amount (with deadline), "a este
/// ritmo llegas el …" (without), the past-deadline notice and, when the
/// account earns interest, "con intereses estimados llegas el …".
class GoalPaceCard extends ConsumerWidget {
  const GoalPaceCard({super.key, required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (goal.status != GoalStatus.active) return const SizedBox.shrink();
    final pace = ref.watch(goalPaceProvider(goal.id));
    if (pace == null) return const SizedBox.shrink();
    final withInterest = pace.withInterest;

    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final code = goal.currencyCode;

    Widget amountLine(String before, int minor, {String? after}) => Padding(
      padding: const EdgeInsets.only(top: Insets.sm),
      child: Wrap(
        spacing: Insets.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(before, style: text.bodyMedium),
          AmountText(minor, code, style: AppTextStyles.amountSmall, textAlign: TextAlign.start),
          if (after != null) Text(after, style: text.bodyMedium),
        ],
      ),
    );
    Widget line(String value, {IconData? icon, Color? color}) => Padding(
      padding: const EdgeInsets.only(top: Insets.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: color),
            const SizedBox(width: Insets.sm),
          ],
          Expanded(child: Text(value, style: text.bodyMedium)),
        ],
      ),
    );

    final deadline = goal.deadline;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.speed_outlined, color: colors.savings),
                const SizedBox(width: Insets.sm),
                Expanded(child: Text(l10n.goalPaceTitle, style: text.titleMedium)),
              ],
            ),
            if (pace.pastDeadline && deadline != null)
              line(
                l10n.goalPacePastDeadline(SavingsFormat.date(deadline)),
                icon: Icons.event_busy_outlined,
                color: colors.warning,
              ),
            if (pace.suggested case final s?)
              amountLine(l10n.goalPaceSuggested, s, after: l10n.goalPacePerMonth),
            if (pace.behindExpected case final e?) amountLine(l10n.goalPaceExpected, e),
            if (pace.average case final avg?) ...[
              amountLine(l10n.goalPaceAverage, avg, after: l10n.goalPacePerMonth),
              line(
                pace.reachDate == null
                    ? l10n.goalPaceAtThisRateNever
                    : l10n.goalPaceAtThisRate(SavingsFormat.date(pace.reachDate!)),
              ),
            ],
            if (pace.noData) line(l10n.goalPaceNoData),
            if (withInterest != null)
              line(
                withInterest.date == null
                    ? l10n.goalPaceWithInterestNever
                    : l10n.goalPaceWithInterest(SavingsFormat.date(withInterest.date!)),
                icon: Icons.trending_up,
                color: colors.savings,
              ),
          ],
        ),
      ),
    );
  }
}
