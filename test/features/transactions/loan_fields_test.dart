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

  test('editar una transaccion con loanId lo conserva', () async {
    final acc = await newAccount('DOP');
    final saved = ok(
      await txs.save(
        TransactionDraft(
          kind: TransactionKind.expense,
          accountId: acc.id,
          amountMinor: 1000,
          occurredAt: day,
          loanId: 'loan-1',
        ),
      ),
    );
    expect(saved.loanId, 'loan-1');
    final edited = ok(
      await txs.save(TransactionDraft.fromEntry(saved).copyWith(amountMinor: 2000)),
    );
    expect(edited.amountMinor, 2000);
    expect(edited.loanId, 'loan-1');

    final noLoan = ok(
      await txs.save(TransactionDraft.fromEntry(saved).copyWith(amountMinor: 3000, loanId: null)),
    );
    expect(noLoan.loanId, 'loan-1', reason: 'provenance is fixed at insert');
  });
}
