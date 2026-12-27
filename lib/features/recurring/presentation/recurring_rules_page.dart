import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../domain/recurring_rule.dart';
import '../providers.dart';
import 'notices_blocked_card.dart';
import 'recurring_rule_tile.dart';

/// "Más → Recurrencias": rules grouped by kind.
class RecurringRulesPage extends ConsumerWidget {
  const RecurringRulesPage({super.key});

  Future<void> _onAction(
    BuildContext context,
    WidgetRef ref,
    RecurringRule rule,
    RecurringTileAction action,
  ) async {
    final l10n = context.l10n;
    final repo = ref.read(recurringRepositoryProvider);
    final Result<void> result;
    final String done;
    switch (action) {
      case RecurringTileAction.pause:
        result = await repo.pause(rule.id);
        done = l10n.recurringPaused;
      case RecurringTileAction.resume:
        result = await repo.resume(rule.id);
        done = l10n.recurringResumed;
      case RecurringTileAction.delete:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l10n.recurringDeleteTitle),
            content: Text(l10n.recurringDeleteBody(rule.name)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.recurringCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.recurringDelete),
              ),
            ],
          ),
        );
        if (confirmed != true) return;
        result = await repo.delete(rule.id);
        done = l10n.recurringDeleted;
    }
    if (!context.mounted) return;
    switch (result) {
      case Ok():
        showMessage(context, done);
      case Err(:final failure):
        handleFailure(context, failure);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final rules = ref.watch(recurringRulesProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.recurringTitle),
        actions: [
          IconButton(
            tooltip: l10n.upcomingTitle,
            icon: const Icon(Icons.event_outlined),
            onPressed: () => context.push(Routes.upcoming),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        // Other shell branches also keep a FAB alive; avoid Hero tag clashes.
        heroTag: 'recurring-add',
        onPressed: () => context.push(Routes.newRecurring),
        icon: const Icon(Icons.add),
        label: Text(l10n.recurringAddAction),
      ),
      body: rules.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(child: Text(l10n.recurringLoadError)),
        data: (list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.event_repeat_outlined,
              title: l10n.recurringEmptyTitle,
              message: l10n.recurringEmptyMessage,
              actionLabel: l10n.recurringEmptyAction,
              onAction: () => context.push(Routes.newRecurring),
            );
          }
          final groups = [
            (l10n.recurringGroupExpense, TransactionKind.expense),
            (l10n.recurringGroupIncome, TransactionKind.income),
            (l10n.recurringGroupTransfer, TransactionKind.transfer),
          ];
          return ListView(
            padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.sm, Insets.lg, 96),
            children: [
              ConstrainedContent(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const NoticesBlockedCard(),
                    for (final (label, kind) in groups)
                      ..._group(context, ref, label, [
                        for (final r in list)
                          if (r.kind == kind) r,
                      ]),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _group(
    BuildContext context,
    WidgetRef ref,
    String label,
    List<RecurringRule> rules,
  ) {
    if (rules.isEmpty) return const [];
    return [
      SectionLabel(label),
      Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < rules.length; i++) ...[
              if (i > 0) const Divider(indent: 72),
              RecurringRuleTile(
                rule: rules[i],
                onTap: () => context.push(Routes.editRecurring(rules[i].id)),
                onAction: (a) => _onAction(context, ref, rules[i], a),
              ),
            ],
          ],
        ),
      ),
    ];
  }
}
