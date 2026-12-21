import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../l10n/l10n.dart';
import '../domain/pending_item.dart';
import '../domain/read_alert.dart';

/// One review-inbox item: what was read, its state and its actions.
class PendingItemTile extends StatelessWidget {
  const PendingItemTile({
    super.key,
    required this.item,
    required this.accountName,
    required this.onApprove,
    required this.onEdit,
    required this.onDiscard,
  });

  final PendingItem item;

  /// Name of the matched account, or null when there is none.
  final String? accountName;
  final VoidCallback onApprove;
  final VoidCallback onEdit;
  final VoidCallback onDiscard;

  /// Approvable without editing: ready, or only flagged as a possible
  /// duplicate (the user decides).
  bool get canApprove => item.issues.every((i) => i == PendingIssue.possibleDuplicate);

  bool get _closedForEdit => item.draft == null || item.issues.contains(PendingIssue.declined);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
      state,
    ].join(' · ');

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.only(bottom: Insets.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: Icon(icon),
              title: Text(
                draft == null || draft.description.isEmpty
                    ? l10n.inboxNoDescription
                    : draft.description,
              ),
              subtitle: Text(details, style: TextStyle(color: stateColor)),
              trailing: draft == null
                  ? null
                  : AmountText(draft.amountMinor, draft.currencyCode, tone: tone),
            ),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: Insets.xs,
              children: [
                if (!_closedForEdit && canApprove)
                  TextButton(onPressed: onApprove, child: Text(l10n.inboxApprove)),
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
