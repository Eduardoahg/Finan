import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/inbox/domain/draft_builder.dart';
import 'package:finan_app/features/inbox/domain/pending_draft.dart';
import 'package:finan_app/features/inbox/domain/pending_item.dart';
import 'package:finan_app/features/inbox/domain/read_alert.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

Account _acc(
  String id,
  AccountType type, {
  String? last4,
  String currency = 'DOP',
  bool archived = false,
  bool main = false,
  String? institution,
}) => Account(
  id: id,
  name: id,
  type: type,
  currencyCode: currency,
  openingBalanceMinor: 0,
  openingDate: DateTime(2026),
  last4: last4,
  isArchived: archived,
  institution: institution,
  sortOrder: main ? Account.mainWalletSortOrder : 0,
);

const _alert = ReadAlert(
  kind: AlertKind.expense,
  amountMinor: 64998,
  currencyCode: 'DOP',
  occurredOn: '2026-12-19',
  last4: '1111',
  merchant: 'HELADOS DEMO',
  confidenceBp: 9500,
);

PendingDraft _build(ReadAlert a, List<Account> accounts) =>
    DraftBuilder.build(a, accounts: accounts, todayIso: '2026-12-20');

List<PendingIssue> _issues(PendingDraft? d, List<Account> accounts, {String base = 'DOP'}) =>
    DraftBuilder.issuesOf(d, accounts: accounts, baseCurrency: base);

