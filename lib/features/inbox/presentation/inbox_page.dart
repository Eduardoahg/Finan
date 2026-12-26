import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/providers.dart';
import '../../categories/domain/category.dart';
import '../../categories/providers.dart';
import '../domain/inbox_repository.dart';
import '../domain/pending_item.dart';
import '../providers.dart';
import 'pending_item_tile.dart';

/// "Pendientes de revisión": drafts read from pasted alerts, waiting for
/// the user to approve, edit or discard them.
class InboxPage extends ConsumerStatefulWidget {
  const InboxPage({super.key});

  @override
  ConsumerState<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends ConsumerState<InboxPage> {
  @override
  void initState() {
    super.initState();
    // Old decided items go away when the inbox opens.
    ref.read(inboxRepositoryProvider).purgeDecided().ignore();
  }

  InboxRepository get _repo => ref.read(inboxRepositoryProvider);

  Future<void> _approve(PendingItem item) async {
    final r = await _repo.approve(item.id);
    if (!mounted) return;
    showMessage(context, r is Ok ? context.l10n.inboxApproved : context.l10n.inboxError);
  }

  Future<void> _approveReady() async {
    final r = await _repo.approveReady();
    if (!mounted) return;
    final l10n = context.l10n;
    switch (r) {
      case Ok(:final value):
        final parts = [
          l10n.inboxApprovedCount(value.approved),
          if (value.failed > 0) l10n.inboxFailedCount(value.failed),
        ];
        showMessage(context, parts.join(' · '));
      case Err():
        showMessage(context, l10n.inboxError);
    }
  }

  Future<void> _discard(PendingItem item) async {
    // Captured now: the SnackBar can outlive this page, and `ref` with it.
    final repo = _repo;
    final r = await repo.reject(item.id);
    if (!mounted) return;
    final l10n = context.l10n;
    if (r is! Ok) return showMessage(context, l10n.inboxError);
    // Discarding an unreadable item wipes its text: nothing to restore.
    if (item.issues.contains(PendingIssue.unreadable)) {
      return showMessage(context, l10n.inboxDiscarded);
    }
    showMessage(
      context,
      l10n.inboxDiscarded,
      action: SnackBarAction(
        label: l10n.inboxUndo,
        onPressed: () => repo.undoReject(item.id).ignore(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = ref.watch(pendingItemsProvider);
    final accounts = {
      for (final a in ref.watch(accountsProvider()).value ?? const <AccountWithBalance>[])
        a.account.id: a.account,
    };

    String? accountName(PendingItem item) {
      final account = accounts[item.draft?.accountId];
      if (account == null) return null;
      return account.last4 == null ? account.name : '${account.name} ••${account.last4}';
    }

    final categories = ref.watch(categoriesByIdProvider);
    String? categoryName(PendingItem item) {
      final category = categories[item.draft?.categoryId];
      return category == null ? null : categoryPath(category, categories);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.inboxTitle),
        actions: [
          if (ref.watch(notificationCaptureProvider).supported)
            IconButton(
              tooltip: l10n.inboxNotifEntry,
              icon: const Icon(Icons.notifications_active_outlined),
              onPressed: () => context.push(Routes.inboxNotifications),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'inbox-paste',
        onPressed: () => context.push(Routes.pasteAlert),
        icon: const Icon(Icons.content_paste),
        label: Text(l10n.inboxPaste),
      ),
      body: switch (items) {
        AsyncData(:final value) when value.isEmpty => EmptyState(
          icon: Icons.inbox_outlined,
          title: l10n.inboxEmptyTitle,
          message: l10n.inboxEmptyMessage,
        ),
        AsyncData(:final value) => ListView(
          padding: const EdgeInsets.fromLTRB(Insets.lg, Insets.sm, Insets.lg, 96),
          children: [
            ConstrainedContent(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (value.any((i) => i.isReady))
                    Padding(
                      padding: const EdgeInsets.only(bottom: Insets.sm),
                      child: FilledButton.tonal(
                        onPressed: _approveReady,
                        child: Text(l10n.inboxApproveReady(value.where((i) => i.isReady).length)),
                      ),
                    ),
                  for (final item in value)
                    PendingItemTile(
                      key: ValueKey(item.id),
                      item: item,
                      accountName: accountName(item),
                      categoryName: categoryName(item),
                      onApprove: () => _approve(item),
                      onEdit: () => context.push(Routes.editPending(item.id), extra: item),
                      onDiscard: () => _discard(item),
                    ),
                ],
              ),
            ),
          ],
        ),
        AsyncError() => Center(child: Text(l10n.inboxError)),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
