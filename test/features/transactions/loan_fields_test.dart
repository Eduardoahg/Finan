import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftAccountRepository accounts;
  late DriftTransactionRepository txs;
  final day = DateTime(2026, 12, 5, 10);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    const clock = Clock();
    final ids = IdGenerator();
    final counterparties = DriftCounterpartyRepository(db, clock, ids);
    accounts = DriftAccountRepository(db, clock, ids);
    txs = DriftTransactionRepository(db, clock, ids, counterparties);
  });

  tearDown(() => db.close());

  T ok<T>(Result<T> r) => switch (r) {
    Ok(:final value) => value,
    Err(:final failure) => throw StateError('Expected Ok: ${failure.message}'),
  };

  Future<Account> newAccount(String currency) async => ok(
    await accounts.save(
      Account(
        id: '',
        name: 'Cuenta $currency',
        type: AccountType.checking,
        currencyCode: currency,
        openingBalanceMinor: 0,
        openingDate: DateTime(2026, 12),
      ),
    ),
  );

  Future<TransactionEntry> loanTx(String accountId) async {
    await db.customStatement(
      'INSERT INTO loans (id, created_at, updated_at, name, direction, account_id, '
      'principal_minor, currency_code, interest_rate_bp, interest_method, start_on, '
      "frequency) VALUES ('loan-1', 1, 1, 'Prestamo', 'payable', '$accountId', 1000, "
      "'DOP', 0, 'none', '2026-12-01', 'monthly')",
    );
    final id = ok(
      await db.transaction(
        () => txs.writeInCurrentTransaction(
          TransactionDraft(
            kind: TransactionKind.expense,
            accountId: accountId,
            amountMinor: 1000,
            occurredAt: day,
            loanId: 'loan-1',
          ),
        ),
      ),
    );
    return (await txs.getById(id))!;
  }

  test('writeInCurrentTransaction keeps loanId and still edits it', () async {
    final acc = await newAccount('DOP');
    final saved = await loanTx(acc.id);
    expect(saved.loanId, 'loan-1');
    final id = ok(
      await db.transaction(
        () => txs.writeInCurrentTransaction(
          TransactionDraft.fromEntry(saved).copyWith(amountMinor: 2000, loanId: null),
        ),
      ),
    );
    final edited = (await txs.getById(id))!;
    expect(edited.amountMinor, 2000);
    expect(edited.loanId, 'loan-1', reason: 'provenance is fixed at insert');
  });

  test('public save, delete and restore reject loan-linked rows', () async {
    final acc = await newAccount('DOP');
    final saved = await loanTx(acc.id);

    final r = await txs.save(TransactionDraft.fromEntry(saved).copyWith(amountMinor: 3000));
    expect(
      ((r as Err<TransactionEntry>).failure as ValidationFailure).fieldErrors,
      contains('loan'),
    );
    expect((await txs.getById(saved.id))!.amountMinor, 1000);

    final d = await txs.delete(saved.id);
    expect(((d as Err<void>).failure as ValidationFailure).fieldErrors, contains('loan'));
    expect(await txs.getById(saved.id), isNotNull);
  });

  test('restore of a deleted loan-linked row is rejected', () async {
    final acc = await newAccount('DOP');
    final saved = await loanTx(acc.id);
    await (db.update(
      db.transactions,
    )..where((t) => t.id.equals(saved.id))).write(const TransactionsCompanion(deletedAt: Value(5)));
    final r = await txs.restore(saved.id);
    expect(((r as Err<void>).failure as ValidationFailure).fieldErrors, contains('loan'));
  });

  test('public save rejects a draft that targets a loan account', () async {
    final acc = await newAccount('DOP');
    final now = DateTime(2026, 12).millisecondsSinceEpoch;
    await db
        .into(db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'hidden',
            createdAt: now,
            updatedAt: now,
            name: 'Hipoteca',
            type: 'loanPayable',
            currencyCode: 'DOP',
            openingDate: '2026-12-01',
          ),
        );
    for (final draft in [
      TransactionDraft(
        kind: TransactionKind.expense,
        accountId: 'hidden',
        amountMinor: 1000,
        occurredAt: day,
      ),
      TransactionDraft(
        kind: TransactionKind.transfer,
        accountId: acc.id,
        toAccountId: 'hidden',
        amountMinor: 1000,
        occurredAt: day,
      ),
    ]) {
      final r = await txs.save(draft);
      expect(
        ((r as Err<TransactionEntry>).failure as ValidationFailure).fieldErrors,
        contains('loan'),
      );
    }
    expect(await db.select(db.transactions).get(), isEmpty);
  });
}
