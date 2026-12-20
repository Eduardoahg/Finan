import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/seed.dart';
import 'package:finan_app/core/utils/deterministic_ids.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/loans/domain/card_plan_kind.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sync_test_helpers.dart';
import 'two_devices.dart';

/// What the app writes by itself (recurring occurrences, card plan
/// installments, interest-only rows) on two devices of one account: never
/// twice, and never over something the user did.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late TwoDevices two;
  Device a() => two.a;
  Device b() => two.b;

  // Far ahead: the seed stamps its rows with the real clock, and a stamp past
  // the test's time would lift every later one.
  setUp(() {
    two = TwoDevices(DateTime(2040, 12, 10, 9), seederA: const Seeder(userId: userId));
  });
  tearDown(() => two.close());

  Future<void> expectSame() async {
    expect(await a().balances(), await b().balances());
    for (final table in ['transactions', 'loans', 'loan_installments', 'loan_payments']) {
      List<Object?> view(List<Map<String, Object?>> rows) => [
        for (final r in rows)
          {...r}
            ..remove('server_updated_at')
            ..remove('created_at'),
      ];
      expect(
        view(await localRows(a().db, table)),
        view(await localRows(b().db, table)),
        reason: table,
      );
    }
  }

  group('card plan', () {
    const today = '2041-01-20';
    final due = DateTime(2041, 1, 20, 9);
    late String loanId;
    late String firstInstallment;
    late LoanDraft draft;

    /// An installment purchase on a card, created on A and synced to B. Its
    /// first installment falls due before [today].
    setUp(() async {
      final card = ok(
        await a().accounts.save(
          Account(
            id: '',
            name: 'Visa',
            type: AccountType.creditCard,
            currencyCode: 'DOP',
            openingBalanceMinor: 0,
            openingDate: DateTime(2040),
            statementDay: 15,
            paymentDueDay: 5,
          ),
        ),
      );
      final category = (await a().db.select(a().db.categories).get()).firstWhere(
        (c) => c.kind == 'expense',
      );
      draft = LoanDraft(
        name: 'Plan',
        direction: LoanDirection.payable,
        currencyCode: 'DOP',
        principalMinor: 120000,
        interestRateBp: 2400,
        interestMethod: InterestMethod.french,
        termCount: 6,
        frequency: LoanFrequency.monthly,
        startOn: '2040-12-01',
        paymentAccountId: card.id,
        cardAccountId: card.id,
        cardPlanKind: CardPlanKind.installmentPurchase,
        purchaseCategoryId: category.id,
      );
      final loan = ok(await a().loans.create(draft));
      loanId = loan.id;
      draft = draft.copyWith(id: loanId);
      firstInstallment = DeterministicIds.installment(loanId, 1);
      await two.settle();
      two.at(due);
    });

    Future<LoanInstallmentRow> installment(Device d) => (d.db.select(
      d.db.loanInstallments,
    )..where((i) => i.id.equals(firstInstallment))).getSingle();

    for (final bFirst in [false, true]) {
      test('both devices post the same due installment once (B first: $bFirst)', () async {
        expect(await a().loans.postDueCardPlanInstallments(today: today), 1);
        final expected = await a().balances();
        expect(await b().loans.postDueCardPlanInstallments(today: today), 1);

        await two.settle(bFirst: bFirst);

        for (final d in [a(), b()]) {
          expect(await d.livePayments(), hasLength(1));
          // The purchase, one transfer and one interest expense.
          expect(await d.liveTransactions(), hasLength(3));
          expect(await d.balances(), expected);
          final categories = await (d.db.select(
            d.db.categories,
          )..where((c) => c.name.equals('Intereses y cargos de tarjeta'))).get();
          expect(categories, hasLength(1));
        }
        await expectSame();
      });

      test('paid by hand on A, automatically on B: the hand payment stays '
          '(B first: $bFirst)', () async {
        final row = await installment(a());
        final byHand = ok(
          await a().loans.payInstallment(
            loanId,
            parts: (
              feeMinor: 500,
              insuranceMinor: 0,
              interestMinor: row.interestMinor,
              principalMinor: row.principalMinor,
            ),
            paidOn: '2041-01-18',
          ),
        );
        final expected = await a().balances();
        expect(await b().loans.postDueCardPlanInstallments(today: today), 1);

        await two.settle(bFirst: bFirst);

        for (final d in [a(), b()]) {
          expect((await d.livePayments()).map((p) => p.id), [byHand]);
          expect(await d.balances(), expected);
          expect((await installment(d)).status, 'paid');
          expect(await d.loans.postDueCardPlanInstallments(today: today), 0);
        }
        await expectSame();
      });

      test('part paid by hand on A, automatically on B: only the part stays '
          '(B first: $bFirst)', () async {
        ok(
          await a().loans.payInstallment(
            loanId,
            parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 0, principalMinor: 1000),
            paidOn: '2041-01-18',
          ),
        );
        final expected = await a().balances();
        await b().loans.postDueCardPlanInstallments(today: today);

        await two.settle(bFirst: bFirst);

        for (final d in [a(), b()]) {
          expect(await d.livePayments(), hasLength(1));
          expect(await d.balances(), expected);
          expect((await installment(d)).paidMinor, 1000);
        }
        await expectSame();
      });

      test('undone by the user on A, posted late on B: stays undone (B first: $bFirst)', () async {
        final before = await a().balances();
        await a().loans.postDueCardPlanInstallments(today: today);
        two.at(due.add(const Duration(minutes: 5)));
        ok(await a().loans.deleteLastPayment(loanId));
        await b().loans.postDueCardPlanInstallments(today: today);

        await two.settle(bFirst: bFirst);

        for (final d in [a(), b()]) {
          expect(await d.livePayments(), isEmpty);
          expect(await d.balances(), before);
          expect((await installment(d)).autoPostSkipped, isTrue);
          expect(await d.loans.postDueCardPlanInstallments(today: today), 0);
        }
        await expectSame();
      });

      test('plan deleted on A, posted late on B: nothing stays (B first: $bFirst)', () async {
        ok(await a().loans.delete(loanId));
        await b().loans.postDueCardPlanInstallments(today: today);

        await two.settle(bFirst: bFirst);

        for (final d in [a(), b()]) {
          expect(await d.livePayments(), isEmpty);
          expect(await d.liveTransactions(), isEmpty);
        }
        await expectSame();
      });
    }

    test('an installment reset by an edit on A counts the payment B already posted', () async {
      // The edit rewrites A's unpaid row with a newer stamp than B's posting.
      await a().db.customUpdate(
        'UPDATE loan_installments SET updated_at = ?, sync_state = 1 WHERE id = ?',
        variables: [Variable<int>(a().clock.nowUtcMs()), Variable<String>(firstInstallment)],
        updates: {a().db.loanInstallments},
      );
      await b().loans.postDueCardPlanInstallments(today: today);
      final expected = await b().balances();
      await two.settle(bFirst: true);
      expect((await installment(a())).status, 'due');

      await a().loans.postDueCardPlanInstallments(today: today);
      await b().loans.postDueCardPlanInstallments(today: today);
      await two.settle();

      for (final d in [a(), b()]) {
        expect(await d.livePayments(), hasLength(1));
        expect(await d.balances(), expected);
        expect((await installment(d)).status, 'paid');
      }
      await expectSame();
    });

    test('a hand payment that completes an automatic one keeps both', () async {
      await b().loans.postDueCardPlanInstallments(today: today);
      // The edit made on A raised the installment before B's posting arrived.
      await a().db.customUpdate(
        'UPDATE loan_installments SET interest_minor = interest_minor + 700, updated_at = ?, '
        'sync_state = 1 WHERE id = ?',
        variables: [Variable<int>(a().clock.nowUtcMs()), Variable<String>(firstInstallment)],
        updates: {a().db.loanInstallments},
      );
      await two.settle(bFirst: true);
      await a().loans.postDueCardPlanInstallments(today: today);
      expect((await installment(a())).status, 'partial');
      final byHand = ok(
        await a().loans.payInstallment(
          loanId,
          parts: (feeMinor: 0, insuranceMinor: 0, interestMinor: 700, principalMinor: 0),
          paidOn: today,
        ),
      );
      await two.settle();

      for (final d in [a(), b()]) {
        expect(
          (await d.livePayments()).map((p) => p.id),
          unorderedEquals([byHand, DeterministicIds.installmentPayment(firstInstallment)]),
        );
        expect((await installment(d)).status, 'paid');
      }
      await expectSame();
    });

    /// The user undoes the last payment on [d] and then changes the term.
    Future<void> undoAndEdit(Device d, DateTime at, {required int termCount}) async {
      two.at(at);
      ok(await d.loans.deleteLastPayment(loanId));
      two.at(at.add(const Duration(minutes: 1)));
      ok(await d.loans.update(draft.copyWith(termCount: termCount)));
    }

    test('a plan edited after undoing its payment keeps posting by itself', () async {
      await a().loans.postDueCardPlanInstallments(today: today);
      await undoAndEdit(a(), due.add(const Duration(minutes: 5)), termCount: 4);
      expect(await a().loans.postDueCardPlanInstallments(today: today), 1);
      // Undone and edited once more.
      await undoAndEdit(a(), due.add(const Duration(minutes: 10)), termCount: 3);

      two.at(DateTime(2041, 5, 20, 9));
      expect(await a().loans.postDueCardPlanInstallments(today: '2041-05-20'), 3);

      expect(await a().livePayments(), hasLength(3));
      expect((await a().balances()).values, everyElement(lessThanOrEqualTo(0)));
      final loan = await (a().db.select(a().db.loans)).getSingle();
      expect(loan.status, 'paid');
      await two.settle();
      expect(await b().loans.postDueCardPlanInstallments(today: '2041-05-20'), 0);
      await expectSame();
    });

    for (final bFirst in [false, true]) {
      for (final bKnowsPayment in [false, true]) {
        test('undone and edited on A while B has the old state: posted once with the new terms '
            '(B first: $bFirst, B knows the payment: $bKnowsPayment)', () async {
          await a().loans.postDueCardPlanInstallments(today: today);
          if (bKnowsPayment) await two.settle();
          await undoAndEdit(a(), due.add(const Duration(minutes: 5)), termCount: 4);
          await b().loans.postDueCardPlanInstallments(today: today);

          await two.settle(bFirst: bFirst);
          await b().loans.postDueCardPlanInstallments(today: today);
          await a().loans.postDueCardPlanInstallments(today: today);
          await two.settle(bFirst: bFirst);

          for (final d in [a(), b()]) {
            final row = await installment(d);
            final payment = (await d.livePayments()).single;
            expect(payment.principalMinor, row.principalMinor);
            expect(payment.interestMinor, row.interestMinor);
            expect(row.status, 'paid');
            expect(await d.liveTransactions(), hasLength(3));
            expect(await d.loans.postDueCardPlanInstallments(today: today), 0);
          }
          await expectSame();
        });
      }
    }

    for (final bFirst in [false, true]) {
      test('after an undo and an edit, paid by hand on A and automatically on B: '
          'the hand payment stays (B first: $bFirst)', () async {
        await a().loans.postDueCardPlanInstallments(today: today);
        await undoAndEdit(a(), due.add(const Duration(minutes: 5)), termCount: 4);
        await two.settle();
        final row = await installment(a());
        final byHand = ok(
          await a().loans.payInstallment(
            loanId,
            parts: (
              feeMinor: 0,
              insuranceMinor: 0,
              interestMinor: row.interestMinor,
              principalMinor: row.principalMinor,
            ),
            paidOn: today,
          ),
        );
        final expected = await a().balances();
        expect(await b().loans.postDueCardPlanInstallments(today: today), 1);

        await two.settle(bFirst: bFirst);

        for (final d in [a(), b()]) {
          expect((await d.livePayments()).map((p) => p.id), [byHand]);
          expect(await d.balances(), expected);
        }
        await expectSame();
      });
    }

    /// [d] has not received the state of the first installment yet.
    Future<void> forgetInstallmentState(Device d) => d.db.customUpdate(
      "UPDATE loan_installments SET auto_post_skipped = 0, paid_minor = 0, status = 'due' "
      'WHERE id = ?',
      variables: [Variable<String>(firstInstallment)],
      updates: {d.db.loanInstallments},
    );

    test('a payment undone on A is not posted on B before its installment arrives', () async {
      await a().loans.postDueCardPlanInstallments(today: today);
      two.at(due.add(const Duration(minutes: 5)));
      ok(await a().loans.deleteLastPayment(loanId));
      await two.settle();
      await forgetInstallmentState(b());

      expect(await b().loans.postDueCardPlanInstallments(today: today), 0);
      expect(await b().livePayments(), isEmpty);
    });

    test('an automatic payment voided for a hand one is not posted again', () async {
      final row = await installment(a());
      final byHand = ok(
        await a().loans.payInstallment(
          loanId,
          parts: (
            feeMinor: 0,
            insuranceMinor: 0,
            interestMinor: row.interestMinor,
            principalMinor: row.principalMinor,
          ),
          paidOn: '2041-01-18',
        ),
      );
      await b().loans.postDueCardPlanInstallments(today: today);
      // B uploads first: otherwise the server never sees its payment.
      await two.settle(bFirst: true);
      await forgetInstallmentState(b());

      expect(await b().loans.postDueCardPlanInstallments(today: today), 0);
      expect((await b().livePayments()).map((p) => p.id), [byHand]);
    });

    for (final bFirst in [false, true]) {
      test('undoing the hand payment that completed an automatic one keeps the automatic one '
          '(B first: $bFirst)', () async {
        await b().loans.postDueCardPlanInstallments(today: today);
        ok(await a().loans.changeRate(loanId, effectiveOn: '2040-12-01', rateBp: 3600));
        await two.settle(bFirst: true);
        await a().loans.postDueCardPlanInstallments(today: today);
        await two.settle();
        final auto = (await a().livePayments()).single;
        final applied = auto.principalMinor + auto.interestMinor;
        final before = await a().balances();
        final row = await installment(a());
        expect((row.status, row.paidMinor), ('partial', applied));
        final rest = (
          feeMinor: 0,
          insuranceMinor: 0,
          // The higher rate moved part of the principal to interest.
          interestMinor: row.principalMinor + row.interestMinor - applied,
          principalMinor: 0,
        );
        two.at(due.add(const Duration(minutes: 5)));
        ok(await a().loans.payInstallment(loanId, parts: rest, paidOn: today));
        await two.settle(bFirst: bFirst);
        two.at(due.add(const Duration(minutes: 10)));
        ok(await a().loans.deleteLastPayment(loanId));
        await two.settle(bFirst: bFirst);

        for (final d in [a(), b()]) {
          expect((await d.livePayments()).map((p) => p.id), [auto.id]);
          expect(await d.balances(), before);
          final left = await installment(d);
          expect((left.status, left.paidMinor), ('partial', applied));
        }
        await expectSame();

        two.at(due.add(const Duration(minutes: 15)));
        ok(await b().loans.payInstallment(loanId, parts: rest, paidOn: today));
        await two.settle(bFirst: bFirst);
        expect((await installment(a())).status, 'paid');
        expect(await a().livePayments(), hasLength(2));
        await expectSame();
      });
    }
  });

  group('recurring', () {
    Future<void> addRule(String id, {int amountMinor = 1000}) => a().db
        .into(a().db.recurringRules)
        .insert(
          RecurringRulesCompanion.insert(
            id: id,
            createdAt: 1,
            updatedAt: 10,
            name: id,
            kind: 'expense',
            accountId: 'acc',
            amountMinor: amountMinor,
            currencyCode: 'DOP',
            frequency: 'monthly',
            interval: 1,
            startOn: '2040-12-15',
            nextDueOn: const Value('2040-12-15'),
            mode: 'autoPost',
          ),
        );

    for (final bFirst in [false, true]) {
      test('a late generator never undoes a correction, a deletion or a pause '
          '(B first: $bFirst)', () async {
        await addAccount(a().db, 'acc');
        for (final id in ['r1', 'r2', 'r3']) {
          await addRule(id);
        }
        await two.settle();
        two.at(DateTime(2040, 12, 15, 9));
        expect((await a().recurring.runGenerator()).posted, 3);
        two.at(DateTime(2040, 12, 15, 10));
        final corrected = DeterministicIds.occurrence('r1', '2040-12-15');
        final deleted = DeterministicIds.occurrence('r2', '2040-12-15');
        final entry = (await a().transactions.getById(corrected))!;
        final draft = TransactionDraft.fromEntry(entry);
        ok(await a().transactions.save(draft.copyWith(amountMinor: 7777)));
        ok(await a().transactions.delete(deleted));
        ok(await a().recurring.pause('r3'));
        await a().sync();

        two.at(DateTime(2040, 12, 16, 9));
        expect((await b().recurring.runGenerator()).posted, 3);
        await two.settle(bFirst: bFirst);

        for (final d in [a(), b()]) {
          expect((await localRow(d.db, 'transactions', corrected))!['amount_minor'], 7777);
          expect((await localRow(d.db, 'transactions', deleted))!['deleted_at'], isNotNull);
          expect((await localRow(d.db, 'recurring_rules', 'r3'))!['status'], 'paused');
          expect(await d.balances(), {'acc': -8777});
        }
        await expectSame();
      });

      test('an occurrence built from the old rule loses to the edited rule '
          '(B first: $bFirst)', () async {
        await addAccount(a().db, 'acc');
        await addRule('r1');
        await two.settle();
        two.at(DateTime(2040, 12, 12, 9));
        await a().db.customUpdate(
          'UPDATE recurring_rules SET amount_minor = 2500, updated_at = ?, sync_state = 1',
          variables: [Variable<int>(a().clock.nowUtcMs())],
          updates: {a().db.recurringRules},
        );
        two.at(DateTime(2040, 12, 15, 9));
        await a().recurring.runGenerator();
        await b().recurring.runGenerator();

        await two.settle(bFirst: bFirst);

        for (final d in [a(), b()]) {
          expect(await d.balances(), {'acc': -2500});
        }
        await expectSame();
      });
    }

    test('an occurrence posted by hand outranks the generated one', () async {
      await addAccount(a().db, 'acc');
      await addRule('r1');
      await two.settle();
      two.at(DateTime(2040, 12, 15, 9));
      await b().recurring.runGenerator();
      final id = DeterministicIds.occurrence('r1', '2040-12-15');
      final generated = TransactionDraft.fromEntry((await b().transactions.getById(id))!);
      ok(
        await a().recurring.post(
          'r1',
          '2040-12-15',
          edited: generated.copyWith(id: null, amountMinor: 1234),
        ),
      );

      await two.settle();

      for (final d in [a(), b()]) {
        expect(await d.balances(), {'acc': -1234});
      }
      await expectSame();
    });
  });

  for (final bFirst in [false, true]) {
    test('an interest-only top-up never undoes a loan edit (B first: $bFirst)', () async {
      await addAccount(a().db, 'acc');
      const draft = LoanDraft(
        name: 'Redito',
        direction: LoanDirection.payable,
        currencyCode: 'DOP',
        principalMinor: 100000,
        interestRateBp: 12000,
        interestMethod: InterestMethod.interestOnly,
        frequency: LoanFrequency.monthly,
        startOn: '2040-12-01',
        paymentAccountId: 'acc',
      );
      final loan = ok(await a().loans.create(draft));
      await two.settle();
      two.at(DateTime(2041, 3, 5, 9));
      ok(
        await a().loans.payExtra(
          loan.id,
          principalMinor: 40000,
          paidOn: '2041-03-05',
          mode: ExtraPaymentMode.reduceTerm,
        ),
      );
      ok(await a().loans.update(draft.copyWith(id: loan.id, notes: 'Edited on A')));
      expect(await a().loans.ensureInterestOnlyInstallments(today: '2041-03-05'), greaterThan(0));
      two.at(DateTime(2041, 3, 6, 9));
      expect(await b().loans.ensureInterestOnlyInstallments(today: '2041-03-06'), greaterThan(0));

      await two.settle(bFirst: bFirst);

      for (final d in [a(), b()]) {
        final row = (await localRow(d.db, 'loans', loan.id))!;
        expect(row['notes'], 'Edited on A');
        final last = (await localRows(
          d.db,
          'loan_installments',
        )).reduce((x, y) => (x['seq']! as int) > (y['seq']! as int) ? x : y);
        // 10 % a month over the 60000 left, not over the old 100000.
        expect(last['interest_minor'], 6000);
      }
      await expectSame();
    });
  }
}
