import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../domain/pending_occurrence.dart';
import '../domain/percent_format.dart';
import '../domain/price_change_detector.dart';
import '../domain/recurring_rule.dart';
import '../providers.dart';
import '../upcoming_providers.dart';
import 'notice_texts_l10n.dart';
import 'pending_tile.dart';

/// "Por confirmar": open occurrences of `ask`, blocked and paused rules.
/// Each rule resolves in chronological order, so only its oldest item has
/// enabled actions.
class PendingSection extends ConsumerWidget {
  const PendingSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final pending = ref.watch(pendingOccurrencesProvider).value ?? const [];
    final rules = {
      for (final r in ref.watch(recurringRulesProvider).value ?? const <RecurringRule>[]) r.id: r,
    };
    final base = ref.watch(upcomingBaseCurrencyProvider) ?? '';
    final items = [
      for (final p in pending)
        if (rules.containsKey(p.ruleId)) p,
    ]..sort((a, b) => a.dueOn.compareTo(b.dueOn));
    if (items.isEmpty) return const SizedBox.shrink();

    final texts = L10nNoticeTexts(l10n);
    final seen = <String>{};
    final enabled = [for (final item in items) seen.add(item.ruleId)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(l10n.upcomingPendingTitle),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const Divider(),
                _tile(context, ref, texts, base, rules[items[i].ruleId]!, items[i], enabled[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _tile(
    BuildContext context,
    WidgetRef ref,
    L10nNoticeTexts texts,
    String base,
    RecurringRule rule,
    PendingOccurrence item,
    bool enabled,
  ) {
    final reason = texts.reason(item.reason, from: rule.currencyCode, to: base);
    return PendingTile(
      rule: rule,
      item: item,
      reasonText: reason.isEmpty ? reason : '${reason[0].toUpperCase()}${reason.substring(1)}',
      enabled: enabled,
      onPost: () => _resolve(context, ref, item, post: true),
      onEdit: () => _edit(context, ref, rule, item),
      onSkip: () => _resolve(context, ref, item, post: false),
    );
  }

  Future<void> _resolve(
    BuildContext context,
    WidgetRef ref,
    PendingOccurrence item, {
    required bool post,
  }) async {
    final l10n = context.l10n;
    final repo = ref.read(recurringRepositoryProvider);
    final Result<Object?> result = post
        ? await repo.post(item.ruleId, item.dueOn)
        : await repo.skip(item.ruleId, item.dueOn);
    if (!context.mounted) return;
    _report(context, result, post ? l10n.upcomingPosted : l10n.upcomingSkipped);
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    RecurringRule rule,
    PendingOccurrence item,
  ) async {
    final saved = await context.push<TransactionDraft>(Routes.editOccurrence(rule.id, item.dueOn));
    if (saved == null || !context.mounted) return;
    _offerRuleUpdate(context, ref, rule, saved);
  }

  /// After an edited post whose amount differs from the rule's, offers to
  /// carry the new amount into the rule.
  void _offerRuleUpdate(
    BuildContext context,
    WidgetRef ref,
    RecurringRule rule,
    TransactionDraft posted,
  ) {
    if (posted.accountId != rule.accountId || posted.kind != rule.kind) return;
    final bp = PriceChangeDetector.changeBp(
      ruleAmountMinor: rule.amountMinor,
      lastPostedMinor: posted.amountMinor,
    );
    if (bp == null) return;
    final l10n = context.l10n;
    final percent = formatBpPercent(bp);
    final change = bp > 0 ? l10n.upcomingPriceUp(percent) : l10n.upcomingPriceDown(percent);
    final repo = ref.read(recurringRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(bp > 0 ? Icons.trending_up : Icons.trending_down, size: 20),
              const SizedBox(width: Insets.sm),
              Expanded(child: Text(l10n.upcomingPriceChanged(rule.name, change))),
            ],
          ),
          duration: const Duration(seconds: 10),
          action: SnackBarAction(
            label: l10n.upcomingUpdateRuleAmount,
            onPressed: () async {
              final result = await repo.save(
                RecurringRuleDraft(
                  id: rule.id,
                  name: rule.name,
                  kind: rule.kind,
                  accountId: rule.accountId,
                  toAccountId: rule.toAccountId,
                  amountMinor: posted.amountMinor,
                  toAmountMinor: posted.toAmountMinor ?? rule.toAmountMinor,
                  categoryId: rule.categoryId,
                  incomeSourceId: rule.incomeSourceId,
                  counterpartyName: rule.counterpartyName,
                  paymentMethod: rule.paymentMethod,
                  description: rule.description,
                  note: rule.note,
                  schedule: rule.schedule,
                  mode: rule.mode,
                ),
              );
              if (!context.mounted) return;
              _report(context, result, l10n.upcomingRuleUpdated);
            },
          ),
        ),
      );
  }

  /// Shows [done], or the `dueOn` error (out-of-order) / failure message.
  void _report(BuildContext context, Result<Object?> result, String done) {
    switch (result) {
      case Ok():
        showMessage(context, done);
      case Err(:final failure):
        final text = switch (failure) {
          ValidationFailure(:final fieldErrors) when fieldErrors['dueOn'] != null =>
            fieldErrors['dueOn']!,
          _ => failure.message,
        };
        showMessage(context, text);
    }
  }
}
