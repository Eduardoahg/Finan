import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/money/rounding.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/loans/data/drift_loan_repository.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/payment_split.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

import 'loan_fixture.dart';

/// Fails every expense/income write, after the principal transfer was
/// already written in the same DB transaction.
class _FailingInterestTxs extends DriftTransactionRepository {
  _FailingInterestTxs(super.db, super.clock, super.ids, super.counterparties);

  @override
  Future<Result<String>> writeInCurrentTransaction(
    TransactionDraft input, {
    int? generatedStamp,
  }) async {
    if (input.kind != TransactionKind.transfer) {
      return const Err(ValidationFailure({'amount': 'forced'}));
    }
    return super.writeInCurrentTransaction(input, generatedStamp: generatedStamp);
  }
}

SplitParts _full(LoanInstallmentRow i) => (
  feeMinor: i.feeMinor,
  insuranceMinor: 0,
  interestMinor: i.interestMinor,
  principalMinor: i.principalMinor,
);

int _total(LoanInstallmentRow i) => i.principalMinor + i.interestMinor + i.feeMinor;

Map<String, String> _fieldErrors<T>(Result<T> r) => switch (r) {
  Err(failure: ValidationFailure(:final fieldErrors)) => fieldErrors,
  _ => throw StateError('Expected ValidationFailure, got $r'),
};

