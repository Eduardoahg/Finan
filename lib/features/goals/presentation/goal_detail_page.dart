import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/counting_amount.dart';
import '../../../core/widgets/growing.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/providers.dart';
import '../../savings/presentation/savings_labels.dart';
import '../domain/goal.dart';
import '../providers.dart';
import 'goal_backing_notice.dart';
import 'goal_labels.dart';
import 'goal_money_sheet.dart';
import 'goal_pace_card.dart';
import 'goal_status_chip.dart';

enum _Menu { archive, delete }

/// Goal detail: summary, money actions, pace and history. [embedded] is the
/// right pane of the wide layout (no back button; [onClosed] after delete).
class GoalDetailPage extends ConsumerWidget {
  const GoalDetailPage({super.key, required this.goalId, this.embedded = false, this.onClosed});

  final String goalId;
  final bool embedded;
  final VoidCallback? onClosed;

  Future<void> _onMenu(BuildContext context, WidgetRef ref, Goal goal, _Menu action) async {
    final l10n = context.l10n;
    final repo = ref.read(goalRepositoryProvider);
    switch (action) {
      case _Menu.archive:
        final archived = goal.status != GoalStatus.archived;
        final result = await repo.setArchived(goal.id, archived: archived);
        if (!context.mounted) return;
        switch (result) {
          case Ok():
            showMessage(context, archived ? l10n.goalArchivedMessage : l10n.goalUnarchivedMessage);
          case Err(:final failure):
            handleFailure(context, failure);
        }
      case _Menu.delete:
        await _delete(context, ref, goal);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Goal goal) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.goalDeleteTitle),
        content: Text(l10n.goalDeleteBody(goal.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.goalDialogCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.finanColors.error,
              foregroundColor: context.finanColors.surface,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.goalDeleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final result = await ref.read(goalRepositoryProvider).delete(goal.id);
    if (!context.mounted) return;
    switch (result) {
      case Ok():
        if (embedded) {
          onClosed?.call();
          showMessage(context, l10n.goalDeleted);
        } else {
          // Wait for the exit: pages kept alive below would show the
          // snackbar too.
          final messenger = ScaffoldMessenger.of(context);
          final route = ModalRoute.of(context);
          context.pop();
          final Future<void> exited = route?.completed ?? Future<void>.value();
          unawaited(
            exited.then((_) => messenger.showSnackBar(SnackBar(content: Text(l10n.goalDeleted)))),
          );
        }
      case Err(:final failure):
        handleFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final goal = ref.watch(goalProvider(goalId));
    // Null while loading: the pace card and the history wait for it.
    final contributions = ref.watch(goalContributionsProvider(goalId)).value;
    final today = LocalDates.format(ref.watch(clockProvider).now());

    return goal.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (_, _) => Scaffold(body: Center(child: Text(l10n.goalsLoadError))),
      data: (g) {
        if (g == null) {
          return Scaffold(
            appBar: AppBar(automaticallyImplyLeading: !embedded),
            body: Center(child: Text(l10n.goalNotFound)),
          );
        }
        final archived = g.status == GoalStatus.archived;
        return Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: !embedded,
            title: Text(g.name),
            actions: [
              IconButton(
                tooltip: l10n.goalEdit,
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => context.push(Routes.editGoal(g.id)),
              ),
              PopupMenuButton<_Menu>(
                tooltip: l10n.goalMoreActions,
                onSelected: (action) => _onMenu(context, ref, g, action),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: _Menu.archive,
                    child: Text(archived ? l10n.goalUnarchive : l10n.goalArchive),
                  ),
                  PopupMenuItem(value: _Menu.delete, child: Text(l10n.goalDelete)),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(Insets.lg),
            children: [
              ConstrainedContent(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Summary(goal: g, today: today),
                    // An archived goal no longer counts in the assigned
                    // money, so it has nothing to back.
                    if (!archived) ...[
                      GoalBackingNotice(
                        accountId: g.accountId,
                        currencyCode: g.currencyCode,
                        padding: const EdgeInsets.only(top: Insets.md),
                      ),
                      const SizedBox(height: Insets.md),
                      _Actions(goal: g),
                    ],
                    if (contributions == null)
                      const Padding(
                        padding: EdgeInsets.all(Insets.xl),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else ...[
                      const SizedBox(height: Insets.md),
                      GoalPaceCard(goal: g),
                      SectionLabel(l10n.goalHistoryTitle),
                      _History(goal: g, contributions: contributions, canDelete: !archived),
                    ],
                    const SizedBox(height: Insets.xl),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Summary extends ConsumerWidget {
  const _Summary({required this.goal, required this.today});

  final Goal goal;
  final String today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    final text = Theme.of(context).textTheme;
    final g = goal;
    final percent = GoalVisuals.percent(g);
    final account = ref.watch(accountsByIdProvider)[g.accountId];
    final deadline = g.deadline;
    final achievedOn = g.achievedOn;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                TokenAvatar(icon: GoalVisuals.icon(g), color: colors.token(g.colorToken)),
                const SizedBox(width: Insets.md),
                Expanded(
                  child: Text(
                    account == null ? '' : l10n.goalAccount(account.name),
                    style: text.bodySmall,
                  ),
                ),
                GoalStatusChip(goal: g, today: today),
              ],
            ),
            const SizedBox(height: Insets.lg),
            Wrap(
              spacing: Insets.sm,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                CountingAmount(
                  g.progressMinor,
                  g.currencyCode,
                  key: ValueKey(g.id),
                  style: AppTextStyles.amountLarge,
                  textAlign: TextAlign.start,
                ),
                Text(l10n.goalOfTarget, style: text.bodyMedium),
                AmountText(g.targetMinor, g.currencyCode, textAlign: TextAlign.start),
              ],
            ),
            const SizedBox(height: Insets.sm),
            // Percent as text too: the bar is never the only cue.
            GrowingProgressBar(
              percent: percent,
              color: colors.savings,
              backgroundColor: colors.surfaceMuted,
              minHeight: 8,
            ),
            const SizedBox(height: Insets.xs),
            Text(l10n.goalPercent(percent), style: text.bodySmall),
            const SizedBox(height: Insets.sm),
            Text(
              deadline == null
                  ? l10n.goalNoDeadline
                  : l10n.goalDeadline(SavingsFormat.date(deadline)),
              style: text.bodyMedium,
            ),
            if (g.status == GoalStatus.achieved && achievedOn != null)
              Text(l10n.goalAchievedOn(SavingsFormat.date(achievedOn)), style: text.bodyMedium),
            if ((g.notes ?? '').isNotEmpty) ...[
              const SizedBox(height: Insets.sm),
              Text(g.notes!, style: text.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasProgress = goal.progressMinor > 0;
    void open(GoalMoneyAction a) => showGoalMoneySheet(context, goal, a);
    return Wrap(
      spacing: Insets.sm,
      runSpacing: Insets.sm,
      children: [
        FilledButton.icon(
          onPressed: () => open(GoalMoneyAction.deposit),
          icon: const Icon(Icons.add),
          label: Text(l10n.goalActionDeposit),
        ),
        OutlinedButton.icon(
          onPressed: hasProgress ? () => open(GoalMoneyAction.withdraw) : null,
          icon: const Icon(Icons.remove),
          label: Text(l10n.goalActionWithdraw),
        ),
        OutlinedButton.icon(
          onPressed: () => open(GoalMoneyAction.assign),
          icon: const Icon(Icons.move_down),
          label: Text(l10n.goalActionAssign),
        ),
        OutlinedButton.icon(
          onPressed: hasProgress ? () => open(GoalMoneyAction.release) : null,
          icon: const Icon(Icons.move_up),
          label: Text(l10n.goalActionRelease),
        ),
      ],
    );
  }
}

class _History extends ConsumerWidget {
  const _History({required this.goal, required this.contributions, required this.canDelete});

  final Goal goal;
  final List<GoalContribution> contributions;

  /// False on an archived goal: its history is frozen until restored.
  final bool canDelete;

  Future<void> _delete(BuildContext context, WidgetRef ref, GoalContribution c) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.goalContributionDeleteTitle),
        content: Text(l10n.goalContributionDeleteBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.goalDialogCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.goalContributionDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final result = await ref.read(goalRepositoryProvider).deleteContribution(c.id);
    if (!context.mounted) return;
    switch (result) {
      case Ok():
        showMessage(context, l10n.goalContributionDeleted);
      case Err(failure: ValidationFailure(:final fieldErrors))
          when fieldErrors.containsKey('amount'):
        showMessage(context, l10n.goalErrorContributionSpent);
      case Err(:final failure):
        handleFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.finanColors;
    if (contributions.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Insets.lg),
        child: Text(l10n.goalHistoryEmpty, textAlign: TextAlign.center),
      );
    }
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < contributions.length; i++) ...[
            if (i > 0) const Divider(indent: 72),
            ListTile(
              key: ValueKey('goal-contribution-${contributions[i].id}'),
              leading: TokenAvatar(
                icon: contributions[i].amountMinor >= 0 ? Icons.south_west : Icons.north_east,
                color: colors.savings,
              ),
              title: Text(l10n.contributionKindLabel(contributions[i].kind)),
              subtitle: Text(SavingsFormat.date(contributions[i].occurredOn)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AmountText(
                    contributions[i].amountMinor,
                    goal.currencyCode,
                    tone: AmountTone.signed,
                    // Slate: moving money into or out of a goal is neither
                    // income nor expense; the sign carries the direction.
                    color: colors.savings,
                  ),
                  IconButton(
                    tooltip: l10n.goalContributionDelete,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: canDelete ? () => _delete(context, ref, contributions[i]) : null,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
