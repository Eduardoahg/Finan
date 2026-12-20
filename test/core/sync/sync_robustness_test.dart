import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/seed.dart';
import 'package:finan_app/core/sync/sync_meta_keys.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sync_test_helpers.dart';
import 'two_devices.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late TwoDevices two;
  final start = DateTime(2026, 12, 10, 9);

  setUp(() => two = TwoDevices(start));
  tearDown(() => two.close());

  test('two devices that seed the same new account end with one set of categories', () async {
    const seeder = Seeder(userId: userId);
    final both = TwoDevices(start, seederA: seeder, seederB: seeder);
    addTearDown(both.close);
    Future<CategoryRow> food(Device d) =>
        (d.db.select(d.db.categories)..where((c) => c.name.equals('Comida'))).getSingle();
    final seeded = (await both.a.db.select(both.a.db.categories).get()).length;
    final id = (await food(both.a)).id;
    await (both.a.db.update(both.a.db.categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(
        name: const Value('Mercado'),
        updatedAt: Value(both.a.clock.nowUtcMs()),
        syncState: const Value(1),
      ),
    );
    // Seeded later than the rename.
    await both.b.db.select(both.b.db.categories).get();

    await both.settle();

    for (final d in [both.a, both.b]) {
      final all = await d.db.select(d.db.categories).get();
      expect(all, hasLength(seeded));
      expect(all.singleWhere((c) => c.id == id).name, 'Mercado');
    }
  });

  test('a child pushed before its parent waits and uploads in the next cycle', () async {
    final a = two.a;
    await addSettings(a.db, 's');
    await addTag(a.db, 'tag');
    await addAccount(a.db, 'old');
    await addTx(a.db, 'seen', accountId: 'old');
    var once = false;
    // The user adds an account and a movement while the cycle is already
    // past `accounts`.
    a.remote.afterPush = (table, _) async {
      if (table != 'accounts' || once) return;
      once = true;
      await addAccount(a.db, 'new');
      await addTx(a.db, 'tx', accountId: 'new', amountMinor: 250);
    };

    final report = await a.sync();

    expect(report.completed, isTrue);
    expect(report.rejected, 0);
    expect((await localRow(a.db, 'transactions', 'tx'))!['sync_state'], 1);
    expect(await a.engine.rejectedCount(), 0);

    await two.settle();
    for (final d in [a, two.b]) {
      expect((await localRow(d.db, 'transactions', 'tx'))!['amount_minor'], 250);
      expect(await d.balances(), {'old': -100, 'new': -250});
    }
  });

  test('a rejected edit survives the pull overlap and stays counted', () async {
    final a = two.a;
    await addAccount(a.db, 'acc');
    await addTx(a.db, 'tx', accountId: 'acc');
    await a.sync();
    Future<void> edit(int stamp) => a.db.customUpdate(
      'UPDATE transactions SET amount_minor = 999, base_amount_minor = 999, updated_at = ?, '
      "sync_state = 1 WHERE id = 'tx'",
      variables: [Variable<int>(stamp)],
      updates: {a.db.transactions},
    );
    await edit(50);
    a.remote.rejectIds.add('tx');

    for (var i = 0; i < 2; i++) {
      await a.sync();
      final row = (await localRow(a.db, 'transactions', 'tx'))!;
      expect(row['amount_minor'], 999);
      expect(row['sync_state'], 2);
      expect(await a.engine.rejectedCount(), 1);
    }

    // The server accepts it after the user edits again: both devices get it.
    a.remote.rejectIds.clear();
    await edit(60);
    await two.settle();
    for (final d in [a, two.b]) {
      expect((await localRow(d.db, 'transactions', 'tx'))!['amount_minor'], 999);
      expect(await d.balances(), {'acc': -999});
    }
  });

  test('a row stamped in the future can be edited from the other device', () async {
    final ahead = start.add(const Duration(days: 40)).millisecondsSinceEpoch;
    await addAccount(two.a.db, 'acc', updatedAt: ahead);
    await two.a.sync();
    await two.b.sync();
    expect(two.b.skew.highWaterMs, greaterThanOrEqualTo(ahead));
    // The mark is saved, so a restart does not go back.
    final restarted = ClockSkew();
    await two.b.db.restoreClockState(restarted);
    expect(restarted.highWaterMs, greaterThanOrEqualTo(ahead));

    ok(
      await two.b.accounts.save(
        Account(
          id: 'acc',
          name: 'Edited on B',
          type: AccountType.cash,
          currencyCode: 'DOP',
          openingBalanceMinor: 700,
          openingDate: DateTime(2026),
        ),
      ),
    );
    await two.settle(bFirst: true);

    for (final d in [two.a, two.b]) {
      expect((await localRow(d.db, 'accounts', 'acc'))!['name'], 'Edited on B');
      expect(await d.balances(), {'acc': 700});
    }
  });

  test('a pulled future stamp is saved even when the cycle is cut off later', () async {
    final ahead = start.add(const Duration(days: 40)).millisecondsSinceEpoch;
    await addAccount(two.a.db, 'acc', updatedAt: ahead);
    await two.a.sync();
    // serverNowMs, user_settings, accounts, then `categories` fails.
    two.b.remote.failOnCall(4);

    expect((await two.b.sync()).completed, isFalse);

    final rows = await two.b.db.select(two.b.db.appMeta).get();
    final saved = rows.where((r) => r.key == SyncMetaKeys.stampHighWaterMs).single;
    expect(int.parse(saved.value), greaterThanOrEqualTo(ahead));
  });

  test('an orphan installment stamped ahead is buried once, not in every cycle', () async {
    final a = two.a;
    final ahead = start.add(const Duration(hours: 1)).millisecondsSinceEpoch;
    await addAccount(a.db, 'acc');
    await addLoan(a.db, 'loan', accountId: 'acc');
    await addInstallment(a.db, 'i4', loanId: 'loan', seq: 4);
    await a.db.customUpdate(
      "UPDATE loan_installments SET updated_at = ? WHERE id = 'i4'",
      variables: [Variable<int>(ahead)],
      updates: {a.db.loanInstallments},
    );

    await a.sync();
    await a.sync();

    expect(await a.engine.pendingCount(), 0);
    expect((await localRow(a.db, 'loan_installments', 'i4'))!['deleted_at'], isNotNull);
    expect(two.server.table(userId, 'loan_installments')['i4']!['deleted_at'], isNotNull);
  });
}
