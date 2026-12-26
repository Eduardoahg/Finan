import '../../accounts/domain/account.dart';
import '../../backup/domain/csv_safety.dart';
import '../../transactions/domain/transaction_entry.dart';
import 'pending_draft.dart';
import 'pending_item.dart';
import 'read_alert.dart';

/// Turns a read alert into an inbox draft and decides what it lacks.
abstract final class DraftBuilder {
  static PendingDraft build(
    ReadAlert alert, {
    required List<Account> accounts,
    required String todayIso,
  }) {
    final active = accounts.where((a) => !a.isArchived).toList();
    final byLast4 = alert.last4 == null
        ? const <Account>[]
        : active.where((a) => a.last4 == alert.last4).toList();
    final accountId = byLast4.length == 1 ? byLast4.single.id : null;

    String? toAccountId;
    if (alert.kind == AlertKind.withdrawal) {
      final cash = active.where((a) => a.type == AccountType.cash && a.id != accountId).toList();
      if (cash.length == 1) toAccountId = cash.single.id;
    }

    return PendingDraft(
      kind: alert.kind,
      amountMinor: alert.amountMinor,
      currencyCode: alert.currencyCode,
      occurredOn: alert.occurredOn ?? todayIso,
      dateFromAlert: alert.occurredOn != null,
      accountId: accountId,
      toAccountId: toAccountId,
      last4: alert.last4,
      description: sanitizeImportedText(alert.merchant ?? alert.channel ?? ''),
      bankName: alert.bankName,
      confidenceBp: alert.confidenceBp,
      possibleDuplicate: false,
    );
  }

  /// The shop whose history may suggest a category, or null when [alert]
  /// gets none: only an expense with a shop, never a channel name.
  static String? merchantToSuggest(ReadAlert alert) =>
      alert.kind == AlertKind.expense ? alert.merchant : null;

  /// What keeps [draft] from being approved right away, against the
  /// current [accounts]. Empty means ready.
  static List<PendingIssue> issuesOf(
    PendingDraft? draft, {
    required List<Account> accounts,
    required String baseCurrency,
  }) {
    if (draft == null) return const [PendingIssue.damaged];
    if (draft.kind == AlertKind.declined) return const [PendingIssue.declined];

    Account? active(String? id) {
      if (id == null) return null;
      for (final a in accounts) {
        if (a.id == id && !a.isArchived) return a;
      }
      return null;
    }

    final issues = <PendingIssue>[];
    final account = active(draft.accountId);
    if (account == null) issues.add(PendingIssue.missingAccount);
    if (draft.kind == AlertKind.withdrawal && active(draft.toAccountId) == null) {
      issues.add(PendingIssue.missingDestination);
    }
    if (account != null) {
      if (account.currencyCode != draft.currencyCode) {
        issues.add(PendingIssue.currencyMismatch);
      } else if (account.currencyCode != baseCurrency) {
        issues.add(PendingIssue.needsRate);
      }
    }
    if (draft.possibleDuplicate) issues.add(PendingIssue.possibleDuplicate);
    return issues;
  }

  /// The ledger movement [draft] proposes. `accountId` is empty when the
  /// draft has none (the form asks for it).
  static TransactionDraft toTransactionDraft(
    PendingDraft draft, {
    required String pendingId,
    PendingSource source = PendingSource.paste,
  }) {
    final parts = draft.occurredOn.split('-').map(int.parse).toList();
    return TransactionDraft(
      kind: switch (draft.kind) {
        AlertKind.income => TransactionKind.income,
        AlertKind.withdrawal => TransactionKind.transfer,
        AlertKind.expense || AlertKind.declined => TransactionKind.expense,
      },
      accountId: draft.accountId ?? '',
      amountMinor: draft.amountMinor,
      occurredAt: DateTime(parts[0], parts[1], parts[2], 12),
      toAccountId: draft.kind == AlertKind.withdrawal ? draft.toAccountId : null,
      description: draft.description,
      categoryId: draft.kind == AlertKind.expense ? draft.categoryId : null,
      origin: TransactionOrigin.paste,
      externalRef: '${source.name}|$pendingId',
    );
  }
}
