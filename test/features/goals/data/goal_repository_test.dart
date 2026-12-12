import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/accounts/domain/account_repository.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/goals/data/drift_goal_repository.dart';
import 'package:finan_app/features/goals/domain/goal.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../loans/data/loan_fixture.dart' show FakeClock, ok;

Map<String, String> fieldErrors<T>(Result<T> r) =>
    ((r as Err<T>).failure as ValidationFailure).fieldErrors;

void main() {
  late FakeClock clock;
  late AppDatabase db;
  late DriftAccountRepository accounts;
  late DriftTransactionRepository txs;
  late DriftGoalRepository repo;

  setUp(() {
    clock = FakeClock(DateTime(2026, 12, 11, 9));
    db = AppDatabase(NativeDatabase.memory());
    final ids = IdGenerator();
    accounts = DriftAccountRepository(db, clock, ids);
    txs = DriftTransactionRepository(db, clock, ids, DriftCounterpartyRepository(db, clock, ids));
    repo = DriftGoalRepository(db, clock, ids, txs);
  });
  tearDown(() => db.close());

  Future<Account> newAccount(
    String currency, {
    int opening = 0,
    AccountType type = AccountType.savings,
  }) async => ok(
    await accounts.save(
      Account(
        id: '',
        name: 'Cuenta $currency',
        type: type,
        currencyCode: currency,
        openingBalanceMinor: opening,
        openingDate: DateTime(2026, 1),
      ),
    ),
  );

  Future<Goal> newGoal(Account a, {int target = 100000, String name = 'Meta'}) async => ok(
    await repo.save(
      GoalDraft(
        name: name,
        targetMinor: target,
        currencyCode: a.currencyCode,
        accountId: a.id,
        startOn: '2026-12-01',
      ),
    ),
  );

  Future<Goal> goal(String id) async => (await repo.watchGoal(id).first)!;
  Future<int> balance(String accountId) async =>
      (await accounts.watchAccount(accountId).first)!.balanceMinor;
  Future<List<TransactionRow>> liveTxs() =>
      (db.select(db.transactions)..where((t) => t.deletedAt.isNull())).get();
  Future<List<GoalContributionRow>> liveContributions() =>
      (db.select(db.goalContributions)..where((c) => c.deletedAt.isNull())).get();

  test('save validates and creates an active goal', () async {
    final a = await newAccount('DOP');
    final bad = await repo.save(
      GoalDraft(
        name: ' ',
        targetMinor: 0,
        currencyCode: 'USD',
        accountId: a.id,
        startOn: '2026-12-01',
      ),
    );
    expect(fieldErrors(bad).keys, containsAll(['name', 'target', 'currency']));

    final g = await newGoal(a);
    expect(g.status, GoalStatus.active);
    expect(g.progressMinor, 0);
    expect(await repo.watchGoals().first, [g]);
  });

  test('a goal cannot live in a loan account', () async {
    final loan = await newAccount('DOP', type: AccountType.loanPayable);
    final r = await repo.save(
      GoalDraft(
        name: 'X',
        targetMinor: 100,
        currencyCode: 'DOP',
        accountId: loan.id,
        startOn: '2026-12-01',
      ),
    );
    expect(fieldErrors(r), contains('account'));
  });

  test('deposit writes a transfer and a deposit in one go; reports unchanged', () async {
    final from = await newAccount('DOP', opening: 500000, type: AccountType.checking);
    final save = await newAccount('DOP');
    final g = await newGoal(save);

    final cId = ok(
      await repo.deposit(
        g.id,
        fromAccountId: from.id,
        amountMinor: 30000,
        occurredOn: '2026-12-05',
      ),
    );
    final t = (await liveTxs()).single;
    expect(t.kind, 'transfer');
    expect(t.accountId, from.id);
    expect(t.toAccountId, save.id);
    expect(t.amountMinor, 30000);
    expect(t.occurredOn, '2026-12-05');

    final c = (await liveContributions()).single;
    expect(c.id, cId);
    expect(c.kind, 'deposit');
    expect(c.transactionId, t.id);
    expect(c.amountMinor, 30000);

    expect((await goal(g.id)).progressMinor, 30000);
    expect(await balance(save.id), 30000);
    final totals = await txs
        .watchTotals(from: DateTime(2026, 12), to: DateTime(2026, 12, 31))
        .first;
    expect(totals.incomeBaseMinor, 0);
    expect(totals.expenseBaseMinor, 0);

    final contributions = await repo.watchContributions(g.id).first;
    expect(contributions.single.kind, ContributionKind.deposit);
    expect(contributions.single.transactionId, t.id);
  });

  test('cross-currency deposit counts what reaches the goal account', () async {
    final from = await newAccount('DOP', opening: 1000000, type: AccountType.checking);
    final usd = await newAccount('USD');
    await db
        .into(db.exchangeRates)
        .insert(
          ExchangeRatesCompanion.insert(
            id: 'r1',
            createdAt: 1,
            updatedAt: 1,
            fromCurrency: 'USD',
            toCurrency: 'DOP',
            rateE8: 6000000000,
            effectiveOn: '2026-12-01',
          ),
        );
    final g = await newGoal(usd, target: 50000);
    final missing = await repo.deposit(
      g.id,
      fromAccountId: from.id,
      amountMinor: 600000,
      occurredOn: '2026-12-05',
    );
    expect(fieldErrors(missing), contains('toAmount'));
    expect(await liveTxs(), isEmpty);
    expect(await liveContributions(), isEmpty);

    ok(
      await repo.deposit(
        g.id,
        fromAccountId: from.id,
        amountMinor: 600000,
        toAmountMinor: 10000,
        occurredOn: '2026-12-05',
      ),
    );
    final t = (await liveTxs()).single;
    expect(t.amountMinor, 600000);
    expect(t.toAmountMinor, 10000);
    expect(t.toCurrencyCode, 'USD');
    expect((await liveContributions()).single.amountMinor, 10000);
    expect((await goal(g.id)).progressMinor, 10000);

    // Withdrawing from a foreign-currency goal account uses its rate.
    ok(
      await repo.withdraw(
        g.id,
        toAccountId: from.id,
        amountMinor: 4000,
        toAmountMinor: 240000,
        occurredOn: '2026-12-06',
      ),
    );
    expect((await goal(g.id)).progressMinor, 6000);
    final w = (await liveTxs()).firstWhere((x) => x.accountId == usd.id);
    expect(w.fxRateE8, 6000000000);
  });

  test('withdraw above progress and assign above unassigned write nothing', () async {
    final from = await newAccount('DOP', opening: 500000, type: AccountType.checking);
    final save = await newAccount('DOP', opening: 20000);
    final g = await newGoal(save);
    ok(
      await repo.deposit(
        g.id,
        fromAccountId: from.id,
        amountMinor: 30000,
        occurredOn: '2026-12-05',
      ),
    );

    final w = await repo.withdraw(
      g.id,
      toAccountId: from.id,
      amountMinor: 30001,
      occurredOn: '2026-12-06',
    );
    expect(fieldErrors(w), contains('amount'));
    final a = await repo.assign(g.id, 20001, '2026-12-06');
    expect(fieldErrors(a), contains('amount'));
    final rel = await repo.release(g.id, 30001, '2026-12-06');
    expect(fieldErrors(rel), contains('amount'));
    expect(await liveTxs(), hasLength(1));
    expect(await liveContributions(), hasLength(1));

    ok(await repo.assign(g.id, 20000, '2026-12-06'));
    expect((await goal(g.id)).progressMinor, 50000);
    expect((await repo.watchUnassignedByAccount().first)[save.id], 0);

    ok(
      await repo.withdraw(g.id, toAccountId: from.id, amountMinor: 50000, occurredOn: '2026-12-07'),
    );
    expect((await goal(g.id)).progressMinor, 0);
    expect(await balance(save.id), 0);
  });

  test(
    'unassigned = balance − Σ progress of non-archived goals; spending can make it negative',
    () async {
      final save = await newAccount('DOP', opening: 100000);
      final g1 = await newGoal(save, name: 'Uno');
      final g2 = await newGoal(save, name: 'Dos');
      final g3 = await newGoal(save, name: 'Tres');
      ok(await repo.assign(g1.id, 30000, '2026-12-02'));
      ok(await repo.assign(g2.id, 50000, '2026-12-02'));
      ok(await repo.assign(g3.id, 10000, '2026-12-02'));
      expect((await repo.watchUnassignedByAccount().first)[save.id], 10000);

      ok(await repo.setArchived(g3.id, archived: true));
      expect((await goal(g3.id)).status, GoalStatus.archived);
      expect((await repo.watchUnassignedByAccount().first)[save.id], 20000);

      ok(
        await txs.save(
          TransactionDraft(
            kind: TransactionKind.expense,
            accountId: save.id,
            amountMinor: 50000,
            occurredAt: DateTime(2026, 12, 8, 12),
          ),
        ),
      );
      expect((await repo.watchUnassignedByAccount().first)[save.id], -30000);
      expect((await goal(g1.id)).progressMinor, 30000);

      ok(await repo.setArchived(g3.id, archived: false));
      expect((await goal(g3.id)).status, GoalStatus.active);
    },
  );

  test('reaching the target achieves; a release below it reactivates', () async {
    final save = await newAccount('DOP', opening: 200000);
    final g = await newGoal(save, target: 100000);
    ok(await repo.assign(g.id, 60000, '2026-12-02'));
    expect((await goal(g.id)).status, GoalStatus.active);
    ok(await repo.assign(g.id, 40000, '2026-12-03'));
    final achieved = await goal(g.id);
    expect(achieved.status, GoalStatus.achieved);
    expect(achieved.achievedOn, '2026-12-03');

    ok(await repo.release(g.id, 1, '2026-12-04'));
    final back = await goal(g.id);
    expect(back.status, GoalStatus.active);
    expect(back.achievedOn, isNull);
    expect(back.progressMinor, 99999);
    final cs = await repo.watchContributions(g.id).first;
    expect(cs.first.kind, ContributionKind.release);
    expect(cs.first.amountMinor, -1);
  });

  test('deleteContribution of a deposit deletes contribution and transfer', () async {
    final from = await newAccount('DOP', opening: 500000, type: AccountType.checking);
    final save = await newAccount('DOP');
    final g = await newGoal(save, target: 30000);
    final cId = ok(
      await repo.deposit(
        g.id,
        fromAccountId: from.id,
        amountMinor: 30000,
        occurredOn: '2026-12-05',
      ),
    );
    expect((await goal(g.id)).status, GoalStatus.achieved);

    ok(await repo.deleteContribution(cId));
    expect(await liveTxs(), isEmpty);
    expect(await liveContributions(), isEmpty);
    final after = await goal(g.id);
    expect(after.progressMinor, 0);
    expect(after.status, GoalStatus.active);
    expect(await balance(from.id), 500000);
  });

  test('deleting a goal deletes its contributions; transfers stay editable', () async {
    final from = await newAccount('DOP', opening: 500000, type: AccountType.checking);
    final save = await newAccount('DOP');
    final g = await newGoal(save);
    ok(
      await repo.deposit(
        g.id,
        fromAccountId: from.id,
        amountMinor: 30000,
        occurredOn: '2026-12-05',
      ),
    );
    final t = (await liveTxs()).single;
    final listed = <String?>[];
    final sub = txs.watchTransactions().listen((rows) => listed.add(rows.single.goalId));
    await pumpEventQueue();
    expect(listed.last, g.id);

    ok(await repo.delete(g.id));
    await pumpEventQueue();
    expect(listed.last, isNull, reason: 'the list re-emits when the contribution goes');
    await sub.cancel();
    expect(await repo.watchGoal(g.id).first, isNull);
    expect(await repo.watchGoals().first, isEmpty);
    expect(await liveContributions(), isEmpty);
    final entry = (await txs.getById(t.id))!;
    expect(entry.goalId, isNull);
    final edited = await txs.save(TransactionDraft.fromEntry(entry).copyWith(description: 'Libre'));
    expect(edited.isOk, isTrue);
  });

  test('transfers of a live contribution are read-only outside goals', () async {
    final from = await newAccount('DOP', opening: 500000, type: AccountType.checking);
    final save = await newAccount('DOP');
    final g = await newGoal(save);
    ok(
      await repo.deposit(
        g.id,
        fromAccountId: from.id,
        amountMinor: 30000,
        occurredOn: '2026-12-05',
      ),
    );
    final t = (await liveTxs()).single;
    final entry = (await txs.getById(t.id))!;
    expect(entry.goalId, g.id);
    final listed = await txs.watchTransactions().first;
    expect(listed.single.goalId, g.id);

    final edit = await txs.save(TransactionDraft.fromEntry(entry).copyWith(amountMinor: 1));
    expect(fieldErrors(edit), contains('goal'));
    final del = await txs.delete(t.id);
    expect(fieldErrors(del), contains('goal'));
    expect((await goal(g.id)).progressMinor, 30000);
  });

  test('deposit from a loan account is refused', () async {
    final loan = await newAccount('DOP', type: AccountType.loanReceivable);
    final save = await newAccount('DOP');
    final g = await newGoal(save);
    final r = await repo.deposit(
      g.id,
      fromAccountId: loan.id,
      amountMinor: 100,
      occurredOn: '2026-12-05',
    );
    expect(fieldErrors(r), contains('account'));
    expect(await liveTxs(), isEmpty);
  });

  test('deleting a deposit/assign already taken out of the goal is refused', () async {
    final from = await newAccount('DOP', opening: 500000, type: AccountType.checking);
    final save = await newAccount('DOP', opening: 10000);
    final g = await newGoal(save);
    final assignId = ok(await repo.assign(g.id, 10000, '2026-12-02'));
    ok(await repo.release(g.id, 10000, '2026-12-03'));
    expect(fieldErrors(await repo.deleteContribution(assignId)), contains('amount'));

    final depositId = ok(
      await repo.deposit(
        g.id,
        fromAccountId: from.id,
        amountMinor: 30000,
        occurredOn: '2026-12-05',
      ),
    );
    ok(
      await repo.withdraw(g.id, toAccountId: from.id, amountMinor: 30000, occurredOn: '2026-12-06'),
    );
    expect(fieldErrors(await repo.deleteContribution(depositId)), contains('amount'));
    expect(await liveContributions(), hasLength(4));
    expect(await liveTxs(), hasLength(2));
    expect((await goal(g.id)).progressMinor, 0);
    expect((await repo.watchUnassignedByAccount().first)[save.id], 10000);

    // Deleting the withdrawal first, then the deposit, is fine.
    final withdrawal = (await repo.watchContributions(g.id).first).firstWhere(
      (c) => c.kind == ContributionKind.withdrawal,
    );
    ok(await repo.deleteContribution(withdrawal.id));
    ok(await repo.deleteContribution(depositId));
    expect((await goal(g.id)).progressMinor, 0);
  });

  test('restoring a goal-linked transfer is refused', () async {
    final from = await newAccount('DOP', opening: 500000, type: AccountType.checking);
    final save = await newAccount('DOP');
    final g = await newGoal(save);
    ok(
      await repo.deposit(
        g.id,
        fromAccountId: from.id,
        amountMinor: 30000,
        occurredOn: '2026-12-05',
      ),
    );
    final t = (await liveTxs()).single;
    await db.customStatement('UPDATE transactions SET deleted_at = 1 WHERE id = ?', [t.id]);
    expect(fieldErrors(await txs.restore(t.id)), contains('goal'));
  });

  test('edits: account locked with contributions; target change syncs status', () async {
    final save = await newAccount('DOP', opening: 100000);
    final other = await newAccount('DOP');
    final g = await newGoal(save, target: 100000);
    ok(await repo.assign(g.id, 50000, '2026-12-02'));
    GoalDraft draft({String? accountId, int target = 100000, String name = 'Meta'}) => GoalDraft(
      id: g.id,
      name: name,
      targetMinor: target,
      currencyCode: 'DOP',
      accountId: accountId ?? save.id,
      startOn: '2026-12-01',
    );

    expect(fieldErrors(await repo.save(draft(accountId: other.id))), contains('account'));

    final achieved = ok(await repo.save(draft(target: 50000)));
    expect(achieved.status, GoalStatus.achieved);
    expect(achieved.achievedOn, '2026-12-11');
    final active = ok(await repo.save(draft(target: 60000)));
    expect(active.status, GoalStatus.active);
    expect(active.achievedOn, isNull);

    // Renaming still works once the account is archived.
    ok(await accounts.setArchived(save.id, archived: true));
    final renamed = ok(await repo.save(draft(target: 60000, name: 'Nuevo')));
    expect(renamed.name, 'Nuevo');
    // A new goal in the archived account is still refused.
    final fresh = await repo.save(
      GoalDraft(
        name: 'Otra',
        targetMinor: 100,
        currencyCode: 'DOP',
        accountId: save.id,
        startOn: '2026-12-01',
      ),
    );
    expect(fieldErrors(fresh), contains('account'));
  });

  test('archived goal, invalid date and non-positive amounts are refused', () async {
    final from = await newAccount('DOP', opening: 500000, type: AccountType.checking);
    final save = await newAccount('DOP', opening: 10000);
    final g = await newGoal(save);

    expect(fieldErrors(await repo.assign(g.id, 0, '2026-12-02')), contains('amount'));
    expect(fieldErrors(await repo.release(g.id, -5, '2026-12-02')), contains('amount'));
    expect(
      fieldErrors(
        await repo.deposit(g.id, fromAccountId: from.id, amountMinor: 0, occurredOn: '2026-12-02'),
      ),
      contains('amount'),
    );
    expect(fieldErrors(await repo.assign(g.id, 100, '2026-02-30')), contains('date'));
    expect(fieldErrors(await repo.assign(g.id, 100, '2-12-2026')), contains('date'));

    ok(await repo.setArchived(g.id, archived: true));
    final r = await repo.deposit(
      g.id,
      fromAccountId: from.id,
      amountMinor: 100,
      occurredOn: '2026-12-02',
    );
    expect(fieldErrors(r), contains('status'));
    expect(await liveTxs(), isEmpty);
    expect(await liveContributions(), isEmpty);
  });

  test('no movement of a goal can be dated before its start', () async {
    final from = await newAccount('DOP', opening: 500000, type: AccountType.checking);
    final save = await newAccount('DOP', opening: 10000);
    final g = await newGoal(save); // starts 2026-12-01
    const before = '2026-11-30';

    expect(fieldErrors(await repo.assign(g.id, 100, before)), contains('date'));
    expect(
      fieldErrors(
        await repo.deposit(g.id, fromAccountId: from.id, amountMinor: 100, occurredOn: before),
      ),
      contains('date'),
    );
    ok(await repo.assign(g.id, 5000, '2026-12-01'));
    expect(fieldErrors(await repo.release(g.id, 100, before)), contains('date'));
    expect(
      fieldErrors(
        await repo.withdraw(g.id, toAccountId: from.id, amountMinor: 100, occurredOn: before),
      ),
      contains('date'),
    );
    expect(await liveTxs(), isEmpty);
    expect(await liveContributions(), hasLength(1));
  });

  test('an account holding a live goal cannot be deleted', () async {
    final save = await newAccount('DOP');
    final g = await newGoal(save);
    expect(fieldErrors(await accounts.delete(save.id)), contains(AccountDeleteRefusal.hasGoals));
    ok(await repo.delete(g.id));
    ok(await accounts.delete(save.id));
  });
}
