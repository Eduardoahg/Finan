import 'package:drift/drift.dart' hide isNotNull, isNull;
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

  Future<void> addRate(String on, int rateE8, {int? deletedAt}) => db
      .into(db.exchangeRates)
      .insert(
        ExchangeRatesCompanion.insert(
          id: 'r-$on-$rateE8',
          createdAt: 1,
          updatedAt: 1,
          fromCurrency: 'USD',
          toCurrency: 'DOP',
          rateE8: rateE8,
          effectiveOn: on,
          deletedAt: Value(deletedAt),
        ),
      );

  test('save guarda recurringRuleId y recurringDueOn', () async {
    final acc = await newAccount('DOP');
    final saved = ok(
      await txs.save(
        TransactionDraft(
          kind: TransactionKind.expense,
          accountId: acc.id,
          amountMinor: 1000,
          occurredAt: day,
          origin: TransactionOrigin.recurring,
          recurringRuleId: 'rule-1',
          recurringDueOn: '2026-12-05',
        ),
      ),
    );
    expect(saved.recurringRuleId, 'rule-1');
    expect(saved.recurringDueOn, '2026-12-05');
  });

  test('origin recurring en USD no crea fila en exchange_rates', () async {
    final acc = await newAccount('USD');
    ok(
      await txs.save(
        TransactionDraft(
          kind: TransactionKind.expense,
          accountId: acc.id,
          amountMinor: 1000,
          occurredAt: day,
          fxRateE8: 6000000000,
          origin: TransactionOrigin.recurring,
          recurringRuleId: 'rule-1',
          recurringDueOn: '2026-12-05',
        ),
      ),
    );
    expect(await db.select(db.exchangeRates).get(), isEmpty);
  });

  test('rateOnOrBefore devuelve la tasa con effective_on <= fecha mas reciente, '
      'ignora futuras y borradas', () async {
    await addRate('2026-11-01', 5800000000);
    await addRate('2026-12-01', 5900000000);
    await addRate('2026-12-03', 5950000000, deletedAt: 5);
    await addRate('2026-12-20', 6100000000);

    final r = await txs.rateOnOrBefore('USD', 'DOP', '2026-12-10');
    expect(r, (rateE8: 5900000000, effectiveOn: '2026-12-01'));
    expect(await txs.rateOnOrBefore('USD', 'DOP', '2026-10-31'), isNull);
    expect(await txs.rateOnOrBefore('EUR', 'DOP', '2026-12-10'), isNull);
  });

  test('editar una transaccion conserva recurringRuleId', () async {
    final acc = await newAccount('DOP');
    final saved = ok(
      await txs.save(
        TransactionDraft(
          kind: TransactionKind.expense,
          accountId: acc.id,
          amountMinor: 1000,
          occurredAt: day,
          origin: TransactionOrigin.recurring,
          recurringRuleId: 'rule-1',
          recurringDueOn: '2026-12-05',
        ),
      ),
    );
    final edited = ok(
      await txs.save(TransactionDraft.fromEntry(saved).copyWith(amountMinor: 2000)),
    );
    expect(edited.amountMinor, 2000);
    expect(edited.recurringRuleId, 'rule-1');
    expect(edited.recurringDueOn, '2026-12-05');
  });
}
