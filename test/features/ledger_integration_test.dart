import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/income_sources/data/drift_income_source_repository.dart';
import 'package:finan_app/features/income_sources/domain/income_source.dart';
import 'package:finan_app/features/settings/data/drift_settings_repository.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftAccountRepository accounts;
  late DriftTransactionRepository txs;
  late DriftSettingsRepository settings;
  late DriftIncomeSourceRepository incomeSources;
  final day = DateTime(2026, 12, 5, 10);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    const clock = Clock();
    final ids = IdGenerator();
    final counterparties = DriftCounterpartyRepository(db, clock, ids);
    accounts = DriftAccountRepository(db, clock, ids);
    txs = DriftTransactionRepository(db, clock, ids, counterparties);
    settings = DriftSettingsRepository(db, clock);
    incomeSources = DriftIncomeSourceRepository(db, clock, ids, counterparties);
  });

  tearDown(() => db.close());

  T ok<T>(Result<T> r) => switch (r) {
    Ok(:final value) => value,
    Err(:final failure) => throw StateError(
      'Expected Ok: ${failure.message} '
      '${failure is ValidationFailure ? failure.fieldErrors : ''}',
    ),
  };

  Future<Account> newAccount(
    String name,
    AccountType type, {
    String currency = 'DOP',
    int opening = 0,
    int? limit,
  }) async => ok(
    await accounts.save(
      Account(
        id: '',
        name: name,
        type: type,
        currencyCode: currency,
        openingBalanceMinor: opening,
        openingDate: DateTime(2026, 12),
        creditLimitMinor: limit,
      ),
    ),
  );

  Future<int> balanceOf(String id) async => (await accounts.watchAccount(id).first)!.balanceMinor;

  test('seeds settings and categories on creation', () async {
    final s = await settings.get();
    expect(s.baseCurrency, 'DOP');
    expect(s.secondaryCurrencies, ['USD']);
    final categories = await db.select(db.categories).get();
    expect(categories.where((c) => c.kind == 'expense' && c.parentId == null), isNotEmpty);
    expect(categories.where((c) => c.kind == 'income'), isNotEmpty);
  });

  test('balance = opening + income − expense ± transfers + adjustments', () async {
    final bank = await newAccount('Banco', AccountType.checking, opening: 100000);
    final cash = await newAccount('Cartera', AccountType.cash);

    ok(
      await txs.save(
        TransactionDraft(
          kind: TransactionKind.income,
          accountId: bank.id,
          amountMinor: 50000,
          occurredAt: day,
        ),
      ),
    );
    ok(
      await txs.save(
        TransactionDraft(
          kind: TransactionKind.expense,
          accountId: bank.id,
          amountMinor: 12345,
          occurredAt: day,
        ),
      ),
    );
    ok(
      await txs.save(
        TransactionDraft(
          kind: TransactionKind.transfer,
          accountId: bank.id,
          toAccountId: cash.id,
          amountMinor: 20000,
          occurredAt: day,
        ),
      ),
    );

    expect(await balanceOf(bank.id), 100000 + 50000 - 12345 - 20000);
    expect(await balanceOf(cash.id), 20000);

    ok(
      await txs.adjustBalance(
        accountId: cash.id,
        currentBalanceMinor: 20000,
        targetMinor: 18050,
        when: day,
      ),
    );
    expect(await balanceOf(cash.id), 18050);
  });

  test('paying a credit card is a transfer and does not change income/expense totals', () async {
    final bank = await newAccount('Banco', AccountType.checking, opening: 500000);
    final card = await newAccount('Visa', AccountType.creditCard, limit: 1000000);

    ok(
      await txs.save(
        TransactionDraft(
          kind: TransactionKind.expense,
          accountId: card.id,
          amountMinor: 30000,
          occurredAt: day,
        ),
      ),
    );
    final before = await txs
        .watchTotals(from: DateTime(2026, 12), to: DateTime(2026, 12, 31))
        .first;

    ok(
      await txs.save(
        TransactionDraft(
          kind: TransactionKind.transfer,
          accountId: bank.id,
          toAccountId: card.id,
          amountMinor: 30000,
          occurredAt: day,
        ),
      ),
    );
    final after = await txs.watchTotals(from: DateTime(2026, 12), to: DateTime(2026, 12, 31)).first;

    expect(after, before);
    expect(after.expenseBaseMinor, 30000);
    expect(after.incomeBaseMinor, 0);
    expect(await balanceOf(card.id), 0);
    final cardState = (await accounts.watchAccount(card.id).first)!;
    expect(cardState.availableCreditMinor, 1000000);
  });

  test('foreign-currency transaction freezes rate and base amount', () async {
    final usd = await newAccount('Cuenta USD', AccountType.checking, currency: 'USD');

    final missingRate = await txs.save(
      TransactionDraft(
        kind: TransactionKind.expense,
        accountId: usd.id,
        amountMinor: 1000,
        occurredAt: day,
      ),
    );
    expect(missingRate, isA<Err<TransactionEntry>>());

    final entry = ok(
      await txs.save(
        TransactionDraft(
          kind: TransactionKind.expense,
          accountId: usd.id,
          amountMinor: 1000,
          fxRateE8: 5875000000,
          occurredAt: day,
        ),
      ),
    );
    expect(entry.baseAmountMinor, 58750);
    expect(await txs.latestRate('USD', 'DOP'), 5875000000);

    // A newer rate does not alter the stored transaction.
    ok(
      await txs.save(
        TransactionDraft(
          kind: TransactionKind.expense,
          accountId: usd.id,
          amountMinor: 1000,
          fxRateE8: 6000000000,
          occurredAt: day.add(const Duration(days: 1)),
        ),
      ),
    );
    final reloaded = await txs.getById(entry.id);
    expect(reloaded!.fxRateE8, 5875000000);
    expect(reloaded.baseAmountMinor, 58750);
    expect(await txs.latestRate('USD', 'DOP'), 6000000000);
  });

  test('cross-currency transfer requires and stores the received amount', () async {
    final dop = await newAccount('Banco DOP', AccountType.checking, opening: 1000000);
    final usd = await newAccount('Banco USD', AccountType.savings, currency: 'USD');

    final missing = await txs.save(
      TransactionDraft(
        kind: TransactionKind.transfer,
        accountId: dop.id,
        toAccountId: usd.id,
        amountMinor: 587500,
        occurredAt: day,
      ),
    );
    expect(
      (missing as Err).failure,
      isA<ValidationFailure>().having((f) => f.fieldErrors.keys, 'fields', contains('toAmount')),
    );

    ok(
      await txs.save(
        TransactionDraft(
          kind: TransactionKind.transfer,
          accountId: dop.id,
          toAccountId: usd.id,
          amountMinor: 587500,
          toAmountMinor: 10000,
          occurredAt: day,
        ),
      ),
    );
    expect(await balanceOf(dop.id), 1000000 - 587500);
    expect(await balanceOf(usd.id), 10000);
  });

  test('rejects invalid drafts', () async {
    final bank = await newAccount('Banco', AccountType.checking);
    final zero = await txs.save(
      TransactionDraft(
        kind: TransactionKind.expense,
        accountId: bank.id,
        amountMinor: 0,
        occurredAt: day,
      ),
    );
    expect(zero, isA<Err<TransactionEntry>>());

    final selfTransfer = await txs.save(
      TransactionDraft(
        kind: TransactionKind.transfer,
        accountId: bank.id,
        toAccountId: bank.id,
        amountMinor: 100,
        occurredAt: day,
      ),
    );
    expect(selfTransfer, isA<Err<TransactionEntry>>());

    final unknownAccount = await txs.save(
      TransactionDraft(
        kind: TransactionKind.income,
        accountId: 'nope',
        amountMinor: 100,
        occurredAt: day,
      ),
    );
    expect(unknownAccount, isA<Err<TransactionEntry>>());
  });

  test('soft delete hides transaction and restore brings it back', () async {
    final bank = await newAccount('Banco', AccountType.checking);
    final e = ok(
      await txs.save(
        TransactionDraft(
          kind: TransactionKind.income,
          accountId: bank.id,
          amountMinor: 700,
          occurredAt: day,
        ),
      ),
    );

    ok(await txs.delete(e.id));
    expect(await txs.getById(e.id), isNull);
    expect(await balanceOf(bank.id), 0);
    final row = await (db.select(db.transactions)..where((t) => t.id.equals(e.id))).getSingle();
    expect(row.deletedAt, isNotNull);

    ok(await txs.restore(e.id));
    expect(await balanceOf(bank.id), 700);
  });

  test('income with source, payer and tags round-trips', () async {
    final bank = await newAccount('Banco', AccountType.checking);
    final source = ok(
      await incomeSources.save(
        const IncomeSource(
          id: '',
          name: 'Alquiler apto. Naco',
          kind: IncomeSourceKind.rental,
          defaultPayerName: 'Inquilino Pérez',
        ),
      ),
    );
    expect(source.defaultPayerId, isNotNull);

    final e = ok(
      await txs.save(
        TransactionDraft(
          kind: TransactionKind.income,
          accountId: bank.id,
          amountMinor: 3500000,
          occurredAt: day,
          incomeSourceId: source.id,
          counterpartyName: 'inquilino pérez',
          tags: const ['alquiler', ' Alquiler ', 'naco'],
          note: 'Mes de diciembre',
        ),
      ),
    );
    expect(e.incomeSourceId, source.id);
    expect(e.counterpartyId, source.defaultPayerId);
    expect(e.tags, ['alquiler', 'naco']);

    // Editing replaces tags without duplicating links.
    ok(await txs.save(TransactionDraft.fromEntry(e).copyWith(tags: const ['naco'])));
    final edited = await txs.getById(e.id);
    expect(edited!.tags, ['naco']);
  });

  test('account with transactions cannot be deleted or change currency', () async {
    final bank = await newAccount('Banco', AccountType.checking);
    ok(
      await txs.save(
        TransactionDraft(
          kind: TransactionKind.income,
          accountId: bank.id,
          amountMinor: 1,
          occurredAt: day,
        ),
      ),
    );
    expect(await accounts.delete(bank.id), isA<Err<void>>());
    expect(await accounts.save(bank.copyWith(currencyCode: 'USD')), isA<Err<Account>>());
    expect(await settings.setBaseCurrency('USD'), isA<Err<void>>());
  });

  test('database CHECK constraints reject a transfer without destination', () async {
    final bank = await newAccount('Banco', AccountType.checking);
    expect(
      () => db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'x',
              createdAt: 0,
              updatedAt: 0,
              kind: 'transfer',
              occurredAt: 0,
              occurredOn: '2026-12-01',
              accountId: bank.id,
              amountMinor: 100,
              currencyCode: 'DOP',
              fxRateE8: 100000000,
              baseAmountMinor: 100,
              toAccountId: const Value(null),
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });
}
