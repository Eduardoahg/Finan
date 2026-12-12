import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:flutter_test/flutter_test.dart';

import 'loan_fixture.dart';

Map<String, String> _fieldErrors<T>(Result<T> r) => switch (r) {
  Err(failure: ValidationFailure(:final fieldErrors)) => fieldErrors,
  _ => throw StateError('Expected ValidationFailure, got $r'),
};

void main() {
  late LoanFixture f;

  setUp(() => f = LoanFixture(DateTime(2026, 12, 10, 9)));
  tearDown(() => f.close());

  Future<List<LoanPaymentRow>> payments(String loanId) =>
      (f.db.select(f.db.loanPayments)..where((p) => p.loanId.equals(loanId))).get();

  test('payInstallment bounds each part by what is left of it', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
    final inst = (await f.installments(loan.id)).first;
    expect(inst.interestMinor, greaterThan(0));

    // Same total as the installment, but principal above its own remaining:
    // it would mark the row paid while principal is still owed.
    final shifted = await f.repo.payInstallment(
      loan.id,
      parts: (
        feeMinor: 0,
        insuranceMinor: 0,
        interestMinor: 0,
        principalMinor: inst.principalMinor + inst.interestMinor,
      ),
      paidOn: '2027-01-03',
    );
    expect(_fieldErrors(shifted), contains('amount'));

    final interestTooHigh = await f.repo.payInstallment(
      loan.id,
      parts: (
        feeMinor: 0,
        insuranceMinor: 0,
        interestMinor: inst.interestMinor + 1,
        principalMinor: 0,
      ),
      paidOn: '2027-01-03',
    );
    expect(_fieldErrors(interestTooHigh), contains('amount'));

    final insuranceTooHigh = await f.repo.payInstallment(
      loan.id,
      parts: (feeMinor: 0, insuranceMinor: 1, interestMinor: 0, principalMinor: 0),
      paidOn: '2027-01-03',
    );
    expect(_fieldErrors(insuranceTooHigh), contains('amount'));
    expect(await payments(loan.id), isEmpty);

    // After paying the interest, only principal is left on the row.
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: (
          feeMinor: 0,
          insuranceMinor: 0,
          interestMinor: inst.interestMinor,
          principalMinor: 0,
        ),
        paidOn: '2027-01-03',
      ),
    );
    final again = await f.repo.payInstallment(
      loan.id,
      parts: (
        feeMinor: 0,
        insuranceMinor: 0,
        interestMinor: 1,
        principalMinor: inst.principalMinor - 1,
      ),
      paidOn: '2027-01-03',
    );
    expect(_fieldErrors(again), contains('amount'));
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: (
          feeMinor: 0,
          insuranceMinor: 0,
          interestMinor: 0,
          principalMinor: inst.principalMinor,
        ),
        paidOn: '2027-01-03',
      ),
    );
    expect((await f.installments(loan.id)).first.status, 'paid');
  });

  group('R25: per-part paid comes from the payment rows', () {
    Future<TransactionRow> tx(String id) =>
        (f.db.select(f.db.transactions)..where((t) => t.id.equals(id))).getSingle();

    Future<LoanPaymentRow> paymentRow(String id) =>
        (f.db.select(f.db.loanPayments)..where((p) => p.id.equals(id))).getSingle();

    test('principal-only partial, then the rest books interest as interest', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
      final inst = (await f.installments(loan.id)).first;
      final interest = inst.interestMinor;
      final principal = inst.principalMinor;

      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 5000),
          paidOn: '2027-01-03',
        ),
      );
      final restId = ok(
        await f.repo.payInstallment(
          loan.id,
          parts: (
            feeMinor: 0,
            insuranceMinor: 0,
            interestMinor: interest,
            principalMinor: principal - 5000,
          ),
          paidOn: '2027-01-03',
        ),
      );
      final rest = await paymentRow(restId);
      expect((await tx(rest.interestTxId!)).amountMinor, interest);
      expect((await tx(rest.principalTxId!)).amountMinor, principal - 5000);

      final rows = await f.installments(loan.id);
      expect(rows.first.status, 'paid');
      final openPrincipal = rows
          .where((r) => r.status == 'due')
          .fold<int>(0, (a, r) => a + r.principalMinor);
      final reloaded = (await f.repo.watchLoan(loan.id).first)!;
      expect(reloaded.remainingPrincipalMinor, openPrincipal);

      // Every other installment, the last one included, is payable in full.
      for (final r in rows.skip(1)) {
        ok(
          await f.repo.payInstallment(
            loan.id,
            parts: (
              feeMinor: r.feeMinor,
              insuranceMinor: 0,
              interestMinor: r.interestMinor,
              principalMinor: r.principalMinor,
            ),
            paidOn: '2027-01-03',
          ),
        );
      }
      expect((await f.repo.watchLoan(loan.id).first)!.status.name, 'paid');
    });

    test('deleteLastPayment restores the per-part state', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
      final inst = (await f.installments(loan.id)).first;
      final rest = (
        feeMinor: 0,
        insuranceMinor: 0,
        interestMinor: inst.interestMinor,
        principalMinor: inst.principalMinor - 5000,
      );
      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 5000),
          paidOn: '2027-01-03',
        ),
      );
      f.clock.current = f.clock.current.add(const Duration(minutes: 1));
      ok(await f.repo.payInstallment(loan.id, parts: rest, paidOn: '2027-01-03'));
      f.clock.current = f.clock.current.add(const Duration(minutes: 1));
      ok(await f.repo.deleteLastPayment(loan.id));

      final row = (await f.installments(loan.id)).first;
      expect(row.status, 'partial');
      expect(row.paidMinor, 5000);
      // Interest is still owed in full: a principal-heavier split is rejected.
      final wrong = await f.repo.payInstallment(
        loan.id,
        parts: (
          feeMinor: 0,
          insuranceMinor: 0,
          interestMinor: 0,
          principalMinor: inst.principalMinor - 4999,
        ),
        paidOn: '2027-01-03',
      );
      expect(_fieldErrors(wrong), contains('amount'));
      ok(await f.repo.payInstallment(loan.id, parts: rest, paidOn: '2027-01-03'));
      expect((await f.installments(loan.id)).first.status, 'paid');
    });
  });

  test('a late fee is stored on the payment but never counts toward the installment', () async {
    final pay = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
    final inst = (await f.installments(loan.id)).first;

    // Fee alone: recorded, installment untouched.
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: (feeMinor: 700, insuranceMinor: 0, interestMinor: 0, principalMinor: 0),
        paidOn: '2027-01-03',
      ),
    );
    var row = (await f.installments(loan.id)).first;
    expect(row.paidMinor, 0);
    expect(row.status, inst.status);

    // Interest + principal + fee: only the first two count.
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: (
          feeMinor: 99999,
          insuranceMinor: 0,
          interestMinor: inst.interestMinor,
          principalMinor: inst.principalMinor,
        ),
        paidOn: '2027-01-03',
      ),
    );
    row = (await f.installments(loan.id)).first;
    expect(row.paidMinor, inst.interestMinor + inst.principalMinor);
    expect(row.status, 'paid');
    final rows = await payments(loan.id);
    expect(rows.fold<int>(0, (a, p) => a + p.feeMinor), 700 + 99999);

    // Undo restores paidMinor symmetrically.
    ok(await f.repo.deleteLastPayment(loan.id));
    row = (await f.installments(loan.id)).first;
    expect(row.paidMinor, 0);
    ok(await f.repo.deleteLastPayment(loan.id));
    row = (await f.installments(loan.id)).first;
    expect(row.paidMinor, 0);
    expect(row.status, inst.status);
  });
}
