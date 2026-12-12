import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/loans/domain/amortization.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:flutter_test/flutter_test.dart';

import 'loan_fixture.dart';

/// Rate changes dated inside the open rows, payoffs with overdue rows and
/// interest-only repricing after a rate change.
void main() {
  late LoanFixture f;

  setUp(() => f = LoanFixture(DateTime(2026, 12, 10, 9)));
  tearDown(() => f.close());

  void tick() => f.clock.current = f.clock.current.add(const Duration(minutes: 1));

  Future<List<(int, int, int, String)>> shape(String loanId) async => [
    for (final r in await f.installments(loanId))
      (r.seq, r.principalMinor, r.interestMinor, r.status),
  ];

  Map<String, String> fieldErrors<T>(Result<T> r) => switch (r) {
    Err(failure: final ValidationFailure v) => v.fieldErrors,
    _ => throw StateError('Expected a ValidationFailure, got $r'),
  };

  int interest(int balance, int rateBp) => Amortization.periodInterest(
    balanceMinor: balance,
    rateBp: rateBp,
    frequency: LoanFrequency.monthly,
  );

  Future<LoanStatus> status(String loanId) async => (await f.repo.watchLoan(loanId).first)!.status;

  group('extra payment with a rate change dated inside the open rows', () {
    // Default loan: 120000 at 12 %, rows 2027-01-01 .. 2027-12-01. The change
    // to 24 % on 2027-06-15 applies from the 2027-07-01 row (seq 7).
    Future<Loan> midChangeLoan(InterestMethod method) async {
      final pay = await f.newAccount('DOP');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id, method: method)));
      tick();
      ok(await f.repo.changeRate(loan.id, effectiveOn: '2027-06-15', rateBp: 2400));
      tick();
      return loan;
    }

    for (final mode in ExtraPaymentMode.values) {
      test('french ${mode.name}: each side of the change keeps its rate; undo is exact', () async {
        final loan = await midChangeLoan(InterestMethod.french);
        final beforeShape = await shape(loan.id);

        ok(await f.repo.payExtra(loan.id, principalMinor: 20000, mode: mode, paidOn: '2026-12-20'));
        final open = [
          for (final r in await f.installments(loan.id))
            if (r.status == 'due') r,
        ];
        expect(open.fold<int>(0, (a, r) => a + r.principalMinor), 100000);
        expect(open.any((r) => r.dueOn.compareTo('2027-06-15') > 0), isTrue);
        var balance = 100000;
        for (final r in open) {
          final rate = r.dueOn.compareTo('2027-06-15') > 0 ? 2400 : 1200;
          expect(r.interestMinor, interest(balance, rate), reason: 'seq ${r.seq}');
          balance -= r.principalMinor;
        }

        tick();
        ok(await f.repo.deleteLastPayment(loan.id));
        expect(await shape(loan.id), beforeShape);
      });
    }

    test('flat reduceTerm: undo restores the totals exactly', () async {
      final loan = await midChangeLoan(InterestMethod.flat);
      final before = await f.installments(loan.id);
      int sum(List<LoanInstallmentRow> rows, int Function(LoanInstallmentRow) part) =>
          rows.where((r) => r.status != 'skipped').fold<int>(0, (a, r) => a + part(r));

      ok(
        await f.repo.payExtra(
          loan.id,
          principalMinor: 20000,
          mode: ExtraPaymentMode.reduceTerm,
          paidOn: '2026-12-20',
        ),
      );
      tick();
      ok(await f.repo.deleteLastPayment(loan.id));
      final after = await f.installments(loan.id);
      expect(after.where((r) => r.status == 'due'), hasLength(12));
      expect(sum(after, (r) => r.principalMinor), sum(before, (r) => r.principalMinor));
      expect(sum(after, (r) => r.interestMinor), sum(before, (r) => r.interestMinor));
    });
  });

  group('a payoff never forgives overdue rows', () {
    // Rows 2027-01-01, 02-01 and 03-01 at 200000 (20 % a month on 1000000).
    Future<Loan> interestOnly() async {
      final pay = await f.newAccount('DOP');
      return ok(
        await f.repo.create(
          f.draft(
            paymentAccountId: pay.id,
            principal: 1000000,
            rateBp: 24000,
            method: InterestMethod.interestOnly,
            termCount: null,
          ),
        ),
      );
    }

    test('interest-only: refused while a row is overdue, allowed once it is paid', () async {
      final loan = await interestOnly();
      final beforeShape = await shape(loan.id);
      tick();
      final refused = await f.repo.payExtra(
        loan.id,
        principalMinor: 1000000,
        mode: ExtraPaymentMode.reduceTerm,
        paidOn: '2027-01-15',
      );
      expect(fieldErrors(refused), contains('amount'));
      expect(await f.allTransactions(), isEmpty);
      expect(await shape(loan.id), beforeShape);
      expect(await status(loan.id), LoanStatus.active);

      final unscheduled = await f.repo.recordUnscheduled(
        loan.id,
        principalMinor: 1000000,
        paidOn: '2027-01-15',
      );
      expect(fieldErrors(unscheduled), contains('amount'));
      expect(await f.allTransactions(), isEmpty);

      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 200000, principalMinor: 0),
          paidOn: '2027-01-15',
        ),
      );
      tick();
      ok(
        await f.repo.payExtra(
          loan.id,
          principalMinor: 1000000,
          mode: ExtraPaymentMode.reduceTerm,
          paidOn: '2027-01-15',
        ),
      );
      expect(await status(loan.id), LoanStatus.paid);
      expect((await f.installments(loan.id)).map((r) => r.status), ['paid', 'skipped', 'skipped']);
    });

    test('french: a payoff extra with an overdue row is refused', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
      final beforeShape = await shape(loan.id);
      tick();
      final refused = await f.repo.payExtra(
        loan.id,
        principalMinor: 120000,
        mode: ExtraPaymentMode.reduceTerm,
        paidOn: '2027-02-15',
      );
      expect(fieldErrors(refused), contains('amount'));
      expect(await f.allTransactions(), isEmpty);
      expect(await shape(loan.id), beforeShape);
    });

    test('french: a combined payment of the only overdue row plus a payoff is allowed', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
      final first = (await f.installments(loan.id)).first;
      tick();
      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: (
            feeMinor: 0,
            insuranceMinor: 0,
            interestMinor: first.interestMinor,
            principalMinor: first.principalMinor,
          ),
          paidOn: '2027-01-15',
          extraPrincipalMinor: 120000 - first.principalMinor,
        ),
      );
      expect(await status(loan.id), LoanStatus.paid);
      final rows = await f.installments(loan.id);
      expect(rows.first.status, 'paid');
      expect(rows.skip(1).every((r) => r.status == 'skipped'), isTrue);
    });

    test('french: a combined payment that leaves the overdue row partial is refused', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
      final first = (await f.installments(loan.id)).first;
      tick();
      final refused = await f.repo.payInstallment(
        loan.id,
        parts: (
          feeMinor: 0,
          insuranceMinor: 0,
          interestMinor: 0,
          principalMinor: first.principalMinor,
        ),
        paidOn: '2027-01-15',
        extraPrincipalMinor: 120000 - first.principalMinor,
      );
      expect(fieldErrors(refused), contains('amount'));
      expect(await f.allTransactions(), isEmpty);
    });
  });

  group('interest-only rate change after a principal extra', () {
    test('overdue rows keep their interest; undo restores the rows exactly', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(
        await f.repo.create(
          f.draft(
            paymentAccountId: pay.id,
            principal: 1000000,
            rateBp: 24000,
            method: InterestMethod.interestOnly,
            termCount: null,
          ),
        ),
      );
      tick();
      ok(
        await f.repo.payExtra(
          loan.id,
          principalMinor: 100000,
          mode: ExtraPaymentMode.reduceTerm,
          paidOn: '2027-01-15',
        ),
      );
      final beforeShape = await shape(loan.id);
      expect(beforeShape.map((r) => r.$3), [200000, 180000, 180000]);

      tick();
      ok(await f.repo.changeRate(loan.id, effectiveOn: '2027-01-20', rateBp: 12000));
      expect((await f.installments(loan.id)).map((r) => r.interestMinor), [
        200000,
        interest(900000, 12000),
        interest(900000, 12000),
      ]);

      tick();
      ok(await f.repo.undoLastRateChange(loan.id));
      expect(await shape(loan.id), beforeShape);
    });
  });
}
