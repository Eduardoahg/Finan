import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/appearance/domain/appearance.dart';
import 'package:finan_app/features/backup/data/json_backup_service.dart';
import 'package:finan_app/features/backup/domain/backup_models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../loans/data/loan_fixture.dart';
import 'backup_test_helpers.dart';

/// Every row of the tables of this part (tombstones included), as text.
Future<List<String>> _dump(AppDatabase db) async {
  final rows = [
    ...await db.select(db.couriers).get(),
    ...await db.select(db.onlinePurchases).get(),
    ...await db.select(db.cardStatementNotes).get(),
    ...await db.select(db.transactions).get(),
    ...await db.select(db.loans).get(),
    ...await db.select(db.loanInstallments).get(),
    ...await db.select(db.userSettings).get(),
  ];
  return [for (final r in rows) backupRow(r)]..sort();
}

String _failure(Result<ImportSummary> r) =>
    r is Err<ImportSummary> ? (r.failure as ValidationFailure).fieldErrors.toString() : '';

void main() {
  late LoanFixture source;
  late LoanFixture target;
  late JsonBackupService sourceBackup;
  late JsonBackupService targetBackup;

  setUp(() {
    source = LoanFixture(DateTime(2026, 12, 10, 9));
    target = LoanFixture(DateTime(2026, 12, 9, 9));
    sourceBackup = JsonBackupService(source.db, const Clock());
    targetBackup = JsonBackupService(
      target.db,
      FakeClock(DateTime.fromMillisecondsSinceEpoch(1, isUtc: true)),
    );
  });
  tearDown(() async {
    await source.close();
    await target.close();
  });

  /// Courier, a purchase paid with a card plan (installment loan), three
  /// linked transactions and a statement note.
  Future<({String loanId, String cardId})> seed(LoanFixture f) async {
    final pay = await f.newAccount('DOP');
    final card = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id)));
    await (f.db.update(f.db.loans)..where((l) => l.id.equals(loan.id))).write(
      LoansCompanion(
        cardAccountId: Value(card.id),
        cardPlanKind: const Value('installmentPurchase'),
        disbursementAccountId: Value(pay.id),
      ),
    );
    await f.db
        .into(f.db.couriers)
        .insert(
          CouriersCompanion.insert(
            id: 'courier-1',
            createdAt: 1,
            updatedAt: 1,
            name: 'Casillero',
            currencyCode: 'USD',
            perLbMinor: 350,
            fixedFeeMinor: 500,
          ),
        );
    await f.db
        .into(f.db.onlinePurchases)
        .insert(
          OnlinePurchasesCompanion.insert(
            id: 'purchase-1',
            createdAt: 1,
            updatedAt: 1,
            name: 'Audífonos',
            orderedOn: '2026-12-01',
            courierId: const Value('courier-1'),
            baseCurrency: 'DOP',
            priceUsdMinor: 10000,
            shippingUsdMinor: 0,
            weightTenthsLb: 20,
            dutyBp: 2000,
            itbisBp: 1800,
            thresholdUsdMinor: 20000,
            fxRateE8: 6000000000,
            estProductMinor: 600000,
            estCourierMinor: 50000,
            estTaxesMinor: 0,
            estTotalMinor: 650000,
            productLoanId: Value(loan.id),
            note: const Value('regalo'),
          ),
        );
    for (final role in ['product', 'courier', 'taxes']) {
      await f.db
          .into(f.db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'tx-$role',
              createdAt: 1,
              updatedAt: 1,
              kind: 'expense',
              occurredAt: 1,
              occurredOn: '2026-12-02',
              accountId: card.id,
              amountMinor: 1000,
              currencyCode: 'DOP',
              fxRateE8: 100000000,
              baseAmountMinor: 1000,
              onlinePurchaseId: const Value('purchase-1'),
              purchaseRole: Value(role),
            ),
          );
    }
    await f.db
        .into(f.db.cardStatementNotes)
        .insert(
          CardStatementNotesCompanion.insert(
            id: 'note-1',
            createdAt: 1,
            updatedAt: 1,
            accountId: card.id,
            statementOn: '2026-12-15',
            minPaymentMinor: 250000,
          ),
        );
    return (loanId: loan.id, cardId: card.id);
  }

  test('v6 round trip keeps couriers, purchases, statement notes and links', () async {
    expect(kBackupSchemaVersion, 6);
    final ids = await seed(source);
    await (source.db.update(source.db.userSettings))
        .write(const UserSettingsCompanion(customsThresholdMinor: Value(15000)));

    final text = await sourceBackup.exportJson();
    final tables = (jsonDecode(text) as Map<String, dynamic>)['tables'] as Map<String, dynamic>;
    expect(tables['couriers'], hasLength(1));
    expect(tables['onlinePurchases'], hasLength(1));
    expect(tables['cardStatementNotes'], hasLength(1));

    final imported = await targetBackup.import(text);
    expect(imported.isOk, isTrue, reason: _failure(imported));
    expect(await _dump(target.db), await _dump(source.db));

    final txs = await target.allTransactions();
    expect(
      {for (final t in txs) t.purchaseRole: t.onlinePurchaseId},
      {'product': 'purchase-1', 'courier': 'purchase-1', 'taxes': 'purchase-1'},
    );
    final purchase = await target.db.select(target.db.onlinePurchases).getSingle();
    expect(purchase.productLoanId, ids.loanId);
    final loan = await target.db.select(target.db.loans).getSingle();
    expect(loan.cardAccountId, ids.cardId);
    expect(loan.cardPlanKind, 'installmentPurchase');
    final settings = await target.db.select(target.db.userSettings).getSingle();
    expect(settings.customsThresholdMinor, 15000);
  });

  test('the look of the app is restored only if it is a valid one', () async {
    final look = Appearance.original.copyWith(accent: 'berry').toggled(HomeSection.insights);
    await (source.db.update(source.db.userSettings)).write(
      UserSettingsCompanion(appearance: Value(look.encode()), updatedAt: const Value(1 << 50)),
    );
    final text = await sourceBackup.exportJson();
    Future<Appearance?> after(String json) async {
      final imported = await targetBackup.import(json);
      expect(imported.isOk, isTrue, reason: _failure(imported));
      return Appearance.tryDecode(
        (await target.db.select(target.db.userSettings).getSingle()).appearance,
      );
    }

    expect(await after(text), look);

    String changed(Object? appearance) {
      final json = jsonDecode(text) as Map<String, dynamic>;
      final rows = (json['tables'] as Map<String, dynamic>)['userSettings'] as List;
      final row = rows.single as Map<String, dynamic>;
      row['updatedAt'] = (row['updatedAt'] as int) + 1;
      row['appearance'] = appearance;
      return jsonEncode(json);
    }

    for (final bad in [null, '{', 'x' * 3000]) {
      expect(await after(changed(bad)), look, reason: '$bad');
    }
    final teal = look.copyWith(accent: 'teal');
    expect(await after(changed(teal.encode())), teal);
  });

  test('v5 file imports into v6 with defaults', () async {
    await seed(source);
    final json = jsonDecode(await sourceBackup.exportJson()) as Map<String, dynamic>;
    json['schemaVersion'] = 5;
    final tables = json['tables'] as Map<String, dynamic>;
    for (final name in ['couriers', 'onlinePurchases', 'cardStatementNotes']) {
      tables.remove(name);
    }
    for (final row in (tables['userSettings'] as List).cast<Map<String, dynamic>>()) {
      row
        ..remove('customsThresholdMinor')
        ..remove('customsItbisBp')
        ..remove('customsDutyBp');
    }
    for (final row in (tables['loans'] as List).cast<Map<String, dynamic>>()) {
      row
        ..remove('cardAccountId')
        ..remove('cardPlanKind')
        ..remove('disbursementAccountId');
    }
    for (final row in (tables['loanInstallments'] as List).cast<Map<String, dynamic>>()) {
      row.remove('autoPostSkipped');
    }
    for (final row in (tables['transactions'] as List).cast<Map<String, dynamic>>()) {
      row
        ..remove('onlinePurchaseId')
        ..remove('purchaseRole');
    }

    final imported = await targetBackup.import(jsonEncode(json));
    expect(imported.isOk, isTrue, reason: _failure(imported));

    final settings = await target.db.select(target.db.userSettings).getSingle();
    expect(settings.customsThresholdMinor, 20000);
    expect(settings.customsItbisBp, 1800);
    expect(settings.customsDutyBp, 2000);
    expect(await target.db.select(target.db.onlinePurchases).get(), isEmpty);
    expect(await target.db.select(target.db.couriers).get(), isEmpty);
    expect(await target.db.select(target.db.cardStatementNotes).get(), isEmpty);
    final loan = await target.db.select(target.db.loans).getSingle();
    expect(loan.cardAccountId, isNull);
    expect(loan.cardPlanKind, isNull);
    final installments = await target.db.select(target.db.loanInstallments).get();
    expect(installments, isNotEmpty);
    expect(installments.every((i) => !i.autoPostSkipped), isTrue);
    expect((await target.allTransactions()).every((t) => t.onlinePurchaseId == null), isTrue);
  });

  test('links to a missing purchase, courier or loan are dropped, import succeeds', () async {
    final ids = await seed(source);
    final json = jsonDecode(await sourceBackup.exportJson()) as Map<String, dynamic>;
    final tables = json['tables'] as Map<String, dynamic>;
    // The purchase is gone from the file, and so are the loan and courier
    // it pointed to.
    final purchases = (tables['onlinePurchases'] as List).cast<Map<String, dynamic>>();
    purchases.single
      ..['productLoanId'] = 'no-such-loan'
      ..['courierId'] = 'no-such-courier';
    final withPurchase = jsonEncode(json);
    final imported = await targetBackup.import(withPurchase);
    expect(imported.isOk, isTrue, reason: _failure(imported));
    final purchase = await target.db.select(target.db.onlinePurchases).getSingle();
    expect(purchase.productLoanId, isNull);
    expect(purchase.courierId, isNull);
    expect(ids.loanId, isNotEmpty);

    // Transactions whose purchase is not in the file lose the link only.
    final other = LoanFixture(DateTime(2026, 12, 8, 9));
    addTearDown(other.close);
    purchases.clear();
    final again = await JsonBackupService(other.db, const Clock()).import(jsonEncode(json));
    expect(again.isOk, isTrue, reason: _failure(again));
    final txs = await other.allTransactions();
    expect(txs, hasLength(3));
    expect(txs.every((t) => t.onlinePurchaseId == null && t.purchaseRole == null), isTrue);
  });

  Future<void> setLink(LoanFixture f, String id, String? purchase, String? role, int updatedAt) =>
      (f.db.update(f.db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          onlinePurchaseId: Value(purchase),
          purchaseRole: Value(role),
          updatedAt: Value(updatedAt),
        ),
      );

  Future<Map<String, String?>> links(LoanFixture f) async => {
    for (final t in await f.allTransactions())
      if (t.deletedAt == null) t.id: t.onlinePurchaseId == null ? null : t.purchaseRole,
  };

  test('local purchase wins: a new file transaction claiming its role imports unlinked', () async {
    await seed(source);
    ok(await targetBackup.import(await sourceBackup.exportJson()));
    // Source adds a new transaction claiming the product role (purchase not newer).
    await setLink(source, 'tx-product', null, null, 1);
    await source.db
        .into(source.db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'tx-new',
            createdAt: 2,
            updatedAt: 2,
            kind: 'expense',
            occurredAt: 1,
            occurredOn: '2026-12-02',
            accountId: (await source.allTransactions()).first.accountId,
            amountMinor: 500,
            currencyCode: 'DOP',
            fxRateE8: 100000000,
            baseAmountMinor: 500,
            onlinePurchaseId: const Value('purchase-1'),
            purchaseRole: const Value('product'),
          ),
        );
    final imported = await targetBackup.import(await sourceBackup.exportJson());
    expect(imported.isOk, isTrue, reason: _failure(imported));
    final l = await links(target);
    expect(l['tx-new'], isNull);
    expect(l.containsKey('tx-new'), isTrue);
    expect(l['tx-product'], 'product');
    expect(l['tx-courier'], 'courier');
  });

  test('local newer transaction keeps its link; a stale local link is adopted', () async {
    await seed(source);
    ok(await targetBackup.import(await sourceBackup.exportJson()));
    // The purchase is newer in the file; the local transactions are newer
    // than the file ones, one of them unlinked locally.
    await (source.db.update(source.db.onlinePurchases))
        .write(const OnlinePurchasesCompanion(updatedAt: Value(50)));
    await setLink(target, 'tx-taxes', null, null, 100);
    await setLink(target, 'tx-courier', null, null, 100);
    await setLink(source, 'tx-courier', null, null, 10);
    final imported = await targetBackup.import(await sourceBackup.exportJson());
    expect(imported.isOk, isTrue, reason: _failure(imported));
    final l = await links(target);
    expect(l['tx-taxes'], 'taxes', reason: 'adopts the purchase link from the file');
    expect(l['tx-product'], 'product');
    expect(l['tx-courier'], isNull, reason: 'the file unlinked it');
  });

  test('swapped roles with both local transactions newer: import succeeds', () async {
    await seed(source);
    ok(await targetBackup.import(await sourceBackup.exportJson()));
    await (source.db.update(source.db.onlinePurchases))
        .write(const OnlinePurchasesCompanion(updatedAt: Value(50)));
    await setLink(source, 'tx-product', null, null, 10);
    await setLink(source, 'tx-courier', null, null, 10);
    await setLink(source, 'tx-product', 'purchase-1', 'courier', 10);
    await setLink(source, 'tx-courier', 'purchase-1', 'product', 10);
    await setLink(target, 'tx-product', 'purchase-1', 'product', 100);
    await setLink(target, 'tx-courier', 'purchase-1', 'courier', 100);
    final imported = await targetBackup.import(await sourceBackup.exportJson());
    expect(imported.isOk, isTrue, reason: _failure(imported));
    final l = await links(target);
    expect(l['tx-product'], 'courier');
    expect(l['tx-courier'], 'product');
    expect(l['tx-taxes'], 'taxes');
  });

  test('a purchase tombstone leaves no live transaction linked to it', () async {
    await seed(source);
    ok(await targetBackup.import(await sourceBackup.exportJson()));
    // The file deletes the purchase but its transactions still point at it;
    // one local transaction is newer than the file, one file one is newer.
    await (source.db.update(source.db.onlinePurchases))
        .write(const OnlinePurchasesCompanion(deletedAt: Value(50), updatedAt: Value(50)));
    await setLink(target, 'tx-product', 'purchase-1', 'product', 100);
    await setLink(source, 'tx-courier', 'purchase-1', 'courier', 10);
    final imported = await targetBackup.import(await sourceBackup.exportJson());
    expect(imported.isOk, isTrue, reason: _failure(imported));

    final purchase = await (target.db.select(
      target.db.onlinePurchases,
    )..where((p) => p.id.equals('purchase-1'))).getSingle();
    expect(purchase.deletedAt, isNotNull);
    expect(await links(target), {'tx-product': null, 'tx-courier': null, 'tx-taxes': null});
  });

  test('a purchase id without role (or the reverse) imports unlinked', () async {
    await seed(source);
    final json = jsonDecode(await sourceBackup.exportJson()) as Map<String, dynamic>;
    final txs = ((json['tables'] as Map<String, dynamic>)['transactions'] as List)
        .cast<Map<String, dynamic>>();
    txs.firstWhere((t) => t['id'] == 'tx-product')['purchaseRole'] = null;
    txs.firstWhere((t) => t['id'] == 'tx-courier')['onlinePurchaseId'] = null;
    final imported = await targetBackup.import(jsonEncode(json));
    expect(imported.isOk, isTrue, reason: _failure(imported));
    final l = await links(target);
    expect(l['tx-product'], isNull);
    expect(l['tx-courier'], isNull);
    expect(l['tx-taxes'], 'taxes');
  });

  test('a newer local linked transaction keeps its link over an older file tombstone', () async {
    await seed(source);
    ok(await targetBackup.import(await sourceBackup.exportJson()));
    await (source.db.update(source.db.onlinePurchases))
        .write(const OnlinePurchasesCompanion(updatedAt: Value(50)));
    await (source.db.update(source.db.transactions)..where((t) => t.id.equals('tx-taxes'))).write(
      const TransactionsCompanion(updatedAt: Value(10), deletedAt: Value(10)),
    );
    await setLink(target, 'tx-taxes', 'purchase-1', 'taxes', 100);
    final imported = await targetBackup.import(await sourceBackup.exportJson());
    expect(imported.isOk, isTrue, reason: _failure(imported));
    final l = await links(target);
    expect(l['tx-taxes'], 'taxes');
    expect(l['tx-product'], 'product');
    expect(l['tx-courier'], 'courier');
  });

  test('a newer tombstone frees its role for a live claim that comes first in the file', () async {
    await seed(source);
    ok(await targetBackup.import(await sourceBackup.exportJson()));
    await (source.db.update(source.db.onlinePurchases))
        .write(const OnlinePurchasesCompanion(updatedAt: Value(50)));
    // tx-taxes is deleted in the file (newer); tx-new claims its role.
    await (source.db.update(source.db.transactions)..where((t) => t.id.equals('tx-taxes'))).write(
      const TransactionsCompanion(updatedAt: Value(200), deletedAt: Value(200)),
    );
    await source.db
        .into(source.db.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'tx-b',
            createdAt: 2,
            updatedAt: 2,
            kind: 'expense',
            occurredAt: 1,
            occurredOn: '2026-12-02',
            accountId: (await source.allTransactions()).first.accountId,
            amountMinor: 500,
            currencyCode: 'DOP',
            fxRateE8: 100000000,
            baseAmountMinor: 500,
            onlinePurchaseId: const Value('purchase-1'),
            purchaseRole: const Value('taxes'),
          ),
        );
    final json = jsonDecode(await sourceBackup.exportJson()) as Map<String, dynamic>;
    final txs = ((json['tables'] as Map<String, dynamic>)['transactions'] as List)
        .cast<Map<String, dynamic>>();
    txs.sort((a, b) => (a['id'] == 'tx-b' ? 0 : 1) - (b['id'] == 'tx-b' ? 0 : 1));
    expect(txs.first['id'], 'tx-b');
    final imported = await targetBackup.import(jsonEncode(json));
    expect(imported.isOk, isTrue, reason: _failure(imported));
    final l = await links(target);
    expect(l.containsKey('tx-taxes'), isFalse, reason: 'deleted');
    expect(l['tx-b'], 'taxes');
  });
}
