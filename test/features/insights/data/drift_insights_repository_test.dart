import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/insights/data/drift_insights_repository.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

T ok<T>(Result<T> r) => switch (r) {
  Ok(:final value) => value,
  Err(:final failure) => throw StateError('$failure'),
};

void main() {
  late AppDatabase db;
  late DriftAccountRepository accounts;
  late DriftTransactionRepository txs;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    const clock = Clock();
    final ids = IdGenerator();
    accounts = DriftAccountRepository(db, clock, ids);
    txs = DriftTransactionRepository(db, clock, ids, DriftCounterpartyRepository(db, clock, ids));
  });
  tearDown(() => db.close());

  Future<Account> account(String name) async => ok(
    await accounts.save(
      Account(
        id: '',
        name: name,
        type: AccountType.checking,
        currencyCode: 'DOP',
        openingBalanceMinor: 0,
        openingDate: DateTime(2026, 1),
      ),
    ),
  );

  test('only live expenses since the date, subcategories folded into the parent', () async {
    final bank = await account('Banco');
    final other = await account('Ahorro');
    final cats = await db.select(db.categories).get();
    final food = cats.firstWhere((c) => c.name == 'Comida');
    final grocery = cats.firstWhere((c) => c.name == 'Supermercado');

    Future<String> save(TransactionDraft d) async => ok(await txs.save(d)).id;
    await save(
      TransactionDraft(
        kind: TransactionKind.expense,
        accountId: bank.id,
        amountMinor: 2500,
        occurredAt: DateTime(2026, 12, 5),
        categoryId: grocery.id,
        description: 'Super',
        counterpartyName: 'Tienda Demo',
      ),
    );
    await save(
      TransactionDraft(
        kind: TransactionKind.expense,
        accountId: bank.id,
        amountMinor: 100,
        occurredAt: DateTime(2026, 8, 1),
        categoryId: food.id,
      ),
    );
    final deleted = await save(
      TransactionDraft(
        kind: TransactionKind.expense,
        accountId: bank.id,
        amountMinor: 999,
        occurredAt: DateTime(2026, 12, 6),
      ),
    );
    ok(await txs.delete(deleted));
    await save(
      TransactionDraft(
        kind: TransactionKind.transfer,
        accountId: bank.id,
        toAccountId: other.id,
        amountMinor: 5000,
        occurredAt: DateTime(2026, 12, 7),
      ),
    );
    await save(
      TransactionDraft(
        kind: TransactionKind.income,
        accountId: bank.id,
        amountMinor: 7000,
        occurredAt: DateTime(2026, 12, 8),
      ),
    );

    final facts = await DriftInsightsRepository(db).watchExpensesSince('2026-09-01').first;
    expect(facts, hasLength(1));
    final f = facts.single;
    expect(f.occurredOn, '2026-12-05');
    expect(f.baseMinor, 2500);
    expect(f.categoryId, food.id);
    expect(f.counterpartyId, isNotNull);
    expect(f.description, 'Super');
    expect(f.fromRule, isFalse);
  });
}
