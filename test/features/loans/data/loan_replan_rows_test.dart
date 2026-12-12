import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:flutter_test/flutter_test.dart';

import 'loan_fixture.dart';

/// Rows left by an extra payment and by undoing it (review round 2).
void main() {
  late LoanFixture f;

  setUp(() => f = LoanFixture(DateTime(2026, 12, 10, 9)));
  tearDown(() => f.close());

  void tick() => f.clock.current = f.clock.current.add(const Duration(minutes: 1));

  /// No interest: 12 installments of 100.00 (120 000 minor in all).
  Future<Loan> noInterestLoan() async {
    final pay = await f.newAccount('DOP');
    return ok(
      await f.repo.create(
        f.draft(paymentAccountId: pay.id, rateBp: 0, method: InterestMethod.none),
      ),
    );
  }

  Future<List<LoanInstallmentRow>> live(String loanId) async => [
    for (final r in await f.installments(loanId))
      if (r.deletedAt == null) r,
  ];

  test('watchRecordedParts sums installment payments per installment', () async {
    final loan = await noInterestLoan();
    final first = (await live(loan.id)).first;
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 4000),
        paidOn: '2026-12-10',
      ),
    );
    tick();
    ok(
      await f.repo.payExtra(
        loan.id,
        principalMinor: 1000,
        mode: ExtraPaymentMode.reduceTerm,
        paidOn: '2026-12-10',
      ),
    );
    final parts = await f.repo.watchRecordedParts(loan.id).first;
    expect(parts, {
      first.id: (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 4000),
    });
  });

  test('rows an extra leaves with nothing owed become paid; undo reopens them', () async {
    final loan = await noInterestLoan();
    // 5 minor left over 12 rows: the last 7 would owe 0.
    ok(
      await f.repo.payExtra(
        loan.id,
        principalMinor: 119995,
        mode: ExtraPaymentMode.lowerInstallment,
        paidOn: '2026-12-10',
      ),
    );
    final rows = await live(loan.id);
    expect([for (final r in rows) r.principalMinor], [1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0]);
    expect([for (final r in rows.skip(5)) r.status], everyElement('paid'));
    expect([for (final r in rows.take(5)) r.status], everyElement('due'));

    // The next payment goes to the first row that owes something.
    tick();
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 1),
        paidOn: '2026-12-10',
      ),
    );
    expect((await live(loan.id)).first.status, 'paid');

    tick();
    ok(await f.repo.deleteLastPayment(loan.id));
    tick();
    ok(await f.repo.deleteLastPayment(loan.id));
    final restored = await live(loan.id);
    expect([for (final r in restored) r.status], everyElement('due'));
    expect(restored.fold<int>(0, (a, r) => a + r.principalMinor), 120000);
  });

  test('undoing an extra never leaves a row below what was paid on it', () async {
    final loan = await noInterestLoan();
    // A: rows 9-12 dropped, row 8 cut to 30.00.
    ok(
      await f.repo.payExtra(
        loan.id,
        principalMinor: 47000,
        mode: ExtraPaymentMode.reduceTerm,
        paidOn: '2026-12-10',
      ),
    );
    tick();
    // Row 1 gets 99.00 of its 100.00.
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 9900),
        paidOn: '2026-12-10',
      ),
    );
    tick();
    // B reaches into row 1, then is undone: rows 1-8 are rebuilt.
    ok(
      await f.repo.payExtra(
        loan.id,
        principalMinor: 63050,
        mode: ExtraPaymentMode.reduceTerm,
        paidOn: '2026-12-10',
      ),
    );
    tick();
    ok(await f.repo.deleteLastPayment(loan.id));

    final rows = await live(loan.id);
    final rebuilt = rows.take(8).toList();
    // Row 1 is never set below the 99.00 already paid on it; the rest of
    // the 730.00 goes to rows 2-8.
    expect(rebuilt.first.principalMinor, greaterThanOrEqualTo(9900));
    expect(rebuilt.every((r) => r.principalMinor >= r.paidMinor), isTrue);
    expect(rebuilt.fold<int>(0, (a, r) => a + r.principalMinor), 73000);
    final open = [
      for (final r in rows)
        if (r.status == 'due' || r.status == 'partial') r,
    ];
    final owed = open.fold<int>(0, (a, r) => a + r.principalMinor - r.paidMinor);
    final reloaded = (await f.repo.watchLoan(loan.id).first)!;
    expect(reloaded.remainingPrincipalMinor, 73000 - 9900);
    expect(owed, reloaded.remainingPrincipalMinor);

    // The oldest open row accepts exactly what is left of it.
    tick();
    final next = open.first;
    ok(
      await f.repo.payInstallment(
        loan.id,
        parts: (
          feeMinor: 0,
          insuranceMinor: 0,
          interestMinor: 0,
          principalMinor: next.principalMinor - next.paidMinor,
        ),
        paidOn: '2026-12-10',
      ),
    );
    expect((await live(loan.id)).firstWhere((r) => r.id == next.id).status, 'paid');
  });
}
