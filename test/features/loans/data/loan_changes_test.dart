import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/features/loans/domain/amortization.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_schedule_changes.dart';
import 'package:finan_app/features/loans/domain/loan_terms_extra.dart';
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
    effectiveOn: '2026-01-01',
  );

  /// Pays the oldest open installment in full (what is left of it).
  Future<void> payOldest(String loanId, {String paidOn = '2026-12-02'}) async {
    final inst = (await f.installments(loanId))
        .firstWhere((i) => i.status == 'due' || i.status == 'partial');
    expect(inst.paidMinor, 0, reason: 'payOldest only pays untouched rows');
    ok(
      await f.repo.payInstallment(
        loanId,
        parts: (
          feeMinor: 0,
          insuranceMinor: inst.insuranceMinor,
          interestMinor: inst.interestMinor,
          principalMinor: inst.principalMinor,
        ),
        paidOn: paidOn,
      ),
    );
  }

  Future<List<(int, int, int, int, String)>> shape(String loanId) async => [
    for (final r in await f.installments(loanId))
      (r.seq, r.principalMinor, r.interestMinor, r.insuranceMinor, r.status),
  ];

  group('rate changes', () {
    Future<Loan> frenchLoan(String payId) async =>
        ok(await f.repo.create(f.draft(paymentAccountId: payId, startOn: '2026-01-01')));

    test('french: paid and partial rows stay, the rest is rebuilt, principal adds up', () async {
      final pay = await f.newAccount('DOP');
      final loan = await frenchLoan(pay.id);
      for (var i = 0; i < 3; i++) {
        await payOldest(loan.id);
      }
      final fourth = (await f.installments(loan.id))[3];
      ok(
        await f.repo.payInstallment(
          loan.id,
          parts: (
            feeMinor: 0,
            insuranceMinor: 0,
            interestMinor: fourth.interestMinor,
            principalMinor: 0,
          ),
          paidOn: '2026-12-02',
        ),
      );
      final before = await f.installments(loan.id);
      expect(before[3].status, 'partial');

      ok(await f.repo.changeRate(loan.id, effectiveOn: '2026-05-15', rateBp: 2400));

      final after = await f.installments(loan.id);
      for (var i = 0; i < 4; i++) {
        expect(after[i].principalMinor, before[i].principalMinor, reason: 'row ${i + 1}');
        expect(after[i].interestMinor, before[i].interestMinor, reason: 'row ${i + 1}');
        expect(after[i].paidMinor, before[i].paidMinor, reason: 'row ${i + 1}');
        expect(after[i].status, before[i].status, reason: 'row ${i + 1}');
      }
      // Row 5 (2026-06-01) is the first one on the new rate.
      final balance = after.skip(4).fold<int>(0, (a, r) => a + r.principalMinor);
      expect(
        after[4].interestMinor,
        Amortization.periodInterest(
          balanceMinor: balance,
          rateBp: 2400,
          frequency: LoanFrequency.monthly,
        ),
      );
      expect(after[4].interestMinor, isNot(before[4].interestMinor));
      final total = after.fold<int>(0, (a, r) => a + r.principalMinor);
      expect(total, 120000);
      final rates = await f.repo.watchRateChanges(loan.id).first;
      expect(rates.single.rateBp, 2400);
      expect(rates.single.effectiveOn, '2026-05-15');
    });

    test('undo restores the exact previous installments', () async {
      final pay = await f.newAccount('DOP');
      final loan = await frenchLoan(pay.id);
      for (var i = 0; i < 3; i++) {
        await payOldest(loan.id);
      }
      final before = await shape(loan.id);

      ok(await f.repo.changeRate(loan.id, effectiveOn: '2026-05-15', rateBp: 2400));
      expect(await shape(loan.id), isNot(before));
      ok(await f.repo.undoLastRateChange(loan.id));

      expect(await shape(loan.id), before);
      expect(await f.repo.watchRateChanges(loan.id).first, isEmpty);
    });

    test('undo of two chained changes goes back one step at a time', () async {
      final pay = await f.newAccount('DOP');
      final loan = await frenchLoan(pay.id);
      final original = await shape(loan.id);
      ok(await f.repo.changeRate(loan.id, effectiveOn: '2026-04-15', rateBp: 1800));
      final first = await shape(loan.id);
      ok(await f.repo.changeRate(loan.id, effectiveOn: '2026-08-15', rateBp: 600));
      ok(await f.repo.undoLastRateChange(loan.id));
      expect(await shape(loan.id), first);
      ok(await f.repo.undoLastRateChange(loan.id));
      expect(await shape(loan.id), original);
    });

    test('undo is exact on awkward amounts, terms and rates', () async {
      final pay = await f.newAccount('DOP');
      for (final (principal, term, rate) in [
        (1234567, 7, 1337),
        (999999, 36, 2575),
        (100003, 11, 899),
      ]) {
        final loan = ok(
          await f.repo.create(
            f.draft(
              paymentAccountId: pay.id,
              principal: principal,
              termCount: term,
              rateBp: rate,
              startOn: '2026-01-01',
            ),
          ),
        );
        await payOldest(loan.id);
        final before = await shape(loan.id);
        ok(await f.repo.changeRate(loan.id, effectiveOn: '2026-03-15', rateBp: rate + 777));
        ok(await f.repo.undoLastRateChange(loan.id));
        expect(await shape(loan.id), before, reason: '$principal/$term/$rate');
      }
    });

    test('undo is exact when every row is open and when the old rate was 0', () async {
      final pay = await f.newAccount('DOP');
      for (final rate in [1337, 0]) {
        final loan = ok(
          await f.repo.create(
            f.draft(
              paymentAccountId: pay.id,
              principal: 1234567,
              termCount: 7,
              rateBp: rate,
              startOn: '2026-01-01',
            ),
          ),
        );
        final before = await shape(loan.id);
        ok(await f.repo.changeRate(loan.id, effectiveOn: '2026-01-15', rateBp: 2999));
        expect(await shape(loan.id), isNot(before));
        ok(await f.repo.undoLastRateChange(loan.id));
        expect(await shape(loan.id), before, reason: 'rate $rate');
      }
    });

    test('undo is refused once a later installment has a payment', () async {
      final pay = await f.newAccount('DOP');
      final loan = await frenchLoan(pay.id);
      for (var i = 0; i < 4; i++) {
        await payOldest(loan.id);
      }
      ok(await f.repo.changeRate(loan.id, effectiveOn: '2026-05-15', rateBp: 2400));
      await payOldest(loan.id); // row 5, after the change
      final before = await shape(loan.id);

      final r = await f.repo.undoLastRateChange(loan.id);
      expect(r, isA<Err<void>>());
      expect((r as Err<void>).failure, isA<ValidationFailure>());
      expect(await shape(loan.id), before);
      expect(await f.repo.watchRateChanges(loan.id).first, hasLength(1));
    });

    test('undo with nothing to undo is NotFound', () async {
      final pay = await f.newAccount('DOP');
      final loan = await frenchLoan(pay.id);
      final r = await f.repo.undoLastRateChange(loan.id);
      expect((r as Err<void>).failure, isA<NotFoundFailure>());
    });

    test('loan without interest, early date and repeated day are refused', () async {
      final pay = await f.newAccount('DOP');
      final none = ok(
        await f.repo.create(
          f.draft(
            paymentAccountId: pay.id,
            method: InterestMethod.none,
            rateBp: 0,
            startOn: '2026-01-01',
          ),
        ),
      );
      final r = await f.repo.changeRate(none.id, effectiveOn: '2026-05-15', rateBp: 1200);
      expect((r as Err<void>).failure, isA<ValidationFailure>());

      final loan = await frenchLoan(pay.id);
      final early = await f.repo.changeRate(loan.id, effectiveOn: '2025-12-31', rateBp: 1500);
      expect((early as Err<void>).failure, isA<ValidationFailure>());
      final bad = await f.repo.changeRate(loan.id, effectiveOn: '2026-13-40', rateBp: 1500);
      expect((bad as Err<void>).failure, isA<ValidationFailure>());

      ok(await f.repo.changeRate(loan.id, effectiveOn: '2026-05-15', rateBp: 1500));
      final again = await f.repo.changeRate(loan.id, effectiveOn: '2026-05-15', rateBp: 1800);
      expect((again as Err<void>).failure, isA<ValidationFailure>());
      final older = await f.repo.changeRate(loan.id, effectiveOn: '2026-03-15', rateBp: 1800);
      expect((older as Err<void>).failure, isA<ValidationFailure>());
      expect(await f.repo.watchRateChanges(loan.id).first, hasLength(1));
    });

    test('flat: only open rows get the new interest', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(
        await f.repo.create(
          f.draft(paymentAccountId: pay.id, method: InterestMethod.flat, startOn: '2026-01-01'),
        ),
      );
      await payOldest(loan.id);
      final before = await f.installments(loan.id);
      ok(await f.repo.changeRate(loan.id, effectiveOn: '2026-02-15', rateBp: 2400));
      final after = await f.installments(loan.id);
      expect(after[0].interestMinor, before[0].interestMinor);
      expect(after[1].interestMinor, before[1].interestMinor * 2);
      expect(after.fold<int>(0, (a, r) => a + r.principalMinor), 120000);
    });

    test('flat undo restores every row when the total does not divide evenly', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(
        await f.repo.create(
          f.draft(
            paymentAccountId: pay.id,
            principal: 100003,
            termCount: 7,
            rateBp: 1337,
            method: InterestMethod.flat,
            startOn: '2026-01-01',
          ),
        ),
      );
      final before = await shape(loan.id);
      expect(before.map((r) => r.$3).toSet().length, greaterThan(1), reason: 'needs remainders');
      ok(await f.repo.changeRate(loan.id, effectiveOn: '2026-01-15', rateBp: 2999));
      expect(await shape(loan.id), isNot(before));
      ok(await f.repo.undoLastRateChange(loan.id));
      expect(await shape(loan.id), before);
    });

    test('change dated before paid rows leaves them alone; undo is refused', () async {
      final pay = await f.newAccount('DOP');
      final loan = await frenchLoan(pay.id);
      for (var i = 0; i < 3; i++) {
        await payOldest(loan.id);
      }
      final before = await f.installments(loan.id);
      ok(await f.repo.changeRate(loan.id, effectiveOn: '2026-01-15', rateBp: 2400));
      final after = await f.installments(loan.id);
      for (var i = 0; i < 3; i++) {
        expect(after[i].principalMinor, before[i].principalMinor);
        expect(after[i].interestMinor, before[i].interestMinor);
        expect(after[i].status, 'paid');
      }
      expect(after.fold<int>(0, (a, r) => a + r.principalMinor), 120000);
      final r = await f.repo.undoLastRateChange(loan.id);
      expect((r as Err<void>).failure, isA<ValidationFailure>());
      expect(await f.repo.watchRateChanges(loan.id).first, hasLength(1));
    });

    test('french at rate 0 spreads principal evenly without interest', () async {
      final pay = await f.newAccount('DOP');
      final loan = await frenchLoan(pay.id);
      ok(await f.repo.changeRate(loan.id, effectiveOn: '2026-01-15', rateBp: 0));
      final rows = await f.installments(loan.id);
      expect(rows.every((r) => r.interestMinor == 0), isTrue);
      expect(rows.fold<int>(0, (a, r) => a + r.principalMinor), 120000);
    });

    test('interest-only: open rows use the rate in force on their date', () async {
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
      // Rows: 2027-01-01, 02-01, 03-01 at 200000.
      ok(await f.repo.changeRate(loan.id, effectiveOn: '2027-01-15', rateBp: 12000));
      final rows = await f.installments(loan.id);
      expect(rows.map((r) => r.interestMinor), [200000, 100000, 100000]);
      ok(await f.repo.undoLastRateChange(loan.id));
      expect((await f.installments(loan.id)).map((r) => r.interestMinor), [200000, 200000, 200000]);
    });
  });

  group('insurance', () {
    Future<Loan> insuredLoan(String payId) async => ok(
      await f.repo.create(
        f.draft(paymentAccountId: payId, startOn: '2026-01-01').copyWith(insurances: [life]),
      ),
    );

    test('changeInsuranceAmount from a date reprices only open unpaid rows from then on', () async {
      final pay = await f.newAccount('DOP');
      final loan = await insuredLoan(pay.id);
      for (var i = 0; i < 6; i++) {
        await payOldest(loan.id);
      }
      final old = (await f.repo.watchInsurances(loan.id).first).single;

      ok(await f.repo.changeInsuranceAmount(old.id, amountMinor: 165000, fromOn: '2026-07-01'));

      final rows = await f.installments(loan.id);
      // Rows 1-6 are paid (6 is the 2026-07-01 one): intact.
      expect(rows.take(6).map((r) => r.insuranceMinor), everyElement(150000));
      expect(rows.skip(6).map((r) => r.insuranceMinor), everyElement(165000));
      final insurances = await f.repo.watchInsurances(loan.id).first;
      expect(insurances, hasLength(2));
      expect(insurances.firstWhere((i) => i.id == old.id).endsOn, '2026-07-01');
      expect(insurances.firstWhere((i) => i.id != old.id).amountMinor, 165000);
    });

    test('editing the term keeps the end dates of a changed insurance', () async {
      final pay = await f.newAccount('DOP');
      final loan = await insuredLoan(pay.id);
      final old = (await f.repo.watchInsurances(loan.id).first).single;
      ok(await f.repo.changeInsuranceAmount(old.id, amountMinor: 165000, fromOn: '2026-07-01'));
      final stored = await f.repo.watchInsurances(loan.id).first;
      ok(
        await f.repo.update(
          f
              .draft(paymentAccountId: pay.id, startOn: '2026-01-01', termCount: 10)
              .copyWith(
                id: loan.id,
                insurances: [
                  for (final i in stored)
                    LoanInsuranceDraft(
                      kind: i.kind,
                      label: i.label,
                      amountMinor: i.amountMinor,
                      effectiveOn: i.effectiveOn,
                      endsOn: i.endsOn,
                    ),
                ],
              ),
        ),
      );
      final rows = [
        for (final r in await f.installments(loan.id))
          if (r.deletedAt == null) r,
      ];
      expect(rows, hasLength(10));
      for (final r in rows) {
        expect(r.insuranceMinor, r.dueOn.compareTo('2026-07-01') >= 0 ? 165000 : 150000);
      }
      final after = await f.repo.watchInsurances(loan.id).first;
      expect(after.where((i) => i.endsOn == '2026-07-01'), hasLength(1));
    });

    test('rows before the date keep the old amount when they are still open', () async {
      final pay = await f.newAccount('DOP');
      final loan = await insuredLoan(pay.id);
      final old = (await f.repo.watchInsurances(loan.id).first).single;
      ok(await f.repo.changeInsuranceAmount(old.id, amountMinor: 165000, fromOn: '2026-07-01'));
      final rows = await f.installments(loan.id);
      for (final r in rows) {
        expect(r.insuranceMinor, r.dueOn.compareTo('2026-07-01') >= 0 ? 165000 : 150000);
      }
    });

    test('endInsurance zeroes open rows from the end date', () async {
      final pay = await f.newAccount('DOP');
      final loan = await insuredLoan(pay.id);
      final ins = (await f.repo.watchInsurances(loan.id).first).single;
      ok(await f.repo.endInsurance(ins.id, endsOn: '2026-09-01'));
      for (final r in await f.installments(loan.id)) {
        expect(r.insuranceMinor, r.dueOn.compareTo('2026-09-01') >= 0 ? 0 : 150000);
      }
    });

    test('addInsurance charges open rows from its date', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(
        await f.repo.create(f.draft(paymentAccountId: pay.id, startOn: '2026-01-01')),
      );
      ok(
        await f.repo.addInsurance(
          loan.id,
          const LoanInsuranceDraft(
            kind: InsuranceKind.fire,
            amountMinor: 5000,
            effectiveOn: '2026-10-01',
          ),
        ),
      );
      for (final r in await f.installments(loan.id)) {
        expect(r.insuranceMinor, r.dueOn.compareTo('2026-10-01') >= 0 ? 5000 : 0);
      }
    });

    test('invalid insurance edits are refused', () async {
      final pay = await f.newAccount('DOP');
      final loan = await insuredLoan(pay.id);
      final ins = (await f.repo.watchInsurances(loan.id).first).single;
      final zero = await f.repo.changeInsuranceAmount(ins.id, amountMinor: 0, fromOn: '2026-07-01');
      expect((zero as Err<void>).failure, isA<ValidationFailure>());
      final early = await f.repo.endInsurance(ins.id, endsOn: '2026-01-01');
      expect((early as Err<void>).failure, isA<ValidationFailure>());
      final missing = await f.repo.endInsurance('nope', endsOn: '2026-09-01');
      expect((missing as Err<void>).failure, isA<NotFoundFailure>());
    });
  });

  group('interest-only generation', () {
    /// Created "in January" (rows through 2026-04-01), then the clock moves on.
    Future<Loan> openEnded({int principal = 1000000}) async {
      f.clock.current = DateTime(2026, 1, 1, 9);
      final loan = ok(
        await f.repo.create(
          f.draft(
            principal: principal,
            rateBp: 24000,
            method: InterestMethod.interestOnly,
            termCount: null,
            startOn: '2026-01-01',
          ),
        ),
      );
      f.clock.current = DateTime(2026, 12, 10, 9);
      return loan;
    }

    test('tops up through today + 90 days; second call creates nothing', () async {
      final loan = await openEnded();
      final created = (await f.installments(loan.id)).length;
      expect(created, 3); // 2026-02-01 .. 2026-04-01

      final n = await f.repo.ensureInterestOnlyInstallments(today: '2026-12-10');
      final rows = await f.installments(loan.id);
      expect(rows.first.dueOn, '2026-02-01');
      expect(rows.last.dueOn, '2027-03-01');
      expect(rows.map((r) => r.seq), [for (var i = 1; i <= rows.length; i++) i]);
      expect(n, rows.length - created);
      expect(rows.map((r) => r.dueOn).toSet(), hasLength(rows.length));
      expect(rows.every((r) => r.interestMinor == 20000 * 10 && r.principalMinor == 0), isTrue);

      expect(await f.repo.ensureInterestOnlyInstallments(today: '2026-12-10'), 0);
      expect(await f.installments(loan.id), hasLength(rows.length));
    });

    test('a loan with nothing to create keeps its updatedAt and syncState', () async {
      await openEnded();
      // Second loan created "today": it already reaches the horizon.
      f.clock.current = DateTime(2026, 12, 10, 9);
      final second = ok(
        await f.repo.create(
          f.draft(
            principal: 1000000,
            rateBp: 24000,
            method: InterestMethod.interestOnly,
            termCount: null,
            startOn: '2026-12-01',
          ),
        ),
      );
      Future<LoanRow> row() =>
          (f.db.select(f.db.loans)..where((l) => l.id.equals(second.id))).getSingle();
      final before = await row();
      final rowsBefore = (await f.installments(second.id)).length;
      f.clock.current = DateTime(2026, 12, 12, 9);
      expect(await f.repo.ensureInterestOnlyInstallments(today: '2026-12-10'), greaterThan(0));
      final after = await row();
      expect(await f.installments(second.id), hasLength(rowsBefore));
      expect(after.updatedAt, before.updatedAt);
      expect(after.syncState, before.syncState);
    });

    test('later today adds the next rows; paid loans and others are left alone', () async {
      final open = await openEnded();
      final french = ok(await f.repo.create(f.draft(startOn: '2026-01-01')));
      await f.repo.ensureInterestOnlyInstallments(today: '2026-12-10');
      final frenchRows = (await f.installments(french.id)).length;
      final before = (await f.installments(open.id)).length;

      final n = await f.repo.ensureInterestOnlyInstallments(today: '2027-02-10');
      expect(n, 2); // 2027-04-01 and 2027-05-01 (<= 2027-05-11)
      expect(await f.installments(open.id), hasLength(before + 2));
      expect(await f.installments(french.id), hasLength(frenchRows));
    });

    test('generated rows use the rate in force and the live insurance', () async {
      final loan = await openEnded();
      ok(await f.repo.changeRate(loan.id, effectiveOn: '2026-12-15', rateBp: 12000));
      ok(
        await f.repo.addInsurance(
          loan.id,
          const LoanInsuranceDraft(
            kind: InsuranceKind.life,
            amountMinor: 700,
            effectiveOn: '2026-12-01',
          ),
        ),
      );
      await f.repo.ensureInterestOnlyInstallments(today: '2026-12-10');
      final rows = await f.installments(loan.id);
      for (final r in rows) {
        expect(
          r.interestMinor,
          r.dueOn.compareTo('2026-12-15') > 0 ? 10000 * 10 : 20000 * 10,
          reason: r.dueOn,
        );
        expect(r.insuranceMinor, r.dueOn.compareTo('2026-12-01') >= 0 ? 700 : 0, reason: r.dueOn);
      }
    });

    test('a paid-off loan does not get new rows', () async {
      final pay = await f.newAccount('DOP');
      final loan = ok(
        await f.repo.create(
          f.draft(
            paymentAccountId: pay.id,
            principal: 100000,
            rateBp: 24000,
            method: InterestMethod.interestOnly,
            termCount: null,
          ),
        ),
      );
      ok(await f.repo.recordUnscheduled(loan.id, principalMinor: 100000, paidOn: '2026-12-05'));
      final before = (await f.installments(loan.id)).length;
      expect(await f.repo.ensureInterestOnlyInstallments(today: '2027-06-10'), 0);
      expect(await f.installments(loan.id), hasLength(before));
    });
  });

  group('LoanScheduleChanges.rateFor', () {
    LoanRateChange c(String on, int bp) =>
        LoanRateChange(id: on, loanId: 'l', effectiveOn: on, rateBp: bp);

    test('last change strictly before the due date, else the loan rate', () {
      final changes = [c('2026-05-01', 1800), c('2026-09-01', 900)];
      expect(LoanScheduleChanges.rateFor('2026-04-01', 1200, changes), 1200);
      expect(LoanScheduleChanges.rateFor('2026-05-01', 1200, changes), 1200);
      expect(LoanScheduleChanges.rateFor('2026-05-02', 1200, changes), 1800);
      expect(LoanScheduleChanges.rateFor('2026-09-02', 1200, changes), 900);
      expect(LoanScheduleChanges.rateFor('2026-09-02', 1200, const []), 1200);
    });
  });
}
