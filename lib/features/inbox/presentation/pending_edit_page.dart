import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/privacy/privacy_mode.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/domain/account_order.dart';
import '../../accounts/providers.dart';
import '../../transactions/domain/transaction_entry.dart';
import '../../transactions/presentation/transaction_form_page.dart';
import '../../transactions/providers.dart';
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

  /// The accounts a movement can start on, the last used first.
  List<Account> get _accounts => [
    for (final a in ref.read(accountsProvider()).value ?? const <AccountWithBalance>[]) a.account,
  ].byRecentUse(ref.read(recentAccountIdsProvider).value ?? const []);

  TransactionDraft _buildPrefill() {
    final draft = widget.item.draft;
    if (draft == null) return _unreadablePrefill();
    final prefill = DraftBuilder.toTransactionDraft(draft, pendingId: widget.item.id);
    if (prefill.accountId.isNotEmpty) return prefill;
    // No account matched: start from one in the alert's currency, as the
    // form itself would start from the last account used.
    final source = DraftBuilder.fallbackSource(draft, _accounts);
    return source == null ? prefill : prefill.copyWith(accountId: source.id);
  }

  /// An unreadable notification: an empty expense dated when it arrived.
  TransactionDraft _unreadablePrefill() {
    final at = widget.item.createdAt.toLocal();
    return TransactionDraft(
      kind: TransactionKind.expense,
      accountId: _accounts.firstOrNull?.id ?? '',
      amountMinor: 0,
      occurredAt: DateTime(at.year, at.month, at.day, 12),
      origin: TransactionOrigin.paste,
      externalRef: 'notification|${widget.item.id}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final recent = ref.watch(recentAccountIdsProvider);
    final ready = ref.watch(accountsProvider()).hasValue && (recent.hasValue || recent.hasError);
    if (!ready) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return TransactionFormPage(
      header: widget.item.rawText == null ? null : _RawTextHeader(widget.item.rawText!),
      prefill: _prefill,
      onSubmitDraft: (draft) =>
          ref.read(inboxRepositoryProvider).approve(widget.item.id, edited: draft),
    );
  }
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
