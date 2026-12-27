import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:flutter_test/flutter_test.dart';

import 'loan_fixture.dart';

/// Flat loans whose rate changes inside the open rows: undoing an extra
/// payment or a rate change gives back the interest of every row.
void main() {
  late LoanFixture f;

  setUp(() => f = LoanFixture(DateTime(2026, 12, 10, 9)));
  tearDown(() => f.close());

  void tick() => f.clock.current = f.clock.current.add(const Duration(minutes: 1));

  Future<List<(int, int, int, String)>> shape(String loanId) async => [
    for (final r in await f.installments(loanId))
      (r.seq, r.principalMinor, r.interestMinor, r.status),
  ];

  // 120000 at 12 %: 1200 a month on rows 2027-01-01 .. 2027-12-01.
  Future<Loan> flat({int principal = 120000}) async {
    final pay = await f.newAccount('DOP');
    final loan = ok(
      await f.repo.create(
        f.draft(paymentAccountId: pay.id, principal: principal, method: InterestMethod.flat),
      ),
    );
    tick();
    return loan;
  }

  // 24 % from the 2027-07-01 row (seq 7).
  Future<void> raise(Loan loan) async {
    ok(await f.repo.changeRate(loan.id, effectiveOn: '2027-06-15', rateBp: 2400));
    tick();
  }

  Future<void> extra(Loan loan, int minor, ExtraPaymentMode mode) async {
    ok(await f.repo.payExtra(loan.id, principalMinor: minor, mode: mode, paidOn: '2026-12-20'));
    tick();
  }

  Future<void> undoPayment(Loan loan) async {
    ok(await f.repo.deleteLastPayment(loan.id));
    tick();
  }

  for (final mode in ExtraPaymentMode.values) {
    // 100001 does not divide evenly: the first rows carry the remainders.
    for (final principal in [120000, 100001]) {
      test('${mode.name} of $principal: undo gives back every row', () async {
        final loan = await flat(principal: principal);
        final original = await shape(loan.id);
        await raise(loan);
        final raised = await shape(loan.id);

        await extra(loan, 20000, mode);
        await undoPayment(loan);
        expect(await shape(loan.id), raised);

        ok(await f.repo.undoLastRateChange(loan.id));
        expect(await shape(loan.id), original);
      });
    }
  }

  test('undoing a payoff gives back every row', () async {
    final loan = await flat();
    await raise(loan);
    final raised = await shape(loan.id);
    await extra(loan, 120000, ExtraPaymentMode.reduceTerm);
    await undoPayment(loan);
    expect(await shape(loan.id), raised);
  });

  test('a rate change keeps the interest of the dropped rows, and so does its undo', () async {
    final loan = await flat();
    await extra(loan, 20000, ExtraPaymentMode.reduceTerm);
    final shortened = await shape(loan.id);
    // Two rows dropped: their 2400 is spread over the ten that stay.
    expect(shortened.where((r) => r.$4 == 'due').map((r) => r.$3), List.filled(10, 1440));

    await raise(loan);
    expect((await shape(loan.id)).where((r) => r.$4 == 'due').map((r) => r.$3), [
      ...List.filled(6, 1440),
      ...List.filled(4, 2640),
    ]);

    ok(await f.repo.undoLastRateChange(loan.id));
    expect(await shape(loan.id), shortened);
  });

  test('undoing the second extra keeps what the first one moved', () async {
    final loan = await flat();
    await raise(loan);
    await extra(loan, 20000, ExtraPaymentMode.reduceTerm);
    final first = (await shape(loan.id)).map((r) => (r.$1, r.$3, r.$4)).toList();
    await extra(loan, 10000, ExtraPaymentMode.reduceTerm);
    await undoPayment(loan);
    expect((await shape(loan.id)).map((r) => (r.$1, r.$3, r.$4)).toList(), first);
  });
}
