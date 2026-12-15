import 'dart:convert';

import 'package:drift/drift.dart' show DataClass, Value;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/money/currency.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/backup/data/csv_service.dart';
import 'package:finan_app/features/backup/data/json_backup_service.dart';
import 'package:finan_app/features/backup/domain/backup_models.dart';
import 'package:finan_app/features/backup/domain/csv_import.dart';
import 'package:finan_app/features/backup/domain/csv_safety.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/dashboard/domain/net_worth.dart';
import 'package:finan_app/features/exchange_rates/data/drift_exchange_rate_repository.dart';
import 'package:finan_app/features/reports/data/drift_reports_repository.dart';
import 'package:finan_app/features/reports/domain/report_models.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:finan_app/features/transactions/domain/transaction_filter.dart';
import 'package:flutter_test/flutter_test.dart';

class _Env {
  _Env() : db = AppDatabase(NativeDatabase.memory()) {
    const clock = Clock();
    final ids = IdGenerator();
    accounts = DriftAccountRepository(db, clock, ids);
    txs = DriftTransactionRepository(db, clock, ids, DriftCounterpartyRepository(db, clock, ids));
    rates = DriftExchangeRateRepository(db, clock, ids);
    reports = DriftReportsRepository(db);
    backup = JsonBackupService(db, clock);
    csv = CsvService(db, txs);
  }

  final AppDatabase db;
  late final DriftAccountRepository accounts;
  late final DriftTransactionRepository txs;
  late final DriftExchangeRateRepository rates;
  late final DriftReportsRepository reports;
  late final JsonBackupService backup;
  late final CsvService csv;

  Future<Account> account(
    String name,
    AccountType type, {
    String currency = 'DOP',
    int opening = 0,
  }) async => ok(
    await accounts.save(
      Account(
        id: '',
        name: name,
        type: type,
        currencyCode: currency,
        openingBalanceMinor: opening,
        openingDate: DateTime(2026, 1),
      ),
    ),
  );
}

T ok<T>(Result<T> r) => switch (r) {
  Ok(:final value) => value,
  Err(:final failure) => throw StateError(
    '${failure.message} ${failure is ValidationFailure ? failure.fieldErrors : ''}',
  ),
};

