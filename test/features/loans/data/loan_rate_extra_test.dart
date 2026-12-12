import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/loans/domain/amortization.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_charges.dart';
import 'package:flutter_test/flutter_test.dart';

import 'loan_fixture.dart';

/// Extra payments, undo and edits on loans whose rate changed after creation.
void main() {
  late LoanFixture f;

  setUp(() => f = LoanFixture(DateTime(2026, 12, 10, 9)));
  tearDown(() => f.close());

  void tick() => f.clock.current = f.clock.current.add(const Duration(minutes: 1));

  Future<List<(int, int, int, String)>> shape(String loanId) async => [
    for (final r in await f.installments(loanId))
      (r.seq, r.principalMinor, r.interestMinor, r.status),
  ];

  PlannedInstallment planned(LoanInstallmentRow r) => PlannedInstallment(
    seq: r.seq,
    dueOn: r.dueOn,
    principalMinor: r.principalMinor,
    interestMinor: r.interestMinor,
  );

  int principalLeft(List<LoanInstallmentRow> rows) => rows
      .where((r) => r.status == 'due' || r.status == 'partial')
      .fold<int>(0, (a, r) => a + r.principalMinor);

  Map<String, String> fieldErrors<T>(Result<T> r) => switch (r) {
    Err(failure: final ValidationFailure v) => v.fieldErrors,
    _ => throw StateError('Expected a ValidationFailure, got $r'),
  };

  /// French or flat loan, 120000 over 12 months from 2026-02-01, at 12 %,
  /// moved to 24 % from 2026-01-15 (every row is on the new rate).
  Future<Loan> repricedLoan(InterestMethod method) async {
    final pay = await f.newAccount('DOP');
    final loan = ok(
      await f.repo.create(f.draft(paymentAccountId: pay.id, startOn: '2026-01-01', method: method)),
    );
    tick();
    ok(await f.repo.changeRate(loan.id, effectiveOn: '2026-01-15', rateBp: 2400));
    tick();
    return loan;
  }

  group('extra payment after a rate change', () {
    for (final mode in ExtraPaymentMode.values) {
      test('french ${mode.name}: open rows use the rate in force; undo is exact', () async {
        final loan = await repricedLoan(InterestMethod.french);
        final before = await f.installments(loan.id);
        final beforeShape = await shape(loan.id);

        ok(await f.repo.payExtra(loan.id, principalMinor: 20000, mode: mode, paidOn: '2026-01-20'));
        final after = await f.installments(loan.id);
        final open = after.where((r) => r.status == 'due').toList();
        expect(principalLeft(after), 100000);
        expect(
          open.first.interestMinor,
          Amortization.periodInterest(
            balanceMinor: 100000,
            rateBp: 2400,
            frequency: LoanFrequency.monthly,
          ),
        );
        final expected = Amortization.replan(
          open: [for (final r in before) planned(r)],
          remainingPrincipalMinor: 100000,
          rateBp: 2400,
          method: InterestMethod.french,
          frequency: LoanFrequency.monthly,
          mode: mode,
        );
        expect(
          [for (final r in open) (r.seq, r.principalMinor, r.interestMinor)],
          [for (final p in expected) (p.seq, p.principalMinor, p.interestMinor)],
        );

        tick();
        ok(await f.repo.deleteLastPayment(loan.id));
        expect(await shape(loan.id), beforeShape);
      });
    }

    test('flat reduceTerm: undo restores the interest stored on the rows', () async {
      final loan = await repricedLoan(InterestMethod.flat);
      final beforeShape = await shape(loan.id);
      // 24 % on 120000: 2400 a month on every row.
      expect(beforeShape.every((r) => r.$3 == 2400), isTrue);

      ok(
        await f.repo.payExtra(
          loan.id,
          principalMinor: 20000,
          mode: ExtraPaymentMode.reduceTerm,
          paidOn: '2026-01-20',
        ),
      );
      final after = await f.installments(loan.id);
      expect(principalLeft(after), 100000);
      // Flat interest is fixed: what the dropped rows carried moves onto the kept ones.
      final interest = after
          .where((r) => r.status == 'due')
          .fold<int>(0, (a, r) => a + r.interestMinor);
      expect(interest, 12 * 2400);

      tick();
      ok(await f.repo.deleteLastPayment(loan.id));
      expect(await shape(loan.id), beforeShape);
    });

    test('combined installment + extra: open rows priced at the new rate', () async {
      final loan = await repricedLoan(InterestMethod.french);
      final first = (await f.installments(loan.id)).first;
      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: (
            feeMinor: 0,
            insuranceMinor: 0,
            interestMinor: first.interestMinor,
            principalMinor: first.principalMinor,
          ),
          paidOn: '2026-02-01',
          extraPrincipalMinor: 20000,
        ),
      );
      final remaining = 120000 - first.principalMinor - 20000;
      final after = await f.installments(loan.id);
      expect(after.first.status, 'paid');
      expect(principalLeft(after), remaining);
      final open = after.where((r) => r.status == 'due').toList();
      expect(
        open.first.interestMinor,
        Amortization.periodInterest(
          balanceMinor: remaining,
          rateBp: 2400,
          frequency: LoanFrequency.monthly,
        ),
      );

      tick();
      ok(await f.repo.deleteLastPayment(loan.id));
      final undone = await f.installments(loan.id);
      expect(undone.first.status, 'paid');
      final back = undone.where((r) => r.status == 'due').toList();
      expect(back, hasLength(11));
      expect(principalLeft(undone), 120000 - first.principalMinor);
      expect(
        back.first.interestMinor,
        Amortization.periodInterest(
          balanceMinor: 120000 - first.principalMinor,
          rateBp: 2400,
          frequency: LoanFrequency.monthly,
        ),
      );
    });
  });

  group('interest-only principal payments', () {
    Future<Loan> interestOnly() async {
      final pay = await f.newAccount('DOP');
      // Rows 2027-01-01, 02-01 and 03-01 at 200000 (20 % a month on 1000000).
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

    test('extra keeps overdue rows; later rows change; undo restores them', () async {
      final loan = await interestOnly();
      tick();
      ok(
        await f.repo.payExtra(
          loan.id,
          principalMinor: 100000,
          mode: ExtraPaymentMode.reduceTerm,
          paidOn: '2027-02-15',
        ),
      );
      expect((await f.installments(loan.id)).map((r) => r.interestMinor), [200000, 200000, 180000]);

      tick();
      ok(await f.repo.deleteLastPayment(loan.id));
      expect((await f.installments(loan.id)).map((r) => r.interestMinor), [200000, 200000, 200000]);
    });

    test('an unscheduled principal payment also leaves overdue rows alone', () async {
      final loan = await interestOnly();
      tick();
      ok(await f.repo.recordUnscheduled(loan.id, principalMinor: 100000, paidOn: '2027-01-10'));
      expect((await f.installments(loan.id)).map((r) => r.interestMinor), [200000, 180000, 180000]);
    });

    test('recordUnscheduled refuses interest on an interest-only loan', () async {
      final loan = await interestOnly();
      final r = await f.repo.recordUnscheduled(
        loan.id,
        principalMinor: 100000,
        interestMinor: 500,
        paidOn: '2027-01-10',
      );
      expect(fieldErrors(r), contains('interest'));
      expect(await f.allTransactions(), isEmpty);
    });
  });

  group('editing a loan with rate changes', () {
    test('a terms rewrite is refused until the rate changes are undone', () async {
      final loan = await repricedLoan(InterestMethod.french);
      final edited = f
          .draft(paymentAccountId: loan.paymentAccountId, startOn: '2026-01-01')
          .copyWith(id: loan.id, termCount: 24);
      final beforeShape = await shape(loan.id);

      final refused = await f.repo.update(edited);
      expect(fieldErrors(refused), contains('terms'));
      expect(await shape(loan.id), beforeShape);

      ok(await f.repo.undoLastRateChange(loan.id));
      tick();
      ok(await f.repo.update(edited));
      expect(await f.installments(loan.id), hasLength(24));
    });

    test('an edit that does not rewrite the terms still works', () async {
      final loan = await repricedLoan(InterestMethod.french);
      final beforeShape = await shape(loan.id);
      final renamed = f
          .draft(paymentAccountId: loan.paymentAccountId, startOn: '2026-01-01', name: 'Carro')
          .copyWith(id: loan.id);
      final saved = ok(await f.repo.update(renamed));
      expect(saved.name, 'Carro');
      expect(await shape(loan.id), beforeShape);
    });
  });

  group('real cost after extra payments', () {
    for (final mode in ExtraPaymentMode.values) {
      test('${mode.name}: rows left to pay plus what the extra paid', () async {
        final pay = await f.newAccount('DOP');
        final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
        tick();
        ok(
          await f.repo.payExtra(
            loan.id,
            principalMinor: 30000,
            feeMinor: 900,
            mode: mode,
            paidOn: '2026-12-20',
          ),
        );
        final rows = await f.repo.watchInstallments(loan.id).first;
        final payments = await f.repo.watchPayments(loan.id).first;
        final cost = LoanCharges.realCost(
          loan: (await f.repo.watchLoan(loan.id).first)!,
          installments: rows,
          payments: payments,
        );
        final scheduled = rows
            .where((r) => r.status != InstallmentStatus.skipped)
            .fold<int>(0, (a, r) => a + r.principalMinor + r.interestMinor + r.insuranceMinor);
        expect(cost!.totalToPayMinor, scheduled + 30000 + 900);
        // Every unit of principal is paid exactly once.
        final principal = rows
            .where((r) => r.status != InstallmentStatus.skipped)
            .fold<int>(0, (a, r) => a + r.principalMinor);
        expect(principal + 30000, 120000);
      });
    }
  });
}