void main() {
  final card = _acc('card', AccountType.creditCard, last4: '1111');
  final cash = _acc('cash', AccountType.cash);

  group('suggested category', () {
    test('only an expense with a shop looks for one', () {
      expect(DraftBuilder.merchantToSuggest(_alert), 'HELADOS DEMO');
      expect(DraftBuilder.merchantToSuggest(_alert.copyWith(kind: AlertKind.income)), isNull);
      expect(DraftBuilder.merchantToSuggest(_alert.copyWith(kind: AlertKind.withdrawal)), isNull);
      expect(DraftBuilder.merchantToSuggest(_alert.copyWith(kind: AlertKind.declined)), isNull);
    });

    test('a channel name in the description is not a shop', () {
      final a = _alert.copyWith(merchant: null, channel: 'CAJERO DEMO');
      expect(_build(a, [card]).description, 'CAJERO DEMO');
      expect(DraftBuilder.merchantToSuggest(a), isNull);
    });

    test('only an expense movement takes the category', () {
      final d = _build(_alert, [card]).copyWith(categoryId: 'cat');
      expect(DraftBuilder.toTransactionDraft(d, pendingId: 'p').categoryId, 'cat');
      for (final kind in [AlertKind.income, AlertKind.withdrawal]) {
        final other = d.copyWith(kind: kind);
        expect(DraftBuilder.toTransactionDraft(other, pendingId: 'p').categoryId, isNull);
      }
    });
  });

  group('account by last four digits', () {
    test('one match is assigned and the draft is ready', () {
      final d = _build(_alert, [card, cash]);
      expect(d.accountId, 'card');
      expect(d.description, 'HELADOS DEMO');
      expect(_issues(d, [card, cash]), isEmpty);
    });

    test('no match leaves it missing', () {
      final d = _build(_alert, [cash]);
      expect(d.accountId, isNull);
      expect(_issues(d, [cash]), [PendingIssue.missingAccount]);
    });

    test('two matches leave it missing', () {
      final other = _acc('other', AccountType.checking, last4: '1111');
      expect(_build(_alert, [card, other]).accountId, isNull);
    });

    test('an archived account does not match', () {
      final archived = _acc('old', AccountType.creditCard, last4: '1111', archived: true);
      expect(_build(_alert, [archived]).accountId, isNull);
    });

    test('an account archived after reading makes it missing', () {
      final d = _build(_alert, [card]);
      expect(_issues(d, [card.copyWith(isArchived: true)]), [PendingIssue.missingAccount]);
    });
  });

  group('withdrawal', () {
    final withdrawal = _alert.copyWith(kind: AlertKind.withdrawal, last4: '2222');
    final bank = _acc('bank', AccountType.checking, last4: '2222');

    test('goes to the only cash account', () {
      final d = _build(withdrawal, [bank, cash]);
      expect(d.toAccountId, 'cash');
      expect(_issues(d, [bank, cash]), isEmpty);
    });

    test('without cash account the destination is missing', () {
      final d = _build(withdrawal, [bank]);
      expect(_issues(d, [bank]), [PendingIssue.missingDestination]);
    });

    test('with two cash accounts the destination is missing', () {
      final cash2 = _acc('cash2', AccountType.cash);
      expect(_build(withdrawal, [bank, cash, cash2]).toAccountId, isNull);
    });

    test('with two cash accounts it goes to the main one of its currency', () {
      final main = _acc('main', AccountType.cash, main: true);
      final usd = _acc('usd', AccountType.cash, currency: 'USD', main: true);
      expect(_build(withdrawal, [bank, cash, main, usd]).toAccountId, 'main');
    });

    test('two main ones, or an archived one, count as none', () {
      final main = _acc('main', AccountType.cash, main: true);
      final main2 = _acc('main2', AccountType.cash, main: true);
      final old = _acc('old', AccountType.cash, main: true, archived: true);
      final cash2 = _acc('cash2', AccountType.cash);
      expect(_build(withdrawal, [bank, main, main2]).toAccountId, isNull);
      expect(_build(withdrawal, [bank, cash, cash2, old]).toAccountId, isNull);
    });

    test('cash in another currency is not a destination', () {
      final usd = _acc('usd', AccountType.cash, currency: 'USD');
      expect(_build(withdrawal, [bank, usd]).toAccountId, isNull);
      expect(_build(withdrawal, [bank, usd, cash]).toAccountId, 'cash');
    });

    test('a wallet that appears or goes later is taken into account', () {
      final waiting = _build(withdrawal, [bank]);
      expect(DraftBuilder.withWallet(waiting, [bank, cash]).toAccountId, 'cash');
      final ready = _build(withdrawal, [bank, cash]);
      expect(DraftBuilder.withWallet(ready, [bank]).toAccountId, isNull);
    });

    test('only a withdrawal has a wallet', () {
      expect(
        DraftBuilder.withWallet(_build(_alert, [card, cash]), [card, cash]).toAccountId,
        isNull,
      );
    });

    test('without digits it leaves the only bank account', () {
      final noDigits = withdrawal.copyWith(last4: null);
      final savings = _acc('savings', AccountType.savings);
      final usdBank = _acc('usdBank', AccountType.checking, currency: 'USD');
      expect(_build(noDigits, [savings, usdBank, bank, cash]).accountId, 'bank');
      final bank2 = _acc('bank2', AccountType.checking);
      expect(_build(noDigits, [bank, bank2, cash]).accountId, isNull);
      expect(_build(noDigits, [savings, cash]).accountId, isNull);
      expect(_build(_alert.copyWith(last4: null), [bank]).accountId, isNull);
    });

    test('two endings or another bank are not guessed', () {
      final noDigits = withdrawal.copyWith(last4: null, bankName: 'Banco Popular');
      expect(_build(noDigits.copyWith(mixedLast4: true), [bank, cash]).accountId, isNull);
      Account at(String? name) => _acc('b', AccountType.checking, institution: name);
      expect(_build(noDigits, [at('Banco Demo'), cash]).accountId, isNull);
      expect(_build(noDigits, [at('BANCO POPULAR DOMINICANO'), cash]).accountId, 'b');
      expect(_build(noDigits, [at(' '), cash]).accountId, 'b');
      expect(_build(noDigits.copyWith(bankName: null), [at('Banco Demo'), cash]).accountId, 'b');
    });

    test('a form never starts a withdrawal from cash', () {
      final d = _build(withdrawal.copyWith(last4: '9999'), [bank, cash]);
      final savings = _acc('savings', AccountType.savings);
      final usd = _acc('usd', AccountType.checking, currency: 'USD');
      expect(DraftBuilder.fallbackSource(d, [cash, savings, bank])?.id, 'bank');
      expect(DraftBuilder.fallbackSource(d, [cash, usd, savings])?.id, 'savings');
      expect(DraftBuilder.fallbackSource(d, [cash, usd, card]), isNull);
      final expense = d.copyWith(kind: AlertKind.expense);
      expect(DraftBuilder.fallbackSource(expense, [usd, cash, bank])?.id, 'cash');
    });

    test('digits that match no account are not guessed', () {
      expect(_build(withdrawal.copyWith(last4: '9999'), [bank, cash]).accountId, isNull);
    });
  });

  test('declined is only declined', () {
    final d = _build(_alert.copyWith(kind: AlertKind.declined), [card]);
    expect(_issues(d, [card]), [PendingIssue.declined]);
  });

  test('alert currency different from the account currency', () {
    final d = _build(_alert.copyWith(currencyCode: 'USD'), [card]);
    expect(_issues(d, [card]), [PendingIssue.currencyMismatch]);
  });

  test('foreign currency account needs a rate', () {
    final usdCard = _acc('usd', AccountType.creditCard, last4: '1111', currency: 'USD');
    final d = _build(_alert.copyWith(currencyCode: 'USD'), [usdCard]);
    expect(_issues(d, [usdCard]), [PendingIssue.needsRate]);
  });

  test('possible duplicate', () {
    final d = _build(_alert, [card]).copyWith(possibleDuplicate: true);
    expect(_issues(d, [card]), [PendingIssue.possibleDuplicate]);
  });

  test('no date uses today', () {
    final d = _build(_alert.copyWith(occurredOn: null), [card]);
    expect(d.occurredOn, '2026-12-20');
    expect(d.dateFromAlert, isFalse);
  });

  test('damaged payload', () => expect(_issues(null, [card]), [PendingIssue.damaged]));

  group('toTransactionDraft', () {
    test('expense keeps the fields and marks the origin', () {
      final t = DraftBuilder.toTransactionDraft(_build(_alert, [card]), pendingId: 'p1');
      expect(t.kind, TransactionKind.expense);
      expect(t.accountId, 'card');
      expect(t.amountMinor, 64998);
      expect(t.occurredAt, DateTime(2026, 12, 19, 12));
      expect(t.description, 'HELADOS DEMO');
      expect(t.origin, TransactionOrigin.paste);
      expect(t.externalRef, 'paste|p1');
    });

    test('notification source changes the external ref', () {
      final t = DraftBuilder.toTransactionDraft(
        _build(_alert, [card]),
        pendingId: 'p1',
        source: PendingSource.notification,
      );
      expect(t.externalRef, 'notification|p1');
      expect(t.origin, TransactionOrigin.paste);
    });

    test('income', () {
      final t = DraftBuilder.toTransactionDraft(
        _build(_alert.copyWith(kind: AlertKind.income), [card]),
        pendingId: 'p1',
      );
      expect(t.kind, TransactionKind.income);
    });

    test('withdrawal becomes a transfer to cash', () {
      final d = _build(_alert.copyWith(kind: AlertKind.withdrawal), [card, cash]);
      final t = DraftBuilder.toTransactionDraft(d, pendingId: 'p1');
      expect(t.kind, TransactionKind.transfer);
      expect(t.toAccountId, 'cash');
    });
  });
}