void main() {
  late LoanFixture f;

  setUp(() => f = LoanFixture(DateTime(2026, 12, 10, 9)));
  tearDown(() => f.close());

  /// Moves the clock one minute ahead (each write gets its own instant).
  void tick() => f.clock.current = f.clock.current.add(const Duration(minutes: 1));

  Future<Loan> newLoan(Account pay, {LoanDirection direction = LoanDirection.payable}) async =>
      ok(await f.repo.create(f.draft(paymentAccountId: pay.id, direction: direction)));

  Future<Loan> reload(String id) async => (await f.repo.watchLoan(id).first)!;

  Future<List<TransactionRow>> live(String loanId) => (f.db.select(
    f.db.transactions,
  )..where((t) => t.loanId.equals(loanId) & t.deletedAt.isNull())).get();

  Future<List<LoanPaymentRow>> payments(String loanId) => (f.db.select(
    f.db.loanPayments,
  )..where((p) => p.loanId.equals(loanId) & p.deletedAt.isNull())).get();

  Future<List<LoanInstallmentRow>> open(String loanId) async => [
    for (final i in await f.installments(loanId))
      if (i.deletedAt == null && (i.status == 'due' || i.status == 'partial')) i,
  ];

  Future<CategoryRow> category(String id) =>
      (f.db.select(f.db.categories)..where((c) => c.id.equals(id))).getSingle();

  /// Σ open principal minus the principal already paid on partial rows.
  Future<int> scheduledPrincipal(String loanId) async {
    var sum = 0;
    for (final i in await open(loanId)) {
      final paidPrincipal = i.paidMinor - i.feeMinor - i.interestMinor;
      sum += i.principalMinor - (paidPrincipal > 0 ? paidPrincipal : 0);
    }
    return sum;
  }

  group('payInstallment', () {
    test('full payment of installment 1, payable, same currency', () async {
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay);
      final inst = (await f.installments(loan.id)).first;

      final paymentId = ok(
        await f.repo.payInstallment(loan.id, parts: _full(inst), paidOn: '2027-01-03'),
      );

      final txs = await live(loan.id);
      expect(txs, hasLength(2));
      final transfer = txs.singleWhere((t) => t.kind == 'transfer');
      expect(transfer.accountId, pay.id);
      expect(transfer.toAccountId, loan.accountId);
      expect(transfer.amountMinor, inst.principalMinor);
      expect(transfer.occurredOn, '2027-01-03');
      final interest = txs.singleWhere((t) => t.kind == 'expense');
      expect(interest.accountId, pay.id);
      expect(interest.amountMinor, inst.interestMinor);
      expect(interest.occurredOn, '2027-01-03');
      final cat = await category(interest.categoryId!);
      expect(cat.name, 'Intereses y comisiones');
      expect(cat.kind, 'expense');

      final row = (await payments(loan.id)).single;
      expect(row.id, paymentId);
      expect(row.kind, 'installment');
      expect(row.installmentId, inst.id);
      expect(row.paidOn, '2027-01-03');
      expect(row.principalTxId, transfer.id);
      expect(row.interestTxId, interest.id);
      expect(row.feeTxId, isNull);
      expect(row.principalMinor, inst.principalMinor);
      expect(row.interestMinor, inst.interestMinor);
      expect(row.feeMinor, 0);

      final after = (await f.installments(loan.id)).first;
      expect(after.status, 'paid');
      expect(after.paidMinor, _total(inst));
      final reloaded = await reload(loan.id);
      expect(reloaded.remainingPrincipalMinor, 120000 - inst.principalMinor);
      expect(reloaded.status, LoanStatus.active);
      final payBal = await f.accounts.watchAccount(pay.id).first;
      expect(payBal!.balanceMinor, -_total(inst));
    });

    test('interest category is reused and zero interest writes no expense', () async {
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay);
      final insts = await f.installments(loan.id);
      ok(await f.repo.payInstallment(loan.id, parts: _full(insts[0]), paidOn: '2027-01-01'));
      tick();
      ok(await f.repo.payInstallment(loan.id, parts: _full(insts[1]), paidOn: '2027-02-01'));
      final cats = await (f.db.select(
        f.db.categories,
      )..where((c) => c.name.equals('Intereses y comisiones'))).get();
      expect(cats, hasLength(1));

      tick();
      final third = (await f.installments(loan.id))[2];
      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 100),
          paidOn: '2027-03-01',
        ),
      );
      final row = (await payments(loan.id)).singleWhere((p) => p.installmentId == third.id);
      expect(row.interestTxId, isNull);
      expect(row.feeTxId, isNull);
      expect((await f.installments(loan.id))[2].status, 'partial');
    });

    test('receivable: transfer loan account -> payment account and income interest', () async {
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay, direction: LoanDirection.receivable);
      final inst = (await f.installments(loan.id)).first;

      ok(await f.repo.payInstallment(loan.id, parts: _full(inst), paidOn: '2027-01-03'));

      final txs = await live(loan.id);
      final transfer = txs.singleWhere((t) => t.kind == 'transfer');
      expect(transfer.accountId, loan.accountId);
      expect(transfer.toAccountId, pay.id);
      expect(transfer.amountMinor, inst.principalMinor);
      final income = txs.singleWhere((t) => t.kind == 'income');
      expect(income.accountId, pay.id);
      expect(income.amountMinor, inst.interestMinor);
      final cat = await category(income.categoryId!);
      expect(cat.name, 'Intereses y comisiones');
      expect(cat.kind, 'income');
      expect((await reload(loan.id)).remainingPrincipalMinor, 120000 - inst.principalMinor);
      expect((await f.accounts.watchAccount(pay.id).first)!.balanceMinor, _total(inst));
    });

    test('partial payment, then the next payment completes that installment first', () async {
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay);
      final inst = (await f.installments(loan.id)).first;

      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 1200, principalMinor: 3800),
          paidOn: '2027-01-02',
        ),
      );
      var rows = await f.installments(loan.id);
      expect(rows[0].status, 'partial');
      expect(rows[0].paidMinor, 5000);
      expect(rows[1].status, 'due');

      tick();
      final rest = _total(inst) - 5000;
      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: rest),
          paidOn: '2027-01-20',
        ),
      );
      rows = await f.installments(loan.id);
      expect(rows[0].status, 'paid');
      expect(rows[0].paidMinor, _total(inst));
      expect(rows[1].status, 'due');
      expect(rows[1].paidMinor, 0);
      final ps = await payments(loan.id);
      expect(ps.map((p) => p.installmentId), [inst.id, inst.id]);
      expect((await reload(loan.id)).remainingPrincipalMinor, 120000 - inst.principalMinor);
    });

    test('applies to the oldest open installment even with two overdue', () async {
      f.clock.current = DateTime(2027, 3, 15, 9);
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay);
      final insts = await f.installments(loan.id);

      ok(await f.repo.payInstallment(loan.id, parts: _full(insts[0]), paidOn: '2027-03-15'));
      tick();
      ok(await f.repo.payInstallment(loan.id, parts: _full(insts[1]), paidOn: '2027-03-15'));
      final ps = await payments(loan.id);
      expect(ps.map((p) => p.installmentId).toSet(), {insts[0].id, insts[1].id});
      final rows = await f.installments(loan.id);
      expect(rows.take(2).every((r) => r.status == 'paid'), isTrue);
      expect(rows[2].status, 'due');
    });

    test('rejects invalid amounts', () async {
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay);
      final inst = (await f.installments(loan.id)).first;

      final tooMuch = await f.repo.payInstallment(
        loan.id,
        parts: (
          feeMinor: 0,
          insuranceMinor: 0,
          interestMinor: inst.interestMinor,
          principalMinor: inst.principalMinor + 1,
        ),
        paidOn: '2027-01-03',
      );
      expect(_fieldErrors(tooMuch), contains('amount'));
      final zero = await f.repo.payInstallment(
        loan.id,
        parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 0),
        paidOn: '2027-01-03',
      );
      expect(_fieldErrors(zero), contains('amount'));
      final negative = await f.repo.payInstallment(
        loan.id,
        parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: -1, principalMinor: 100),
        paidOn: '2027-01-03',
      );
      expect(_fieldErrors(negative), contains('amount'));
      final badDate = await f.repo.payInstallment(loan.id, parts: _full(inst), paidOn: '2027-1-3');
      expect(_fieldErrors(badDate), contains('paidOn'));
      final crossNotNeeded = await f.repo.payInstallment(
        loan.id,
        parts: _full(inst),
        paidOn: '2027-01-03',
        accountAmountMinor: 5,
      );
      expect(_fieldErrors(crossNotNeeded), contains('accountAmount'));
      expect(await live(loan.id), isEmpty);
      expect(await payments(loan.id), isEmpty);
    });

    test('loan without payment account cannot record a payment', () async {
      final loan = ok(await f.repo.create(f.draft()));
      final inst = (await f.installments(loan.id)).first;
      final r = await f.repo.payInstallment(loan.id, parts: _full(inst), paidOn: '2027-01-03');
      expect(_fieldErrors(r), contains('paymentAccount'));
    });

    test('a payment dated before the loan start is rejected (R29)', () async {
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay);
      final inst = (await f.installments(loan.id)).first;
      final r = await f.repo.payInstallment(loan.id, parts: _full(inst), paidOn: '2026-11-30');
      expect(_fieldErrors(r), contains('paidOn'));
      expect(await payments(loan.id), isEmpty);
      ok(await f.repo.payInstallment(loan.id, parts: _full(inst), paidOn: '2026-12-01'));
    });

    test('cross-currency: USD loan paid from a DOP account', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id, currency: 'USD')));
      final inst = (await f.installments(loan.id)).first;

      final missing = await f.repo.payInstallment(
        loan.id,
        parts: _full(inst),
        paidOn: '2027-01-03',
      );
      expect(_fieldErrors(missing), contains('accountAmount'));

      const accountAmount = 640000;
      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: _full(inst),
          paidOn: '2027-01-03',
          accountAmountMinor: accountAmount,
        ),
      );
      final converted = PaymentSplit.toAccountCurrency(
        parts: _full(inst),
        accountAmountMinor: accountAmount,
      );
      final txs = await live(loan.id);
      final transfer = txs.singleWhere((t) => t.kind == 'transfer');
      expect(transfer.accountId, pay.id);
      expect(transfer.currencyCode, 'DOP');
      expect(transfer.amountMinor, converted.principalMinor);
      expect(transfer.toAmountMinor, inst.principalMinor);
      expect(transfer.toCurrencyCode, 'USD');
      final interest = txs.singleWhere((t) => t.kind == 'expense');
      expect(interest.currencyCode, 'DOP');
      expect(interest.amountMinor, converted.interestMinor);
      expect(transfer.amountMinor + interest.amountMinor, accountAmount);
      expect((await f.accounts.watchAccount(pay.id).first)!.balanceMinor, -accountAmount);
      expect((await reload(loan.id)).remainingPrincipalMinor, 120000 - inst.principalMinor);
      final row = (await payments(loan.id)).single;
      expect(row.principalMinor, inst.principalMinor);
      expect(row.interestMinor, inst.interestMinor);
    });

    test('cross-currency receivable derives the loan rate from the base side (R24)', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(
        await f.repo.create(
          f.draft(paymentAccountId: pay.id, currency: 'USD', direction: LoanDirection.receivable),
        ),
      );
      final inst = (await f.installments(loan.id)).first;

      // No stored USD rate: the implicit rate of the payment is used.
      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: _full(inst),
          paidOn: '2027-01-03',
          accountAmountMinor: 640000,
        ),
      );
      final transfer = (await live(loan.id)).singleWhere((t) => t.kind == 'transfer');
      expect(transfer.accountId, loan.accountId);
      expect(transfer.amountMinor, inst.principalMinor);
      // DOP and USD both have exponent 2: 640000 × 1e8 / total, half-even.
      expect(
        transfer.fxRateE8,
        divRoundHalfEven(
          BigInt.from(640000) * BigInt.from(100000000),
          BigInt.from(_total(inst)),
        ).toInt(),
      );
    });

    test('non-base payment account uses the given rate', () async {
      final pay = await f.newAccount('USD');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id, currency: 'USD')));
      final inst = (await f.installments(loan.id)).first;

      final noRate = await f.repo.payInstallment(loan.id, parts: _full(inst), paidOn: '2027-01-03');
      expect(_fieldErrors(noRate), contains('fxRate'));

      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: _full(inst),
          paidOn: '2027-01-03',
          fxRateE8: 6100000000,
        ),
      );
      final txs = await live(loan.id);
      expect(txs.every((t) => t.fxRateE8 == 6100000000), isTrue);
    });

    test('a failure in the interest write leaves nothing written', () async {
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay);
      final inst = (await f.installments(loan.id)).first;
      final ids = IdGenerator();
      final counterparties = DriftCounterpartyRepository(f.db, f.clock, ids);
      final repo = DriftLoanRepository(
        f.db,
        f.clock,
        ids,
        _FailingInterestTxs(f.db, f.clock, ids, counterparties),
        counterparties,
      );

      final r = await repo.payInstallment(loan.id, parts: _full(inst), paidOn: '2027-01-03');
      expect(r, isA<Err<String>>());
      expect(await f.allTransactions(), isEmpty);
      expect(await payments(loan.id), isEmpty);
      final after = (await f.installments(loan.id)).first;
      expect(after.status, 'due');
      expect(after.paidMinor, 0);
      final cats = await (f.db.select(
        f.db.categories,
      )..where((c) => c.name.equals('Intereses y comisiones'))).get();
      expect(cats, isEmpty);
    });

    test('paying the last installment marks the loan paid', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id, alreadyPaid: 11)));
      final last = (await f.installments(loan.id)).last;
      expect(loan.remainingPrincipalMinor, last.principalMinor);

      ok(await f.repo.payInstallment(loan.id, parts: _full(last), paidOn: '2027-12-01'));
      final reloaded = await reload(loan.id);
      expect(reloaded.remainingPrincipalMinor, 0);
      expect(reloaded.status, LoanStatus.paid);

      final again = await f.repo.payInstallment(
        loan.id,
        parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 1),
        paidOn: '2027-12-02',
      );
      expect(_fieldErrors(again), contains('status'));
    });
  });

  group('payExtra', () {
    Future<(Loan, List<LoanInstallmentRow>)> afterFirst() async {
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay);
      final inst = (await f.installments(loan.id)).first;
      ok(await f.repo.payInstallment(loan.id, parts: _full(inst), paidOn: '2027-01-01'));
      tick();
      return (loan, await f.installments(loan.id));
    }

    test('reduceTerm rewrites only open installments and skips dropped ones', () async {
      final (loan, before) = await afterFirst();
      final remaining = (await reload(loan.id)).remainingPrincipalMinor;
      final txCount = (await live(loan.id)).length;

      final paymentId = ok(
        await f.repo.payExtra(
          loan.id,
          principalMinor: 30000,
          mode: ExtraPaymentMode.reduceTerm,
          paidOn: '2027-01-15',
        ),
      );

      final txs = await live(loan.id);
      expect(txs, hasLength(txCount + 1));
      final transfer = txs.last;
      expect(transfer.kind, 'transfer');
      expect(transfer.amountMinor, 30000);
      expect(transfer.occurredOn, '2027-01-15');

      final row = (await payments(loan.id)).singleWhere((p) => p.id == paymentId);
      expect(row.kind, 'extra');
      expect(row.installmentId, isNull);
      expect(row.principalMinor, 30000);
      expect(row.interestTxId, isNull);

      final after = await f.installments(loan.id);
      expect(after.first, before.first, reason: 'paid installment untouched');
      final skipped = after.where((i) => i.status == 'skipped').toList();
      expect(skipped, isNotEmpty);
      for (final s in skipped) {
        final old = before.singleWhere((b) => b.id == s.id);
        expect(s.principalMinor, old.principalMinor);
        expect(s.interestMinor, old.interestMinor);
        expect(s.updatedAt, row.createdAt);
      }
      expect(await scheduledPrincipal(loan.id), remaining - 30000);
      expect((await reload(loan.id)).remainingPrincipalMinor, remaining - 30000);
      final oldInterest = before.skip(1).fold<int>(0, (a, b) => a + b.interestMinor);
      final newInterest = (await open(loan.id)).fold<int>(0, (a, b) => a + b.interestMinor);
      expect(newInterest, lessThan(oldInterest));
    });

    test('lowerInstallment keeps the count and lowers the payment', () async {
      final (loan, before) = await afterFirst();
      final remaining = (await reload(loan.id)).remainingPrincipalMinor;

      ok(
        await f.repo.payExtra(
          loan.id,
          principalMinor: 30000,
          mode: ExtraPaymentMode.lowerInstallment,
          paidOn: '2027-01-15',
        ),
      );
      final after = await f.installments(loan.id);
      expect(after.first, before.first);
      final rest = await open(loan.id);
      expect(rest, hasLength(11));
      expect(rest.every((i) => i.status == 'due'), isTrue);
      expect(_total(rest.first), lessThan(_total(before[1])));
      expect(await scheduledPrincipal(loan.id), remaining - 30000);
      expect(rest.map((i) => i.dueOn), before.skip(1).map((i) => i.dueOn));
    });

    test('an extra larger than the remaining principal is capped and pays the loan', () async {
      final (loan, _) = await afterFirst();
      final remaining = (await reload(loan.id)).remainingPrincipalMinor;

      ok(
        await f.repo.payExtra(
          loan.id,
          principalMinor: 999999,
          mode: ExtraPaymentMode.lowerInstallment,
          paidOn: '2027-01-15',
        ),
      );
      final reloaded = await reload(loan.id);
      expect(reloaded.remainingPrincipalMinor, 0);
      expect(reloaded.status, LoanStatus.paid);
      final row = (await payments(loan.id)).singleWhere((p) => p.kind == 'extra');
      expect(row.principalMinor, remaining);
      expect((await live(loan.id)).last.amountMinor, remaining);
      expect(await open(loan.id), isEmpty);
    });

    test('a partial installment keeps its values', () async {
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay);
      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 1200, principalMinor: 3800),
          paidOn: '2027-01-02',
        ),
      );
      tick();
      final before = await f.installments(loan.id);
      final remaining = (await reload(loan.id)).remainingPrincipalMinor;

      ok(
        await f.repo.payExtra(
          loan.id,
          principalMinor: 20000,
          mode: ExtraPaymentMode.lowerInstallment,
          paidOn: '2027-01-15',
        ),
      );
      final after = await f.installments(loan.id);
      expect(after.first, before.first);
      expect(await scheduledPrincipal(loan.id), remaining - 20000);
    });

    test('an extra reaching into a partial installment shrinks it, revert restores', () async {
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay);
      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 1200, principalMinor: 3800),
          paidOn: '2027-01-02',
        ),
      );
      tick();
      final before = await f.installments(loan.id);
      final remaining = (await reload(loan.id)).remainingPrincipalMinor;

      ok(
        await f.repo.payExtra(
          loan.id,
          principalMinor: remaining - 1000,
          mode: ExtraPaymentMode.reduceTerm,
          paidOn: '2027-01-15',
        ),
      );
      final rows = await open(loan.id);
      expect(rows, hasLength(1));
      expect(rows.single.status, 'partial');
      expect(rows.single.principalMinor, 3800 + 1000);
      expect(await scheduledPrincipal(loan.id), 1000);
      expect((await reload(loan.id)).status, LoanStatus.active);

      tick();
      ok(await f.repo.deleteLastPayment(loan.id));
      final after = await f.installments(loan.id);
      expect(after.map((i) => i.status), before.map((i) => i.status));
      expect(await scheduledPrincipal(loan.id), remaining);
      for (var i = 0; i < after.length; i++) {
        expect((after[i].principalMinor - before[i].principalMinor).abs(), lessThanOrEqualTo(1));
      }
    });

    test('cross-currency extra converts a capped amount proportionally', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(
        await f.repo.create(f.draft(paymentAccountId: pay.id, currency: 'USD', principal: 1000)),
      );
      ok(
        await f.repo.payExtra(
          loan.id,
          principalMinor: 2000,
          mode: ExtraPaymentMode.reduceTerm,
          // Before the first due date: a payoff with an overdue row is refused.
          paidOn: '2026-12-20',
          accountAmountMinor: 120000,
        ),
      );
      final transfer = (await live(loan.id)).single;
      expect(transfer.amountMinor, 60000);
      expect(transfer.toAmountMinor, 1000);
      expect((await reload(loan.id)).status, LoanStatus.paid);
    });

    test('rejects a loan without term and a non-positive amount', () async {
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay);
      final zero = await f.repo.payExtra(
        loan.id,
        principalMinor: 0,
        mode: ExtraPaymentMode.reduceTerm,
        paidOn: '2027-01-15',
      );
      expect(_fieldErrors(zero), contains('amount'));

      final open = ok(
        await f.repo.create(
          f.draft(
            paymentAccountId: pay.id,
            termCount: null,
            method: InterestMethod.none,
            rateBp: 0,
          ),
        ),
      );
      final r = await f.repo.payExtra(
        open.id,
        principalMinor: 100,
        mode: ExtraPaymentMode.reduceTerm,
        paidOn: '2027-01-15',
      );
      expect(_fieldErrors(r), contains('term'));
    });
  });

  group('recordUnscheduled', () {
    test('lowers the balance of a loan without term', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(
        await f.repo.create(
          f.draft(
            paymentAccountId: pay.id,
            termCount: null,
            method: InterestMethod.none,
            rateBp: 0,
          ),
        ),
      );
      final paymentId = ok(
        await f.repo.recordUnscheduled(
          loan.id,
          principalMinor: 20000,
          interestMinor: 500,
          paidOn: '2027-01-15',
        ),
      );
      expect((await reload(loan.id)).remainingPrincipalMinor, 100000);
      final txs = await live(loan.id);
      expect(txs.singleWhere((t) => t.kind == 'transfer').amountMinor, 20000);
      expect(txs.singleWhere((t) => t.kind == 'expense').amountMinor, 500);
      final row = (await payments(loan.id)).single;
      expect(row.id, paymentId);
      expect(row.kind, 'extra');
      expect(row.installmentId, isNull);
      expect(row.principalMinor, 20000);
      expect(row.interestMinor, 500);

      tick();
      ok(await f.repo.recordUnscheduled(loan.id, principalMinor: 100000, paidOn: '2027-02-15'));
      expect((await reload(loan.id)).status, LoanStatus.paid);
    });

    test('rejects a loan with term and an amount above the balance', () async {
      final pay = await f.newAccount('DOP');
      final termed = await newLoan(pay);
      final r = await f.repo.recordUnscheduled(
        termed.id,
        principalMinor: 100,
        paidOn: '2027-01-15',
      );
      expect(_fieldErrors(r), contains('term'));

      final loan = ok(
        await f.repo.create(
          f.draft(
            paymentAccountId: pay.id,
            termCount: null,
            method: InterestMethod.none,
            rateBp: 0,
          ),
        ),
      );
      final tooMuch = await f.repo.recordUnscheduled(
        loan.id,
        principalMinor: 120001,
        paidOn: '2027-01-15',
      );
      expect(_fieldErrors(tooMuch), contains('amount'));
    });
  });

  group('writeOff', () {
    test('receivable: adjustment brings the account to 0', () async {
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay, direction: LoanDirection.receivable);
      final inst = (await f.installments(loan.id)).first;
      ok(await f.repo.payInstallment(loan.id, parts: _full(inst), paidOn: '2027-01-03'));
      tick();
      final remaining = (await reload(loan.id)).remainingPrincipalMinor;

      ok(await f.repo.writeOff(loan.id));

      final adj = (await live(loan.id)).singleWhere((t) => t.kind == 'adjustment');
      expect(adj.accountId, loan.accountId);
      expect(adj.amountMinor, -remaining);
      expect(adj.categoryId, isNull);
      final bal = await f.accounts.watchAccount(loan.accountId).first;
      expect(bal!.balanceMinor, 0);
      final reloaded = await reload(loan.id);
      expect(reloaded.status, LoanStatus.writtenOff);
      final row = (await payments(loan.id)).singleWhere((p) => p.kind == 'writeOff');
      expect(row.principalTxId, adj.id);
      expect(row.principalMinor, remaining);
    });

    test('payable cannot be written off', () async {
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay);
      final r = await f.repo.writeOff(loan.id);
      expect(_fieldErrors(r), contains('direction'));
      expect(await live(loan.id), isEmpty);
    });
  });

  group('back-dated payments (R29)', () {
    /// Everything a payment or its undo touches, without sync bookkeeping.
    Future<Object> snapshot(Loan loan, Account pay) async => [
      for (final i in await f.installments(loan.id))
        (i.id, i.seq, i.status, i.paidMinor, i.principalMinor, i.interestMinor, i.feeMinor),
      (await f.repo.watchRecordedParts(loan.id).first).toString(),
      (await reload(loan.id)).remainingPrincipalMinor,
      (await f.accounts.watchAccount(loan.accountId).first)!.balanceMinor,
      (await f.accounts.watchAccount(pay.id).first)!.balanceMinor,
      (await live(loan.id)).length,
    ];

    test('a payment dated before the latest one is accepted', () async {
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay);
      final insts = await f.installments(loan.id);
      ok(await f.repo.payInstallment(loan.id, parts: _full(insts[0]), paidOn: '2027-01-10'));
      tick();
      ok(await f.repo.payInstallment(loan.id, parts: _full(insts[1]), paidOn: '2027-01-05'));
      final rows = await f.installments(loan.id);
      expect(rows[0].status, 'paid');
      expect(rows[1].status, 'paid');
      expect(
        (await payments(loan.id)).map((p) => p.paidOn),
        containsAll(['2027-01-10', '2027-01-05']),
      );
      expect(await scheduledPrincipal(loan.id), (await reload(loan.id)).remainingPrincipalMinor);
    });

    test('undo removes the most recently recorded payment, not the latest dated', () async {
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay);
      final insts = await f.installments(loan.id);
      ok(await f.repo.payInstallment(loan.id, parts: _full(insts[0]), paidOn: '2027-02-10'));
      tick();
      final afterFirst = await snapshot(loan, pay);
      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 500, principalMinor: 0),
          paidOn: '2027-01-05',
        ),
      );
      tick();
      ok(await f.repo.deleteLastPayment(loan.id));
      expect(await snapshot(loan, pay), afterFirst);
      expect((await payments(loan.id)).single.paidOn, '2027-02-10');
    });

    test('chained undo with back-dated payments restores every step', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id, disbursement: true)));
      final insts = await f.installments(loan.id);
      final s0 = await snapshot(loan, pay);
      ok(await f.repo.payInstallment(loan.id, parts: _full(insts[0]), paidOn: '2027-03-01'));
      tick();
      final s1 = await snapshot(loan, pay);
      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: (
            feeMinor: 0,
            insuranceMinor: 0,
            interestMinor: insts[1].interestMinor,
            principalMinor: 2000,
          ),
          paidOn: '2027-01-20',
        ),
      );
      tick();
      final s2 = await snapshot(loan, pay);
      final rest = await f.installments(loan.id);
      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: (
            feeMinor: rest[1].feeMinor,
            insuranceMinor: 0,
            interestMinor: 0,
            principalMinor: rest[1].principalMinor - 2000,
          ),
          paidOn: '2027-01-25',
        ),
      );
      tick();
      final s3 = await snapshot(loan, pay);
      final remaining3 = (await reload(loan.id)).remainingPrincipalMinor;
      ok(
        await f.repo.payExtra(
          loan.id,
          principalMinor: 30000,
          mode: ExtraPaymentMode.reduceTerm,
          paidOn: '2027-01-02',
        ),
      );
      tick();

      // The extra's undo restores totals (R15: per-row split may differ by 1).
      ok(await f.repo.deleteLastPayment(loan.id));
      tick();
      expect((await reload(loan.id)).remainingPrincipalMinor, remaining3);
      expect(await scheduledPrincipal(loan.id), remaining3);
      final afterExtra = await snapshot(loan, pay) as List<Object?>;
      final want3 = s3 as List<Object?>;
      expect(afterExtra.sublist(afterExtra.length - 5), want3.sublist(want3.length - 5));

      ok(await f.repo.deleteLastPayment(loan.id));
      tick();
      final at2 = await snapshot(loan, pay) as List<Object?>;
      final want2 = s2 as List<Object?>;
      expect(at2.sublist(at2.length - 5), want2.sublist(want2.length - 5));
      expect(
        [for (final i in await f.installments(loan.id)) (i.seq, i.status, i.paidMinor)].take(2),
        [(1, 'paid', _total(insts[0])), (2, 'partial', insts[1].interestMinor + 2000)],
      );

      ok(await f.repo.deleteLastPayment(loan.id));
      tick();
      final at1 = await snapshot(loan, pay) as List<Object?>;
      final want1 = s1 as List<Object?>;
      expect(at1.sublist(at1.length - 5), want1.sublist(want1.length - 5));

      ok(await f.repo.deleteLastPayment(loan.id));
      final at0 = await snapshot(loan, pay) as List<Object?>;
      final want0 = s0 as List<Object?>;
      expect(at0.sublist(at0.length - 5), want0.sublist(want0.length - 5));
      expect([
        for (final i in await f.installments(loan.id)) (i.status, i.paidMinor),
      ], everyElement(('due', 0)));
      expect(await scheduledPrincipal(loan.id), 120000);
    });
  });

  group('deleteLastPayment', () {
    test('reverts the most recent payment only, never the disbursement', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id, disbursement: true)));
      final insts = await f.installments(loan.id);
      ok(await f.repo.payInstallment(loan.id, parts: _full(insts[0]), paidOn: '2027-01-01'));
      tick();
      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 500, principalMinor: 0),
          paidOn: '2027-02-01',
        ),
      );
      var rows = await f.installments(loan.id);
      expect(rows[1].status, 'partial');
      tick();

      ok(await f.repo.deleteLastPayment(loan.id));
      rows = await f.installments(loan.id);
      expect(rows[0].status, 'paid');
      expect(rows[1].status, 'due');
      expect(rows[1].paidMinor, 0);
      expect(await payments(loan.id), hasLength(1));
      expect((await live(loan.id)).where((t) => t.kind == 'expense'), hasLength(1));
      tick();

      ok(await f.repo.deleteLastPayment(loan.id));
      rows = await f.installments(loan.id);
      expect(rows[0].status, 'due');
      expect(rows[0].paidMinor, 0);
      expect((await reload(loan.id)).remainingPrincipalMinor, 120000);
      final txs = await live(loan.id);
      expect(txs, hasLength(1), reason: 'disbursement stays');
      expect(txs.single.toAccountId, pay.id);

      final none = await f.repo.deleteLastPayment(loan.id);
      expect(none, isA<Err<void>>());
      expect(await live(loan.id), hasLength(1));
    });

    test('reverting the payment that paid the loan reactivates it', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id, alreadyPaid: 11)));
      final last = (await f.installments(loan.id)).last;
      ok(await f.repo.payInstallment(loan.id, parts: _full(last), paidOn: '2027-12-01'));
      tick();
      ok(await f.repo.deleteLastPayment(loan.id));
      final reloaded = await reload(loan.id);
      expect(reloaded.status, LoanStatus.active);
      expect(reloaded.remainingPrincipalMinor, last.principalMinor);
      expect((await f.installments(loan.id)).last.status, 'due');
    });

    for (final mode in ExtraPaymentMode.values) {
      test('reverting an extra (${mode.name}) restores the schedule totals', () async {
        final pay = await f.newAccount('DOP');
        final loan = await newLoan(pay);
        final first = (await f.installments(loan.id)).first;
        ok(await f.repo.payInstallment(loan.id, parts: _full(first), paidOn: '2027-01-01'));
        tick();
        final before = await f.installments(loan.id);
        final remaining = (await reload(loan.id)).remainingPrincipalMinor;

        ok(await f.repo.payExtra(loan.id, principalMinor: 30000, mode: mode, paidOn: '2027-01-15'));
        tick();
        ok(await f.repo.deleteLastPayment(loan.id));

        final after = await f.installments(loan.id);
        expect(after.map((i) => i.status), before.map((i) => i.status));
        expect(after.first, before.first);
        expect((await reload(loan.id)).remainingPrincipalMinor, remaining);
        expect(await scheduledPrincipal(loan.id), remaining);
        for (var i = 1; i < after.length; i++) {
          expect((after[i].principalMinor - before[i].principalMinor).abs(), lessThanOrEqualTo(1));
          expect((after[i].interestMinor - before[i].interestMinor).abs(), lessThanOrEqualTo(1));
        }
        expect((await live(loan.id)).where((t) => t.kind == 'transfer'), hasLength(1));
      });
    }

    test('reverting a flat reduceTerm extra keeps the total interest', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(
        await f.repo.create(f.draft(paymentAccountId: pay.id, method: InterestMethod.flat)),
      );
      final before = await f.installments(loan.id);
      int interest(List<LoanInstallmentRow> l) => l.fold(0, (a, b) => a + b.interestMinor);

      ok(
        await f.repo.payExtra(
          loan.id,
          principalMinor: 50000,
          mode: ExtraPaymentMode.reduceTerm,
          paidOn: '2027-01-15',
        ),
      );
      expect(interest(await open(loan.id)), interest(before));
      tick();
      ok(await f.repo.deleteLastPayment(loan.id));
      final after = await f.installments(loan.id);
      expect(after.every((i) => i.status == 'due'), isTrue);
      expect(interest(after), interest(before));
      expect(await scheduledPrincipal(loan.id), 120000);
    });

    test('reverting a capped extra over a partial installment reopens it', () async {
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay);
      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 1200, principalMinor: 3800),
          paidOn: '2026-12-20',
        ),
      );
      tick();
      final before = await f.installments(loan.id);
      // Before the partial row's due date: a payoff with an overdue row is refused.
      ok(
        await f.repo.payExtra(
          loan.id,
          principalMinor: 999999,
          mode: ExtraPaymentMode.reduceTerm,
          paidOn: '2026-12-20',
        ),
      );
      expect((await reload(loan.id)).status, LoanStatus.paid);
      expect(await open(loan.id), isEmpty);
      tick();
      ok(await f.repo.deleteLastPayment(loan.id));
      final after = await f.installments(loan.id);
      expect(after.map((i) => i.status), before.map((i) => i.status));
      expect(after.first.paidMinor, 5000);
      expect((await reload(loan.id)).status, LoanStatus.active);
      expect(await scheduledPrincipal(loan.id), (await reload(loan.id)).remainingPrincipalMinor);
    });

    test('reverting a write-off reactivates the loan', () async {
      final pay = await f.newAccount('DOP');
      final loan = await newLoan(pay, direction: LoanDirection.receivable);
      ok(await f.repo.writeOff(loan.id));
      tick();
      ok(await f.repo.deleteLastPayment(loan.id));
      final reloaded = await reload(loan.id);
      expect(reloaded.status, LoanStatus.active);
      expect(reloaded.remainingPrincipalMinor, 120000);
      expect(await live(loan.id), isEmpty);
    });
  });
}
