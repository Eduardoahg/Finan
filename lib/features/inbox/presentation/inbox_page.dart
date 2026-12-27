import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router.dart';
import '../../../core/result/result.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/amount_text.dart';
import '../../../core/widgets/common.dart';
import '../../../l10n/l10n.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/providers.dart';
import '../../categories/domain/category.dart';
import '../../categories/providers.dart';
import '../domain/draft_builder.dart';
import '../domain/inbox_repository.dart';
import '../domain/pending_draft.dart';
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

  bool _creatingWallet = false;

  /// Creates the cash account the withdrawal [draft] needs. The withdrawal
  /// still waits for approval.
  Future<void> _createWallet(PendingDraft draft) async {
    if (_creatingWallet) return;
    _creatingWallet = true;
    final l10n = context.l10n;
    final repo = ref.read(accountRepositoryProvider);
    // Read now: a second tap may arrive before the item shows the new wallet.
    final existing = [
      for (final a in await repo.watchAccounts(includeArchived: true).first) a.account,
    ];
    if (!mounted || DraftBuilder.walletsFor(draft, existing).isNotEmpty) {
      _creatingWallet = false;
      return;
    }
    final taken = existing.any((a) => a.name == l10n.inboxWalletName);
    final now = ref.read(clockProvider).now();
    final today = DateTime(now.year, now.month, now.day);
    final withdrawn = LocalDates.parse(draft.occurredOn);
    final r = await repo.save(
      Account(
        id: '',
        name: taken ? '${l10n.inboxWalletName} ${draft.currencyCode}' : l10n.inboxWalletName,
        type: AccountType.cash,
        currencyCode: draft.currencyCode,
        openingBalanceMinor: 0,
        openingDate: withdrawn.isBefore(today) ? withdrawn : today,
      ),
    );
    _creatingWallet = false;
    if (!mounted) return;
    if (r is! Ok) return showMessage(context, l10n.inboxError);
    // A dialog, not a message at the bottom: the starting cash matters, and it
    // takes a second tap that would land on «Aprobar» once the item is ready.
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(l10n.inboxWalletCreatedTitle),
        content: Text(l10n.inboxWalletCreated),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.inboxWalletCreatedOk),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseWallet(List<AccountWithBalance> wallets) async {
    final l10n = context.l10n;
    final id = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.inboxChooseWalletTitle),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Insets.xl, 0, Insets.xl, Insets.sm),
            child: Text(l10n.inboxChooseWalletBody),
          ),
          for (final a in wallets)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, a.account.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Insets.sm),
                // The balance tells apart two wallets with the same name.
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: Insets.lg,
                  children: [
                    Text(a.account.name),
                    AmountText(a.balanceMinor, a.account.currencyCode),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    if (id == null || !mounted) return;
    final r = await ref.read(accountRepositoryProvider).setMainWallet(id, main: true);
    if (!mounted || r is Ok) return;
    showMessage(context, l10n.inboxError);
  }

  /// What fixes a withdrawal with no destination: a new wallet, or choosing
  /// the main one.
  ({String label, VoidCallback onPressed})? _walletAction(
    PendingItem item,
    List<AccountWithBalance> accounts,
  ) {
    final draft = item.draft;
    if (draft == null || !item.issues.contains(PendingIssue.missingDestination)) return null;
    final ids = {
      for (final a in DraftBuilder.walletsFor(draft, [for (final a in accounts) a.account])) a.id,
    };
    final wallets = accounts.where((a) => ids.contains(a.account.id)).toList();
    return wallets.isEmpty
        ? (label: context.l10n.inboxCreateWallet, onPressed: () => _createWallet(draft))
        : (label: context.l10n.inboxChooseWallet, onPressed: () => _chooseWallet(wallets));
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
    final accountList = ref.watch(accountsProvider()).value;
    final accounts = {
      for (final a in accountList ?? const <AccountWithBalance>[]) a.account.id: a.account,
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
                      destinationName: accounts[item.draft?.toAccountId]?.name,
                      walletAction: accountList == null ? null : _walletAction(item, accountList),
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
