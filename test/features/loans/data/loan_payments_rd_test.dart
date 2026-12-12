import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_charges.dart';
import 'package:finan_app/features/loans/domain/loan_terms_extra.dart';
import 'package:finan_app/features/loans/domain/payment_split.dart';
import 'package:flutter_test/flutter_test.dart';

import 'loan_fixture.dart';

void main() {
  late LoanFixture f;

  setUp(() => f = LoanFixture(DateTime(2026, 12, 10, 9)));
  tearDown(() => f.close());

  const life = LoanInsuranceDraft(
    kind: InsuranceKind.life,
    label: 'Vida',
    amountMinor: 150000,
    effectiveOn: '2026-12-01',
  );

  Future<List<TransactionRow>> live(String loanId) => (f.db.select(
    f.db.transactions,
  )..where((t) => t.loanId.equals(loanId) & t.deletedAt.isNull())).get();

  Future<List<LoanPaymentRow>> livePayments(String loanId) =>
      (f.db.select(f.db.loanPayments)
            ..where((p) => p.loanId.equals(loanId) & p.deletedAt.isNull())
            ..orderBy([(p) => OrderingTerm.asc(p.createdAt), (p) => OrderingTerm.asc(p.id)]))
          .get();

  Future<String> categoryName(String? id) async =>
      (await (f.db.select(f.db.categories)..where((c) => c.id.equals(id!))).getSingle()).name;

  SplitParts parts(LoanInstallmentRow i, {int fee = 0}) => (
    feeMinor: fee,
    insuranceMinor: i.insuranceMinor,
    interestMinor: i.interestMinor,
    principalMinor: i.principalMinor,
  );

  test('installment with insurance and late fee writes four movements', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(
      await f.repo.create(f.draft(paymentAccountId: pay.id).copyWith(insurances: [life])),
    );
    final inst = (await f.installments(loan.id)).first;
    ok(await f.repo.payInstallment(loan.id, parts: parts(inst, fee: 5000), paidOn: '2027-01-03'));

    final txs = await live(loan.id);
    expect(txs, hasLength(4));
    final byKind = {for (final t in txs) '${t.kind}-${t.amountMinor}': t};
    expect(byKind['transfer-${inst.principalMinor}'], isNotNull);
    final insurance = byKind['expense-150000']!;
    expect(await categoryName(insurance.categoryId), 'Seguros');
    final fee = byKind['expense-5000']!;
    expect(await categoryName(fee.categoryId), 'Intereses y comisiones');
    expect(byKind['expense-${inst.interestMinor}'], isNotNull);

    final row = (await f.installments(loan.id)).first;
    expect(row.paidMinor, inst.principalMinor + inst.interestMinor + 150000);
    expect(row.status, 'paid');
    final p = (await livePayments(loan.id)).single;
    expect(p.insuranceTxId, insurance.id);
    expect(p.feeTxId, fee.id);
    expect(p.insuranceMinor, 150000);
    expect(p.feeMinor, 5000);
  });

  test('receivable late fee is income; insurance is refused', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(
      await f.repo.create(f.draft(paymentAccountId: pay.id, direction: LoanDirection.receivable)),
    );
    final inst = (await f.installments(loan.id)).first;
    final bad = await f.repo.payInstallment(
      loan.id,
      parts: (
        feeMinor: 0,
        insuranceMinor: 100,
        interestMinor: inst.interestMinor,
        principalMinor: inst.principalMinor,
      ),
      paidOn: '2027-01-03',
    );
    expect(bad, isA<Err<String>>());
    ok(await f.repo.payInstallment(loan.id, parts: parts(inst, fee: 700), paidOn: '2027-01-03'));
    final feeTx = (await live(loan.id)).firstWhere((t) => t.amountMinor == 700);
    expect(feeTx.kind, 'income');
  });

  test('partial late payment: charged late fees come back per installment', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(
      await f.repo.create(f.draft(paymentAccountId: pay.id).copyWith(insurances: [life])),
    );
    final inst = (await f.installments(loan.id)).first;
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: (feeMinor: 5000, insuranceMinor: 150000, interestMinor: 0, principalMinor: 0),
        paidOn: '2027-01-20',
      ),
    );
    var mid = (await f.installments(loan.id)).first;
    expect(mid.status, 'partial');
    expect(mid.paidMinor, 150000);
    expect(await f.repo.watchChargedLateFees(loan.id).first, {inst.id: 5000});

    // The sheet proposes only what is not charged yet.
    final loanEntity = (await f.repo.watchLoan(loan.id).first)!;
    final installment = (await f.repo.watchInstallments(loan.id).first).first;
    final proposal = LoanCharges.lateFee(
      loan: loanEntity.copyWith(
        lateFeeKind: LateFeeKind.fixed,
        lateFeeMinor: 5000,
        lateGraceDays: 0,
      ),
      installment: installment,
      pendingMinor: 1000,
      paidOn: '2027-01-20',
      alreadyChargedMinor: 5000,
    );
    expect(proposal.amountMinor, 0);

    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: (
          feeMinor: 2000,
          insuranceMinor: 0,
          interestMinor: inst.interestMinor,
          principalMinor: inst.principalMinor,
        ),
        paidOn: '2027-01-21',
      ),
    );
    mid = (await f.installments(loan.id)).first;
    expect(mid.status, 'paid');
    expect(mid.paidMinor, inst.principalMinor + inst.interestMinor + 150000);
    expect(await f.repo.watchChargedLateFees(loan.id).first, {inst.id: 7000});
  });

  Future<Loan> interestOnlyLoan(String payId) async => ok(
    await f.repo.create(
      f.draft(
        paymentAccountId: payId,
        principal: 1000000,
        rateBp: 24000,
        method: InterestMethod.interestOnly,
        termCount: null,
      ),
    ),
  );

  test('interest-only: combined payment writes two payments and recalculates interest', () async {
    final pay = await f.newAccount('DOP');
    final loan = await interestOnlyLoan(pay.id);
    final rows = await f.installments(loan.id);
    expect(rows.first.interestMinor, 200000);
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 200000, principalMinor: 0),
        paidOn: '2027-01-03',
        extraPrincipalMinor: 100000,
      ),
    );
    final payments = await livePayments(loan.id);
    expect(payments.map((p) => p.kind), ['installment', 'extra']);
    expect(payments.last.principalMinor, 100000);
    expect((await f.repo.watchLoan(loan.id).first)!.remainingPrincipalMinor, 900000);

    final after = await f.installments(loan.id);
    expect(after.first.status, 'paid');
    expect(after.first.interestMinor, 200000);
    final open = after.where((r) => r.status == 'due' && r.paidMinor == 0);
    expect(open, isNotEmpty);
    expect(open.every((r) => r.interestMinor == 180000), isTrue);
  });

  test('undoing a combined payment twice restores everything', () async {
    final pay = await f.newAccount('DOP');
    final loan = await interestOnlyLoan(pay.id);
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 200000, principalMinor: 0),
        paidOn: '2027-01-03',
        extraPrincipalMinor: 100000,
        extraFeeMinor: 30000,
      ),
    );
    expect(await live(loan.id), hasLength(3));

    ok(await f.repo.deleteLastPayment(loan.id));
    expect((await livePayments(loan.id)).map((p) => p.kind), ['installment']);
    expect((await f.repo.watchLoan(loan.id).first)!.remainingPrincipalMinor, 1000000);
    expect((await f.installments(loan.id)).first.status, 'paid');

    ok(await f.repo.deleteLastPayment(loan.id));
    expect(await livePayments(loan.id), isEmpty);
    expect(await live(loan.id), isEmpty);
    final rows = await f.installments(loan.id);
    expect(rows.every((r) => r.status == 'due' && r.paidMinor == 0), isTrue);
    expect(rows.every((r) => r.interestMinor == 200000), isTrue);
  });

  test('term loan: undoing the combined extra keeps the paid installment paid', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
    final inst = (await f.installments(loan.id)).first;
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: parts(inst),
        paidOn: '2027-01-03',
        extraPrincipalMinor: 20000,
      ),
    );
    ok(await f.repo.deleteLastPayment(loan.id));
    expect((await f.installments(loan.id)).first.status, 'paid');
    expect(
      (await f.repo.watchLoan(loan.id).first)!.remainingPrincipalMinor,
      120000 - inst.principalMinor,
    );
  });

  test('payExtra with a penalty writes an expense in Intereses y comisiones', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
    ok(
      await f.repo.payExtra(
        loan.id,
        principalMinor: 10000,
        mode: ExtraPaymentMode.reduceTerm,
        paidOn: '2027-01-03',
        feeMinor: 300,
      ),
    );
    final txs = await live(loan.id);
    final fee = txs.singleWhere((t) => t.kind == 'expense');
    expect(fee.amountMinor, 300);
    expect(await categoryName(fee.categoryId), 'Intereses y comisiones');
    expect((await livePayments(loan.id)).single.feeMinor, 300);
    ok(await f.repo.deleteLastPayment(loan.id));
    expect(await live(loan.id), isEmpty);
  });

  test('cross-currency payment with insurance: account movements add up', () async {
    final pay = await f.newAccount('USD');
    final loan = ok(
      await f.repo.create(f.draft(paymentAccountId: pay.id).copyWith(insurances: [life])),
    );
    final inst = (await f.installments(loan.id)).first;
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: parts(inst, fee: 5000),
        paidOn: '2027-01-03',
        accountAmountMinor: 4321,
      ),
    );
    final txs = await live(loan.id);
    expect(txs, hasLength(4));
    final sum = txs.where((t) => t.accountId == pay.id).fold<int>(0, (a, t) => a + t.amountMinor);
    expect(sum, 4321);
  });

  test('cross-currency combined payment splits the account amount between both', () async {
    final pay = await f.newAccount('USD');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
    final inst = (await f.installments(loan.id)).first;
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: parts(inst),
        paidOn: '2027-01-03',
        accountAmountMinor: 5000,
        extraPrincipalMinor: 20000,
      ),
    );
    final txs = await live(loan.id);
    final sum = txs.where((t) => t.accountId == pay.id).fold<int>(0, (a, t) => a + t.amountMinor);
    expect(sum, 5000);
  });

  test('extra beyond the remaining principal is refused and nothing is written', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
    final inst = (await f.installments(loan.id)).first;
    final r = await f.repo.payInstallment(
      loan.id,
      parts: parts(inst),
      paidOn: '2027-01-03',
      extraPrincipalMinor: 999999999,
    );
    expect(r, isA<Err<String>>());
    expect(await livePayments(loan.id), isEmpty);
    expect(await live(loan.id), isEmpty);
  });

  test('combined extra is created strictly after its installment payment', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
    final before = await f.installments(loan.id);
    final inst = before.first;
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: parts(inst),
        paidOn: '2027-01-03',
        extraPrincipalMinor: 20000,
      ),
    );
    final payments = await livePayments(loan.id);
    expect(payments.map((p) => p.kind), ['installment', 'extra']);
    expect(payments.last.createdAt, greaterThan(payments.first.createdAt));

    ok(await f.repo.deleteLastPayment(loan.id));
    expect((await livePayments(loan.id)).single.kind, 'installment');
    ok(await f.repo.deleteLastPayment(loan.id));
    expect(await livePayments(loan.id), isEmpty);
    expect(await live(loan.id), isEmpty);
    final after = await f.installments(loan.id);
    expect(after.map((r) => (r.status, r.paidMinor)), before.map((r) => (r.status, r.paidMinor)));
    expect(after.fold<int>(0, (a, r) => a + r.principalMinor), 120000);
    expect((await f.repo.watchLoan(loan.id).first)!.remainingPrincipalMinor, 120000);
  });
}