void main() {
  final day = DateTime(2026, 11, 15, 9);
  final range = (from: DateTime(2026, 9), to: DateTime(2026, 11, 30));

  group('reports', () {
    late _Env env;
    setUp(() => env = _Env());
    tearDown(() => env.db.close());

    test('monthly totals exclude transfers and fill empty months', () async {
      final bank = await env.account('Banco', AccountType.checking, opening: 100000);
      final card = await env.account('Visa', AccountType.creditCard);
      ok(
        await env.txs.save(
          TransactionDraft(
            kind: TransactionKind.income,
            accountId: bank.id,
            amountMinor: 50000,
            occurredAt: day,
          ),
        ),
      );
      ok(
        await env.txs.save(
          TransactionDraft(
            kind: TransactionKind.expense,
            accountId: card.id,
            amountMinor: 20000,
            occurredAt: day,
          ),
        ),
      );
      ok(
        await env.txs.save(
          TransactionDraft(
            kind: TransactionKind.transfer,
            accountId: bank.id,
            toAccountId: card.id,
            amountMinor: 20000,
            occurredAt: day,
          ),
        ),
      );
      ok(
        await env.txs.adjustBalance(
          accountId: bank.id,
          currentBalanceMinor: 0,
          targetMinor: 999,
          when: day,
        ),
      );

      final months = await env.reports.watchMonthly(range).first;
      expect(months.map((m) => m.month), ['2026-09', '2026-10', '2026-11']);
      expect(months.last.incomeBaseMinor, 50000);
      expect(months.last.expenseBaseMinor, 20000);
      expect(months.first.incomeBaseMinor, 0);
    });

    test('expenses roll up subcategories into their parent', () async {
      final bank = await env.account('Banco', AccountType.checking);
      final cats = await env.db.select(env.db.categories).get();
      final food = cats.firstWhere((c) => c.name == 'Comida');
      final grocery = cats.firstWhere((c) => c.name == 'Supermercado');
      for (final (cat, amount) in [(food.id, 1000), (grocery.id, 2500), (null, 300)]) {
        ok(
          await env.txs.save(
            TransactionDraft(
              kind: TransactionKind.expense,
              accountId: bank.id,
              amountMinor: amount,
              occurredAt: day,
              categoryId: cat,
            ),
          ),
        );
      }
      final totals = await env.reports.watchExpenseByCategory(range).first;
      expect(totals.first.categoryId, food.id);
      expect(totals.first.baseMinor, 3500);
      expect(totals.first.count, 2);
      expect(totals.last.categoryId, isNull);
    });

    test('period ranges', () {
      final now = DateTime(2026, 3, 15);
      expect(ReportPeriod.lastMonth.range(now), (
        from: DateTime(2026, 2),
        to: DateTime(2026, 2, 28),
      ));
      expect(ReportPeriod.last3Months.range(now).from, DateTime(2026, 1));
      expect(ReportPeriod.last12Months.range(now).from, DateTime(2025, 4));
    });
  });

  group('filters', () {
    late _Env env;
    setUp(() => env = _Env());
    tearDown(() => env.db.close());

    test('SQL filter by kind, account, date and base amount', () async {
      final bank = await env.account('Banco', AccountType.checking);
      final cash = await env.account('Efectivo', AccountType.cash);
      ok(
        await env.txs.save(
          TransactionDraft(
            kind: TransactionKind.expense,
            accountId: bank.id,
            amountMinor: 500,
            occurredAt: day,
          ),
        ),
      );
      ok(
        await env.txs.save(
          TransactionDraft(
            kind: TransactionKind.expense,
            accountId: cash.id,
            amountMinor: 9000,
            occurredAt: day,
          ),
        ),
      );
      ok(
        await env.txs.save(
          TransactionDraft(
            kind: TransactionKind.income,
            accountId: bank.id,
            amountMinor: 700,
            occurredAt: DateTime(2026, 10, 1),
          ),
        ),
      );

      Future<int> count(TransactionFilter f) async =>
          (await env.txs.watchTransactions(filter: f).first).length;
      expect(await count(const TransactionFilter(kinds: {TransactionKind.expense})), 2);
      expect(await count(TransactionFilter(accountIds: {bank.id})), 2);
      expect(await count(TransactionFilter(from: DateTime(2026, 11))), 2);
      expect(await count(const TransactionFilter(minBaseMinor: 1000)), 1);
      expect(await count(const TransactionFilter(maxBaseMinor: 600)), 1);
    });

    test('in-memory text and tag matching', () {
      final e = TransactionEntry(
        id: '1',
        kind: TransactionKind.expense,
        status: TransactionStatus.cleared,
        occurredAt: day,
        accountId: 'a',
        amountMinor: 1,
        currencyCode: 'DOP',
        fxRateE8: 100000000,
        baseAmountMinor: 1,
        origin: TransactionOrigin.manual,
        tags: const ['Viaje'],
      );
      expect(
        const TransactionFilter(tags: {'viaje'}).matchesInMemory(e, searchableText: ''),
        isTrue,
      );
      expect(
        const TransactionFilter(tags: {'casa'}).matchesInMemory(e, searchableText: ''),
        isFalse,
      );
      expect(
        const TransactionFilter(text: 'super')
            .matchesInMemory(e, searchableText: 'Supermercado Nacional'),
        isTrue,
      );
    });
  });

  group('net worth and payments', () {
    test('converts foreign balances and reports missing rates', () {
      AccountWithBalance item(
        String id,
        String currency,
        int balance, {
        AccountType type = AccountType.checking,
        bool include = true,
      }) => AccountWithBalance(
        account: Account(
          id: id,
          name: id,
          type: type,
          currencyCode: currency,
          openingBalanceMinor: 0,
          openingDate: DateTime(2026),
          includeInNetWorth: include,
        ),
        balanceMinor: balance,
      );

      final summary = NetWorthSummary.compute(
        accounts: [
          item('dop', 'DOP', 100000),
          item('usd', 'USD', 1000),
          item('eur', 'EUR', 500),
          item('card', 'DOP', -30000, type: AccountType.creditCard),
          item('hidden', 'DOP', 999999, include: false),
        ],
        baseCurrency: 'DOP',
        ratesToBase: {'USD': 6000000000},
      );
      expect(summary.assetsMinor, 100000 + 60000);
      expect(summary.liabilitiesMinor, -30000);
      expect(summary.netMinor, 130000);
      expect(summary.missingRates, {'EUR'});
    });

    test('next due date clamps to month length', () {
      expect(nextDueDate(DateTime(2026, 2, 10), 31), DateTime(2026, 2, 28));
      expect(nextDueDate(DateTime(2026, 2, 10), 5), DateTime(2026, 3, 5));
      expect(nextDueDate(DateTime(2026, 2, 10), 10), DateTime(2026, 2, 10));
      expect(nextDueDate(DateTime(2026, 12, 20), 5), DateTime(2027, 1, 5));
    });

    test('latest rate per currency', () async {
      final env = _Env();
      ok(
        await env.rates.add(
          fromCurrency: 'USD',
          toCurrency: 'DOP',
          rateE8: 5800000000,
          effectiveOn: DateTime(2026, 1),
        ),
      );
      ok(
        await env.rates.add(
          fromCurrency: 'USD',
          toCurrency: 'DOP',
          rateE8: 6100000000,
          effectiveOn: DateTime(2026, 6),
        ),
      );
      expect(await env.rates.watchLatestToBase('DOP').first, {'USD': 6100000000});
      expect(
        await env.rates.add(fromCurrency: 'USD', toCurrency: 'USD', rateE8: 1, effectiveOn: day),
        isA<Err<Object?>>(),
      );
      await env.db.close();
    });
  });

  group('JSON backup', () {
    Future<_Env> populated() async {
      final env = _Env();
      final bank = await env.account('Banco', AccountType.checking, opening: 500000);
      final usd = await env.account('Ahorro USD', AccountType.savings, currency: 'USD');
      final food = (await env.db.select(env.db.categories).get()).firstWhere(
        (c) => c.name == 'Comida',
      );
      ok(
        await env.txs.save(
          TransactionDraft(
            kind: TransactionKind.expense,
            accountId: bank.id,
            amountMinor: 12345,
            occurredAt: day,
            categoryId: food.id,
            counterpartyName: 'Súper',
            tags: const ['casa'],
          ),
        ),
      );
      ok(
        await env.txs.save(
          TransactionDraft(
            kind: TransactionKind.transfer,
            accountId: bank.id,
            toAccountId: usd.id,
            amountMinor: 61000,
            toAmountMinor: 1000,
            occurredAt: day,
          ),
        ),
      );
      final deleted = ok(
        await env.txs.save(
          TransactionDraft(
            kind: TransactionKind.income,
            accountId: bank.id,
            amountMinor: 1,
            occurredAt: day,
          ),
        ),
      );
      ok(await env.txs.delete(deleted.id));
      return env;
    }

    // A restore re-stamps rows, keeps the local settings id and buries the
    // seed rows the backup lacks: those are left out of the comparison.
    Future<Map<String, Object?>> snapshot(AppDatabase db) async {
      List<Map<String, dynamic>> rows(List<DataClass> list, {bool seed = false}) {
        final maps = [
          for (final r in list)
            if (!seed || r.toJson()['deletedAt'] == null)
              Map<String, dynamic>.of(r.toJson())
                ..remove('syncState')
                ..remove('updatedAt'),
        ]..sort((a, b) => (a['id'] as String).compareTo(b['id'] as String));
        return maps;
      }

      return {
        'settings': rows(await db.select(db.userSettings).get())
            .map((r) => r..remove('id'))
            .toList(),
        'accounts': rows(await db.select(db.accounts).get()),
        'categories': rows(await db.select(db.categories).get(), seed: true),
        'counterparties': rows(await db.select(db.counterparties).get(), seed: true),
        'tags': rows(await db.select(db.tags).get(), seed: true),
        'rates': rows(await db.select(db.exchangeRates).get(), seed: true),
        'transactions': rows(await db.select(db.transactions).get()),
        'links': rows(await db.select(db.transactionTags).get()),
      };
    }

    test('export then import on a fresh device restores exactly the same state', () async {
      final source = await populated();
      final json = await source.backup.exportJson();
      final expected = await snapshot(source.db);

      final target = _Env();
      final preview = ok(await target.backup.preview(json));
      expect(preview.mode, ImportMode.restore);
      expect(preview.table('transactions').inserted, 3);
      // Dry run wrote nothing.
      expect(await target.db.select(target.db.transactions).get(), isEmpty);

      ok(await target.backup.import(json));
      expect(await snapshot(target.db), expected);
      await source.db.close();
      await target.db.close();
    });

    test('importing twice skips everything (idempotent)', () async {
      final env = await populated();
      final json = await env.backup.exportJson();
      final summary = ok(await env.backup.import(json));
      expect(summary.mode, ImportMode.merge);
      expect(summary.inserted, 0);
      expect(summary.updated, 0);
      await env.db.close();
    });

    test('merge maps seeded categories by name instead of duplicating them', () async {
      final source = await populated();
      final json = await source.backup.exportJson();
      final target = _Env();
      await target.account('Otra cuenta', AccountType.cash);
      final before = (await target.db.select(target.db.categories).get()).length;

      ok(await target.backup.import(json));
      final after = await target.db.select(target.db.categories).get();
      expect(after.length, before);
      final tx = (await target.db.select(target.db.transactions).get()).firstWhere(
        (t) => t.kind == 'expense',
      );
      expect(after.firstWhere((c) => c.id == tx.categoryId).name, 'Comida');
      await source.db.close();
      await target.db.close();
    });

    test('rejects foreign files and corrupted data without writing', () async {
      final env = _Env();
      expect(await env.backup.import('no es json'), isA<Err<ImportSummary>>());
      expect(await env.backup.import('{"format":"otro"}'), isA<Err<ImportSummary>>());

      final source = await populated();
      final decoded = jsonDecode(await source.backup.exportJson()) as Map<String, dynamic>;
      final txRows = (decoded['tables'] as Map<String, dynamic>)['transactions'] as List<dynamic>;
      (txRows.first as Map<String, dynamic>)['amountMinor'] = -5; // violates CHECK
      expect(await env.backup.import(jsonEncode(decoded)), isA<Err<ImportSummary>>());
      expect(await env.db.select(env.db.accounts).get(), isEmpty);
      await env.db.close();
      await source.db.close();
    });

    test('merge refuses a different base currency', () async {
      final source = await populated();
      final json = await source.backup.exportJson();
      final target = _Env();
      await target.account('Caja', AccountType.cash);
      ok(
        await target.txs.save(
          TransactionDraft(
            kind: TransactionKind.income,
            accountId: (await target.db.select(target.db.accounts).getSingle()).id,
            amountMinor: 1,
            occurredAt: day,
          ),
        ),
      );
      await target.db
          .update(target.db.userSettings)
          .write(const UserSettingsCompanion(baseCurrency: Value('USD')));
      expect(await target.backup.import(json), isA<Err<ImportSummary>>());
      await source.db.close();
      await target.db.close();
    });
  });

  group('CSV', () {
    test('neutralizes formula injection but keeps numbers', () {
      expect(neutralizeCsvCell('=HYPERLINK("x")'), "'=HYPERLINK(\"x\")");
      expect(neutralizeCsvCell('+1+1'), "'+1+1");
      expect(neutralizeCsvCell('@SUM(A1)'), "'@SUM(A1)");
      expect(neutralizeCsvCell('-12.50'), '-12.50');
      expect(neutralizeCsvCell('Café'), 'Café');
    });

    test('export round-trips amounts and neutralizes text', () async {
      final env = _Env();
      final bank = await env.account('Banco', AccountType.checking);
      ok(
        await env.txs.save(
          TransactionDraft(
            kind: TransactionKind.expense,
            accountId: bank.id,
            amountMinor: 123456,
            occurredAt: day,
            description: '=cmd|calc',
          ),
        ),
      );
      final text = await env.csv.exportTransactions();
      expect(text.startsWith('﻿'), isTrue);
      final rows = ok(CsvService.parse(text));
      expect(rows.first, CsvService.exportHeader);
      expect(rows[1][3], '1234.56');
      expect(rows[1][15], "'=cmd|calc");
      await env.db.close();
    });

    test('planner parses bank formats and flags bad lines', () {
      final rows = [
        ['Fecha', 'Detalle', 'Monto'],
        ['15/11/2026', 'Supermercado', '-1,234.50'],
        ['16/11/2026', 'Nómina', '50,000.00'],
        ['31/02/2026', 'Fecha mala', '10'],
        ['17/11/2026', 'Sin monto', ''],
        ['15/11/2026', 'Supermercado', '-1,234.50'],
      ];
      final plan = CsvImportPlanner.plan(
        rows,
        const CsvMapping(
          accountId: 'acc',
          currency: Currency.dop,
          dateColumn: 0,
          descriptionColumn: 1,
          amountColumn: 2,
        ),
      );
      expect(plan.where((r) => r.isOk).length, 3);
      expect(plan[0].draft!.kind, TransactionKind.expense);
      expect(plan[0].draft!.amountMinor, 123450);
      expect(plan[1].draft!.kind, TransactionKind.income);
      expect(plan[2].error, 'Fecha no válida');
      // Identical lines get different refs, so both are imported.
      expect(plan[0].externalRef, isNot(plan[4].externalRef));
      expect(CsvImportPlanner.parseAmount('(45.00)', Currency.usd, '.'), -4500);
      expect(CsvImportPlanner.parseAmount('RD\$ 1.234,50', Currency.dop, ','), 123450);
    });

    test('import skips lines imported before', () async {
      final env = _Env();
      final bank = await env.account('Banco', AccountType.checking);
      final plan = CsvImportPlanner.plan(
        [
          ['2026-11-15', 'Café', '-150'],
          ['2026-11-16', 'Venta', '900'],
        ],
        CsvMapping(
          accountId: bank.id,
          currency: Currency.dop,
          dateColumn: 0,
          dateFormat: CsvDateFormat.ymd,
          descriptionColumn: 1,
          amountColumn: 2,
          hasHeader: false,
        ),
      );
      final first = await env.csv.import(plan);
      expect(first, (imported: 2, duplicates: 0, failed: 0));
      final second = await env.csv.import(plan);
      expect(second, (imported: 0, duplicates: 2, failed: 0));
      final balance = (await env.accounts.watchAccount(bank.id).first)!.balanceMinor;
      expect(balance, -15000 + 90000);
      await env.db.close();
    });
  });
}
