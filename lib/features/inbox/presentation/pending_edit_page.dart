import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/privacy/privacy_mode.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/providers.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../../transactions/presentation/transaction_form_page.dart';
import '../domain/draft_builder.dart';
import '../domain/pending_item.dart';
import '../providers.dart';

/// Edits an inbox item in the regular movement form; saving approves it.
class PendingEditPage extends ConsumerStatefulWidget {
  const PendingEditPage({super.key, required this.item});

  final PendingItem item;

  @override
  ConsumerState<PendingEditPage> createState() => _PendingEditPageState();
}

class _PendingEditPageState extends ConsumerState<PendingEditPage> {
  /// Built once: saving changes balances, and the form must not restart.
  late final TransactionDraft _prefill = _buildPrefill();

  TransactionDraft _buildPrefill() {
    final draft = widget.item.draft;
    if (draft == null) return _unreadablePrefill();
    final prefill = DraftBuilder.toTransactionDraft(draft, pendingId: widget.item.id);
    if (prefill.accountId.isNotEmpty) return prefill;
    // No account matched: start from one in the alert's currency, as the
    // form itself would start from the first account.
    final accounts = ref.read(accountsProvider()).value ?? const [];
    if (accounts.isEmpty) return prefill;
    final same = accounts.where((a) => a.account.currencyCode == draft.currencyCode);
    return prefill.copyWith(accountId: (same.isEmpty ? accounts.first : same.first).account.id);
  }

  /// An unreadable notification: an empty expense dated when it arrived.
  TransactionDraft _unreadablePrefill() {
    final at = widget.item.createdAt.toLocal();
    final accounts = ref.read(accountsProvider()).value ?? const [];
    return TransactionDraft(
      kind: TransactionKind.expense,
      accountId: accounts.isEmpty ? '' : accounts.first.account.id,
      amountMinor: 0,
      occurredAt: DateTime(at.year, at.month, at.day, 12),
      origin: TransactionOrigin.paste,
      externalRef: 'notification|${widget.item.id}',
    );
  }

  @override
  Widget build(BuildContext context) => TransactionFormPage(
    header: widget.item.rawText == null ? null : _RawTextHeader(widget.item.rawText!),
    prefill: _prefill,
    onSubmitDraft: (draft) =>
        ref.read(inboxRepositoryProvider).approve(widget.item.id, edited: draft),
  );
}

class _RawTextHeader extends ConsumerWidget {
  const _RawTextHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final hidden = ref.watch(privacyModeProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.inboxNotifFormHeader, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: Insets.xs),
            Text(hidden ? l10n.inboxNotifHidden : text),
          ],
        ),
      ),
    );
  }
}
