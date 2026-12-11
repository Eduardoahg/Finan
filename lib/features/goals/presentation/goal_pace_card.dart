import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../l10n/l10n.dart';
import '../../savings/domain/interest_engine.dart';
import '../../savings/domain/rate_schedule.dart';
import '../../savings/presentation/savings_labels.dart';
import '../../savings/providers.dart';
import '../domain/goal.dart';
import '../domain/goal_pace.dart';

/// Pace of an active goal: suggested monthly amount (with deadline), "a este
/// ritmo llegas el …" (without), the past-deadline notice and, when the
/// account earns interest, "con intereses estimados llegas el …".
class GoalPaceCard extends ConsumerWidget {
  const GoalPaceCard({
    super.key,
    required this.goal,
    required this.contributions,
    required this.today,
  });

  final Goal goal;
  final List<GoalContribution> contributions;

  /// Local `YYYY-MM-DD`.
  final String today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (goal.status != GoalStatus.active) return const SizedBox.shrink();
    final profile = ref.watch(savingsProfileProvider(goal.accountId)).value;
    final rates = ref.watch(savingsRatesProvider(goal.accountId)).value;
    final pace = _Pace.of(goal, contributions, today);
    final rateBp = rates == null ? 0 : RateSchedule(rates).rateOn(today);
    // Interest alone can still move a goal that already holds money.
    final canGrow = pace.monthlyForInterest > 0 || goal.progressMinor > 0;
    final withInterest = profile == null || rateBp <= 0 || !canGrow
        ? null
        : (
            date: GoalPace.reachDateWithInterest(
              progressMinor: goal.progressMinor,
              targetMinor: goal.targetMinor,
              monthlyMinor: pace.monthlyForInterest,
              today: today,
              rateBp: rateBp,
              terms: InterestTerms.of(profile),
            ),
          );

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

/// What the pace card shows, computed outside `build`.
final class _Pace {
  const _Pace({
    required this.pastDeadline,
    this.suggested,
    this.behindExpected,
    this.average,
    this.reachDate,
    this.noData = false,
    required this.monthlyForInterest,
  });

  factory _Pace.of(Goal g, List<GoalContribution> contributions, String today) {
    final deadline = g.deadline;
    if (deadline != null && !GoalPace.isPastDeadline(g, today)) {
      final suggested = GoalPace.suggestedMonthly(
        targetMinor: g.targetMinor,
        progressMinor: g.progressMinor,
        today: today,
        deadline: deadline,
      );
      return _Pace(
        pastDeadline: false,
        suggested: suggested,
        behindExpected: GoalPace.isBehind(g, today) ? GoalPace.expectedByToday(g, today) : null,
        monthlyForInterest: suggested ?? 0,
      );
    }
    final average = GoalPace.averageMonthly(contributions, today);
    final past = deadline != null;
    if (average <= 0) {
      return _Pace(pastDeadline: past, noData: !past, monthlyForInterest: 0);
    }
    return _Pace(
      pastDeadline: past,
      average: average,
      reachDate: GoalPace.reachDate(
        remainingMinor: g.targetMinor - g.progressMinor,
        monthlyMinor: average,
        today: today,
      ),
      monthlyForInterest: average,
    );
  }

  final bool pastDeadline;
  final int? suggested;

  /// Expected progress by today, only when the goal is behind.
  final int? behindExpected;

  /// Net monthly average of the last 3 months (no or past deadline), > 0.
  final int? average;
  final String? reachDate;

  /// No deadline and no positive average: nothing to project yet.
  final bool noData;

  /// Monthly contribution for the interest simulation.
  final int monthlyForInterest;
}
