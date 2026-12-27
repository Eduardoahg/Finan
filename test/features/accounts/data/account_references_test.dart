import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/accounts/domain/account_repository.dart';
import 'package:finan_app/features/goals/data/drift_goal_repository.dart';
import 'package:finan_app/features/goals/domain/goal.dart';
import 'package:finan_app/features/loans/domain/card_plan_kind.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';

import 'package:flutter_test/flutter_test.dart';

import '../../loans/data/loan_fixture.dart' as loans;
import '../../recurring/data/recurring_fixture.dart' as recurring;

Map<String, String> errors(Result<Object?> r) => switch (r) {
  Err(failure: ValidationFailure(:final fieldErrors)) => fieldErrors,
  Err(:final failure) => {'other': failure.message},
  Ok() => const {},
};

/// An account that something else still uses, though it has no movements,
/// can neither be deleted nor change its currency.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final now = DateTime(2026, 11, 20, 9);

  group('recurring movements', () {
    late recurring.RecurringFixture f;
    setUp(() => f = recurring.RecurringFixture(now));
    tearDown(() => f.close());

    test('an account a rule uses cannot be deleted until the rule goes', () async {
      final a = await f.newAccount('DOP');
      final rule = recurring.ok(await f.repo.save(f.draft(a.id)));

      expect(errors(await f.accounts.delete(a.id)), contains(AccountDeleteRefusal.hasRecurring));
      recurring.ok(await f.repo.delete(rule.id));
      recurring.ok(await f.accounts.delete(a.id));
    });

    test('nor the destination of a recurring transfer', () async {
      final a = await f.newAccount('DOP');
      final b = await f.newAccount('DOP');
      recurring.ok(
        await f.repo.save(f.draft(a.id, kind: TransactionKind.transfer, toAccountId: b.id)),
      );
      expect(errors(await f.accounts.delete(b.id)), contains(AccountDeleteRefusal.hasRecurring));
    });

    test('its currency stays: the rule keeps its amount in it', () async {
      final a = await f.newAccount('DOP');
      recurring.ok(await f.repo.save(f.draft(a.id)));
      expect(errors(await f.accounts.save(a.copyWith(currencyCode: 'USD'))), contains('currency'));
      recurring.ok(await f.accounts.save(a.copyWith(name: 'Otro nombre')));
    });
  });

  group('loans and goals', () {
    late loans.LoanFixture f;
    setUp(() => f = loans.LoanFixture(now));
    tearDown(() => f.close());

    test('the account that pays an active loan cannot be deleted', () async {
      final a = await f.newAccount('DOP');
      final loan = loans.ok(await f.repo.create(f.draft(paymentAccountId: a.id)));
      expect(errors(await f.accounts.delete(a.id)), contains(AccountDeleteRefusal.hasLoans));
      loans.ok(await f.repo.delete(loan.id));
      loans.ok(await f.accounts.delete(a.id));
    });

    test('a card with a plan and no movements yet cannot be deleted', () async {
      final card = loans.ok(
        await f.accounts.save(
          Account(
            id: '',
            name: 'Visa',
            type: AccountType.creditCard,
            currencyCode: 'DOP',
            openingBalanceMinor: 0,
            openingDate: DateTime(2026, 1),
          ),
        ),
      );
      final category = await (f.db.select(
        f.db.categories,
      )..where((c) => c.kind.equals('expense'))).get();
      loans.ok(
        await f.repo.create(
          f
              .draft(paymentAccountId: card.id)
              .copyWith(
                cardAccountId: card.id,
                cardPlanKind: CardPlanKind.installmentPurchase,
                purchaseCategoryId: category.first.id,
              ),
        ),
      );
      expect(errors(await f.accounts.delete(card.id)), contains(AccountDeleteRefusal.hasLoans));
      expect(
        errors(await f.accounts.save(card.copyWith(currencyCode: 'USD'))),
        contains('currency'),
      );
    });

    test('the currency of an account with a goal stays', () async {
      final a = await f.newAccount('DOP');
      final goals = DriftGoalRepository(f.db, f.clock, IdGenerator(), f.txs);
      loans.ok(
        await goals.save(
          GoalDraft(
            name: 'Viaje',
            targetMinor: 1000,
            currencyCode: 'DOP',
            accountId: a.id,
            startOn: '2026-11-01',
          ),
        ),
      );
      expect(errors(await f.accounts.save(a.copyWith(currencyCode: 'USD'))), contains('currency'));
    });
  });
}
