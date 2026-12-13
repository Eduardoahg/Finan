import 'package:drift/drift.dart' show BooleanExpressionOperators, driftRuntimeOptions;
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/cards/data/card_charges_category.dart';
import 'package:finan_app/features/cards/data/drift_card_repository.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../loans/data/loan_fixture.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late LoanFixture f;
  late DriftCardRepository cards;

  setUp(() {
    // Today: 2026-12-15. Card cuts on the 10th, due on the 25th.
    f = LoanFixture(DateTime(2026, 12, 15, 9));
    cards = DriftCardRepository(f.db, f.clock, IdGenerator());
  });
  tearDown(() => f.close());

  Future<Account> newCard({
    int? statementDay = 10,
    int? paymentDueDay = 25,
    DateTime? openingDate,
  }) async => ok(
    await f.accounts.save(
      Account(
        id: '',
        name: 'Visa',
        type: AccountType.creditCard,
        currencyCode: 'DOP',
        openingBalanceMinor: -2000,
        openingDate: openingDate ?? DateTime(2026),
        creditLimitMinor: 100000,
        statementDay: statementDay,
        paymentDueDay: paymentDueDay,
      ),
    ),
  );

  Future<void> expense(String accountId, DateTime on, int amount) async => ok(
    await f.txs.save(
      TransactionDraft(
        kind: TransactionKind.expense,
        accountId: accountId,
        amountMinor: amount,
        occurredAt: on,
      ),
    ),
  );

  test('watchCycle reads balance at statement from transactions', () async {
    final card = await newCard();
    final bank = await f.newAccount('DOP');
    await expense(card.id, DateTime(2026, 11, 20), 5000);
    await expense(card.id, DateTime(2026, 12, 10), 3000); // on the cut: closed cycle
    await expense(card.id, DateTime(2026, 12, 12), 700); // after the cut
    ok(
      await f.txs.save(
        TransactionDraft(
          kind: TransactionKind.transfer,
          accountId: bank.id,
          toAccountId: card.id,
          amountMinor: 4000,
          toAmountMinor: 4000,
          occurredAt: DateTime(2026, 12, 13),
        ),
      ),
    );

    final view = (await cards.watchCycle(card.id).first)!;
    expect(view.lastStatementOn, DateTime(2026, 12, 10));
    expect(view.dueOn, DateTime(2026, 12, 25));
    expect(view.balanceAtStatementMinor, -(2000 + 5000 + 3000));
    expect(view.spentSinceStatementMinor, 700);
    expect(view.dueFromStatementMinor, 10000 - 4000);
    expect(view.minPaymentMinor, isNull);

    final all = await cards.watchCycles().first;
    expect(all.keys, [card.id]);
  });

  test('setMinPayment stores one live note per statement', () async {
    final card = await newCard();
    ok(await cards.setMinPayment(card.id, '2026-12-10', 1500));
    ok(await cards.setMinPayment(card.id, '2026-12-10', 1800));
    var rows = await f.db.select(f.db.cardStatementNotes).get();
    expect(rows.where((r) => r.deletedAt == null), hasLength(1));
    expect((await cards.watchCycle(card.id).first)!.minPaymentMinor, 1800);

    ok(await cards.setMinPayment(card.id, '2026-12-10', null));
    rows = await f.db.select(f.db.cardStatementNotes).get();
    expect(rows.where((r) => r.deletedAt == null), isEmpty);
    expect((await cards.watchCycle(card.id).first)!.minPaymentMinor, isNull);

    expect(await cards.setMinPayment(card.id, '2026-12-10', -1), isA<Err<void>>());
    expect(await cards.setMinPayment('nope', '2026-12-10', 1), isA<Err<void>>());
  });

  test('card without statement day has no cycle; without due day no dueOn', () async {
    final noCut = await newCard(statementDay: null);
    expect(await cards.watchCycle(noCut.id).first, isNull);
    final noDue = await newCard(paymentDueDay: null);
    final view = (await cards.watchCycle(noDue.id).first)!;
    expect(view.dueOn, isNull);
  });

  Future<List<String>> chargesCategoryIds() async {
    final rows = await (f.db.select(
      f.db.categories,
    )..where((c) => c.deletedAt.isNull() & c.name.equals(CardChargesCategory.name))).get();
    return [for (final r in rows) r.id];
  }

  test('creating a credit card creates the card charges category once', () async {
    await f.newAccount('DOP');
    expect(await chargesCategoryIds(), isEmpty);
    await newCard();
    final ids = await chargesCategoryIds();
    expect(ids, hasLength(1));
    await newCard();
    expect(await chargesCategoryIds(), ids);
  });

  test('ensureChargesCategory creates it for an existing card, idempotently', () async {
    await newCard();
    await f.db.delete(f.db.categories).go();
    final id = ok(await cards.ensureChargesCategory());
    expect(ok(await cards.ensureChargesCategory()), id);
    expect(await chargesCategoryIds(), [id]);
  });

  test('an opening balance dated after the last cut counts since the statement', () async {
    final before = (await cards.watchCycle((await newCard()).id).first)!;
    expect(before.balanceAtStatementMinor, -2000);
    expect(before.spentSinceStatementMinor, 0);

    final card = await newCard(openingDate: DateTime(2026, 12, 12));
    final view = (await cards.watchCycle(card.id).first)!;
    expect(view.balanceAtStatementMinor, 0);
    expect(view.spentSinceStatementMinor, 2000);
    expect(view.dueFromStatementMinor, 0);
  });
}
