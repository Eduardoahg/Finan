import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
    final draft = widget.item.draft!;
    final prefill = DraftBuilder.toTransactionDraft(draft, pendingId: widget.item.id);
    if (prefill.accountId.isNotEmpty) return prefill;
    // No account matched: start from one in the alert's currency, as the
    // form itself would start from the first account.
    final accounts = ref.read(accountsProvider()).value ?? const [];
    if (accounts.isEmpty) return prefill;
    final same = accounts.where((a) => a.account.currencyCode == draft.currencyCode);
    return prefill.copyWith(accountId: (same.isEmpty ? accounts.first : same.first).account.id);
  }

  @override
  Widget build(BuildContext context) => TransactionFormPage(
    prefill: _prefill,
    onSubmitDraft: (draft) =>
        ref.read(inboxRepositoryProvider).approve(widget.item.id, edited: draft),
  );
}
