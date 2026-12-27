import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/privacy/privacy_mode.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../l10n/l10n.dart';
import '../domain/pending_item.dart';
import '../domain/read_alert.dart';

/// One review-inbox item: what was read, its state and its actions.
class PendingItemTile extends ConsumerWidget {
  const PendingItemTile({
    super.key,
    required this.item,
    required this.accountName,
    required this.categoryName,
    required this.onApprove,
    required this.onEdit,
    required this.onDiscard,
    this.destinationName,
    this.walletAction,
  });

  final PendingItem item;

  /// Name of the matched account, or null when there is none.
  final String? accountName;

  /// Name of the suggested category, or null when there is none.
  final String? categoryName;
  final VoidCallback onApprove;
  final VoidCallback onEdit;
  final VoidCallback onDiscard;

  /// Name of the account a withdrawal goes to, or null when there is none.
  final String? destinationName;

  /// Creates or chooses the missing wallet of a withdrawal.
  final ({String label, VoidCallback onPressed})? walletAction;

  /// Approvable without editing: ready, or only flagged as a possible
  /// duplicate (the user decides).
  bool get canApprove => item.issues.every((i) => i == PendingIssue.possibleDuplicate);

  /// Width a tile needs, at the normal text size, to hold the amount beside
  /// the texts.
  static const _sideAmountMinWidth = 300.0;

  /// Keeps the reading order (title, details, category, amount) wherever the
  /// layout puts each of them.
  static Widget _spokenAt(double order, Widget child) =>
      Semantics(container: true, sortKey: OrdinalSortKey(order), child: child);

  bool get _closedForEdit => item.draft == null || item.issues.contains(PendingIssue.declined);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (item.issues.contains(PendingIssue.unreadable)) return _unreadableCard(context, ref);
    final colors = context.finanColors;
    final draft = item.draft;
    final state = item.issues.isEmpty ? l10n.inboxReady : _issueLabel(context, item.issues.first);
    final stateColor = item.issues.isEmpty ? colors.income : colors.warning;

    final (IconData icon, AmountTone tone) = switch (draft?.kind) {
      AlertKind.income => (Icons.south_west, AmountTone.income),
      AlertKind.withdrawal => (Icons.swap_horiz, AmountTone.transfer),
      AlertKind.declined => (Icons.block, AmountTone.neutral),
      AlertKind.expense => (Icons.north_east, AmountTone.expense),
      null => (Icons.report_problem_outlined, AmountTone.neutral),
    };

    final details = [
      if (draft != null) _localDate(draft.occurredOn),
      ?accountName,
      if (destinationName != null) l10n.inboxDestination(destinationName!),
      state,
    ].join(' · ');

    final amount = draft == null
        ? null
        : _spokenAt(3, AmountText(draft.amountMinor, draft.currencyCode, tone: tone));
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.only(bottom: Insets.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                // An amount at the side of a narrow tile, or next to large
                // text, leaves the texts a column of a few letters.
                final stackAmount = constraints.maxWidth < _sideAmountMinWidth * textScale;
                return ListTile(
                  contentPadding: const EdgeInsetsDirectional.only(
                    start: Insets.lg,
                    end: Insets.xl,
                  ),
                  minLeadingWidth: Insets.xl,
                  horizontalTitleGap: Insets.lg,
                  leading: Icon(icon),
                  title: _spokenAt(
                    0,
                    Text(
                      draft == null || draft.description.isEmpty
                          ? l10n.inboxNoDescription
                          : draft.description,
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (stackAmount) ?amount,
                      _spokenAt(1, Text(details, style: TextStyle(color: stateColor))),
                    ],
                  ),
                  trailing: stackAmount ? null : amount,
                );
              },
            ),
            // Below the tile, so it has the width the amount takes above.
            if (categoryName != null)
              Padding(
                // Lined up with the texts of the tile.
                padding: const EdgeInsetsDirectional.only(
                  start: Insets.lg + Insets.xl + Insets.lg,
                  end: Insets.xl,
                  bottom: Insets.xs,
                ),
                child: _spokenAt(
                  2,
                  Text(
                    l10n.inboxSuggestedCategory(categoryName!),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: Insets.xs,
              children: [
                if (!_closedForEdit && canApprove)
                  TextButton(onPressed: onApprove, child: Text(l10n.inboxApprove)),
                if (!_closedForEdit && walletAction != null)
                  TextButton(onPressed: walletAction!.onPressed, child: Text(walletAction!.label)),
                if (!_closedForEdit) TextButton(onPressed: onEdit, child: Text(l10n.inboxEdit)),
                TextButton(onPressed: onDiscard, child: Text(l10n.inboxDiscard)),
                const SizedBox(width: Insets.sm),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// A notification that could not be parsed: its text, to fill by hand or
  /// discard (there is no undo: discarding wipes the text).
  Widget _unreadableCard(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final hidden = ref.watch(privacyModeProvider);
    final at = item.createdAt;
    String two(int n) => n.toString().padLeft(2, '0');
    final when = '${two(at.day)}/${two(at.month)}/${at.year} ${two(at.hour)}:${two(at.minute)}';
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.only(bottom: Insets.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: Text(
                (item.sourceLabel ?? '').trim().isEmpty
                    ? l10n.inboxNotifUnreadableNoSource
                    : l10n.inboxNotifUnreadable(item.sourceLabel!),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(when),
                  Text(
                    hidden ? l10n.inboxNotifHidden : item.rawText ?? '',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              isThreeLine: true,
            ),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: Insets.xs,
              children: [
                TextButton(onPressed: onEdit, child: Text(l10n.inboxNotifFillByHand)),
                TextButton(onPressed: onDiscard, child: Text(l10n.inboxDiscard)),
                const SizedBox(width: Insets.sm),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _localDate(String iso) {
    final p = iso.split('-');
    return '${p[2]}/${p[1]}/${p[0]}';
  }

  static String _issueLabel(BuildContext context, PendingIssue issue) {
    final l10n = context.l10n;
    return switch (issue) {
      PendingIssue.missingAccount => l10n.inboxMissingAccount,
      PendingIssue.missingDestination => l10n.inboxMissingDestination,
      PendingIssue.needsRate => l10n.inboxNeedsRate,
      PendingIssue.currencyMismatch => l10n.inboxCurrencyMismatch,
      PendingIssue.possibleDuplicate => l10n.inboxPossibleDuplicate,
      PendingIssue.declined => l10n.inboxDeclined,
      PendingIssue.damaged => l10n.inboxDamaged,
      PendingIssue.unreadable => l10n.inboxUnreadable,
    };
  }
}
