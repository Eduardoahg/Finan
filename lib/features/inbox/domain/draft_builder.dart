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
    var accountId = byLast4.length == 1 ? byLast4.single.id : null;
    // A withdrawal leaves a bank account: without digits, the only one. Digits
    // that match nothing, or two endings, may be an account Finan does not know.
    if (alert.kind == AlertKind.withdrawal && alert.last4 == null && !alert.mixedLast4) {
      final banks = active
          .where((a) => a.type == AccountType.checking && a.currencyCode == alert.currencyCode)
          .toList();
      if (banks.length == 1 && _maybeSameBank(alert.bankName, banks.single.institution)) {
        accountId = banks.single.id;
      }
    }

    final draft = PendingDraft(
      kind: alert.kind,
      amountMinor: alert.amountMinor,
      currencyCode: alert.currencyCode,
      occurredOn: alert.occurredOn ?? todayIso,
      dateFromAlert: alert.occurredOn != null,
      accountId: accountId,
      last4: alert.last4,
      description: sanitizeImportedText(alert.merchant ?? alert.channel ?? ''),
      bankName: alert.bankName,
      confidenceBp: alert.confidenceBp,
      possibleDuplicate: false,
    );
    return withWallet(draft, accounts);
  }

  /// False only when both names are known and [institution] does not have the
  /// proper name of [bankName] («Popular» in «Banco Popular»).
  static bool _maybeSameBank(String? bankName, String? institution) {
    if (bankName == null || institution == null || institution.trim().isEmpty) return true;
    final proper = bankName.toLowerCase().replaceFirst('banco ', '');
    return institution.toLowerCase().contains(proper);
  }

  /// The account a form starts from when [draft] matched none. A withdrawal
  /// starts only from a bank or savings account in its currency; without one
  /// the person picks it.
  static Account? fallbackSource(PendingDraft draft, List<Account> accounts) {
    final active = accounts.where((a) => !a.isArchived).toList();
    final same = active.where((a) => a.currencyCode == draft.currencyCode).toList();
    if (draft.kind != AlertKind.withdrawal) return same.firstOrNull ?? active.firstOrNull;
    return same.where((a) => a.type == AccountType.checking).firstOrNull ??
        same.where((a) => a.type == AccountType.savings).firstOrNull;
  }

  /// The cash accounts that can receive the withdrawal [draft].
  static List<Account> walletsFor(PendingDraft draft, List<Account> accounts) => [
    for (final a in accounts)
      if (!a.isArchived &&
          a.type == AccountType.cash &&
          a.currencyCode == draft.currencyCode &&
          a.id != draft.accountId)
        a,
  ];

  /// [draft] with the destination that fits the current [accounts]: the only
  /// wallet of its currency, or the main one. Two main ones (chosen on two
  /// devices at once) count as none. Nobody chooses the destination of a
  /// stored draft by hand, so it is worked out again every time. Other kinds
  /// have no destination.
  static PendingDraft withWallet(PendingDraft draft, List<Account> accounts) {
    String? id;
    if (draft.kind == AlertKind.withdrawal) {
      final wallets = walletsFor(draft, accounts);
      final main = wallets.where((a) => a.isMainWallet).toList();
      if (wallets.length == 1) {
        id = wallets.single.id;
      } else if (main.length == 1) {
        id = main.single.id;
      }
    }
    return draft.copyWith(toAccountId: id);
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
