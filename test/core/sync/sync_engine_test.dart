import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/sync/row_codec.dart';
import 'package:finan_app/core/sync/sync_engine.dart';
import 'package:finan_app/core/sync/sync_remote.dart';
import 'package:finan_app/core/sync/sync_report.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_sync_remote.dart';
import 'sync_test_helpers.dart';

const _now = 1000000000000;

class _DeviceClock extends Clock {
  _DeviceClock(this.device, ClockSkew skew) : super(skew: skew);
  final int Function() device;

  @override
  int deviceUtcMs() => device();
}

void main() {
  late FakeSyncServer server;
  late List<AppDatabase> dbs;

  setUp(() {
    server = FakeSyncServer();
    dbs = [];
  });

  tearDown(() async {
    for (final db in dbs) {
      await db.close();
    }
  });

  AppDatabase device() => newDevice()..let(dbs.add);

  SyncEngine engine(AppDatabase db, SyncRemote remote, {int Function()? nowMs, ClockSkew? skew}) =>
      SyncEngine(db: db, remote: remote, userId: userId, nowMs: nowMs ?? () => _now, skew: skew);

  test('pulled rows of another account are skipped, never stored', () async {
    // The server answers with a row owned by someone else (a session that
    // changed under the remote): the engine must not store it.
    final other = device();
    await addAccount(other, 'a-other');
    await engine(other, FakeSyncRemote(server: server)).syncOnce();
    final row = Map<String, Object?>.of(
      FakeSyncRemote(server: server).rows('accounts')['a-other']!,
    );
    FakeSyncRemote(server: server).rows('accounts').remove('a-other');
    FakeSyncRemote(server: server).rows('accounts')['a-foreign'] = {
      ...row,
      'id': 'a-foreign',
      'user_id': 'user-2',
    };
    await addAccount(other, 'a-mine');
    await engine(other, FakeSyncRemote(server: server)).syncOnce();

    final db = device();
    final report = await engine(db, FakeSyncRemote(server: server)).syncOnce();
    expect(report.completed, isTrue);
    final ids = {for (final r in await localRows(db, 'accounts')) r['id']};
    expect(ids, {'a-mine'});
  });

  test('pushes pending rows in dependency order and marks them synced', () async {
    final db = device();
    final remote = HookRemote(server: server);
    final pushedTables = <String>[];
    remote.afterPush = (table, rows) async => pushedTables.add(table);
    await addAccount(db, 'a1');
    await addCategory(db, 'c-root');
    await addCategory(db, 'c-child', parentId: 'c-root');
    // A later id for the root: the order must come from parent_id, not id.
    await addCategory(db, 'z-root');
    await addCategory(db, 'a-child', parentId: 'z-root');
    await addTx(db, 't1', accountId: 'a1');

    final report = await engine(db, remote).syncOnce();

    expect(report.completed, isTrue);
    expect(report.pushed, 6);
    expect(pushedTables, ['accounts', 'categories', 'transactions']);
    expect(remote.rows('categories').keys, containsAll(['c-root', 'c-child', 'z-root', 'a-child']));
    for (final t in ['accounts', 'categories', 'transactions']) {
      for (final r in await localRows(db, t)) {
        expect(r['sync_state'], 0, reason: t);
      }
    }
    expect(await engine(db, remote).pendingCount(), 0);
    final meta = await db.select(db.appMeta).get();
    expect(meta.map((m) => m.key), containsAll(['sync.clock_skew_ms', 'sync.last_success_ms']));
  });

  test('a row edited during the push stays pending', () async {
    final db = device();
    final remote = HookRemote(server: server);
    await addAccount(db, 'a1');
    remote.afterPush = (table, rows) async {
      if (table != 'accounts') return;
      await db.customUpdate(
        'UPDATE accounts SET name = ?, updated_at = ?, sync_state = 1 WHERE id = ?',
        variables: [
          const Variable<String>('Edited'),
          const Variable<int>(20),
          const Variable<String>('a1'),
        ],
        updates: {db.accounts},
      );
    };
    final sync = engine(db, remote);

    await sync.syncOnce();
    expect((await localRow(db, 'accounts', 'a1'))!['sync_state'], 1);
    expect((await localRow(db, 'accounts', 'a1'))!['name'], 'Edited');

    remote.afterPush = null;
    await sync.syncOnce();
    expect(remote.rows('accounts')['a1']!['name'], 'Edited');
    expect((await localRow(db, 'accounts', 'a1'))!['sync_state'], 0);
  });

  test('pull pages through more than 500 rows of parents and children', () async {
    final a = device();
    final remoteA = FakeSyncRemote(server: server);
    for (var i = 0; i < 600; i++) {
      await addCategory(a, 'p${i.toString().padLeft(4, '0')}');
    }
    await addAccount(a, 'acc');
    await engine(a, remoteA).syncOnce();
    for (var i = 0; i < 600; i++) {
      final n = i.toString().padLeft(4, '0');
      await addCategory(a, 'k$n', parentId: 'p$n');
      await addTx(a, 'tx$n', accountId: 'acc');
    }
    await engine(a, remoteA).syncOnce();
    // Touch every parent: they now come after their children in the stream,
    // so the first pages of children arrive before any parent.
    await a.customUpdate(
      'UPDATE categories SET updated_at = 50, sync_state = 1 WHERE parent_id IS NULL',
      updates: {a.categories},
    );
    await engine(a, remoteA).syncOnce();

    final b = device();
    final report = await engine(b, FakeSyncRemote(server: server)).syncOnce();

    expect(report.completed, isTrue);
    final cats = await localRows(b, 'categories');
    expect(cats, hasLength(1200));
    expect(cats.every((r) => r['sync_state'] == 0), isTrue);
    expect(cats.where((r) => r['parent_id'] != null), hasLength(600));
    expect(await localRows(b, 'transactions'), hasLength(600));
    final cursor = await (b.select(
      b.syncCursors,
    )..where((c) => c.syncedTable.equals('categories'))).getSingle();
    final last = server
        .table(userId, 'categories')
        .values
        .map(serverUpdatedAtUs)
        .reduce((x, y) => x > y ? x : y);
    expect(cursor.cursorUs, last);
  });

  test('a child whose parent is not local yet is retried, never lost', () async {
    final b = device();
    final remote = HookRemote(server: server);
    var injected = false;
    // Race: the account and its transaction land on the server after this
    // device pulled accounts but before it pulls transactions.
    remote.beforePull = (table) async {
      if (table != 'transactions' || injected) return;
      injected = true;
      final a = device();
      await addAccount(a, 'late-acc');
      await addTx(a, 'late-tx', accountId: 'late-acc');
      await engine(a, FakeSyncRemote(server: server)).syncOnce();
    };
    final sync = engine(b, remote);

    final first = await sync.syncOnce();
    expect(first.completed, isTrue);
    expect(first.held, 1);
    expect(await localRow(b, 'transactions', 'late-tx'), isNull);

    await sync.syncOnce();
    expect(await localRow(b, 'accounts', 'late-acc'), isNotNull);
    expect((await localRow(b, 'transactions', 'late-tx'))!['sync_state'], 0);
  });

  test('cursor only advances after the page is stored', () async {
    final a = device();
    for (var i = 0; i < 600; i++) {
      await addAccount(a, 'a${i.toString().padLeft(4, '0')}');
    }
    await engine(a, FakeSyncRemote(server: server)).syncOnce();

    final b = device();
    final remote = HookRemote(server: server, sharedBatchStamp: true);
    var accountPulls = 0;
    remote.beforePull = (table) async {
      if (table == 'accounts' && ++accountPulls == 2) {
        throw const SyncNetworkException('drop');
      }
    };
    final sync = engine(b, remote);

    final failed = await sync.syncOnce();
    expect(failed.completed, isFalse);
    expect(await localRows(b, 'accounts'), hasLength(500));
    final cursor = await (b.select(
      b.syncCursors,
    )..where((c) => c.syncedTable.equals('accounts'))).getSingle();
    expect(cursor.cursorId, 'a0499');

    remote.pulls.clear();
    final retried = await sync.syncOnce();
    expect(retried.completed, isTrue);
    expect(await localRows(b, 'accounts'), hasLength(600));
    final firstAccountsPull = remote.pulls.firstWhere((p) => p.$1 == 'accounts').$2;
    expect(firstAccountsPull, SyncCursor(cursor.cursorUs - 5000000, ''));
  });

  test('local pending newer edit survives a pull', () async {
    final a = device();
    final b = device();
    await addAccount(a, 'x');
    await engine(a, FakeSyncRemote(server: server)).syncOnce();
    final remoteB = HookRemote(server: server);
    await engine(b, remoteB).syncOnce();

    await a.customUpdate(
      "UPDATE accounts SET name = 'From A', updated_at = 100, sync_state = 1 WHERE id = 'x'",
      updates: {a.accounts},
    );
    // B edits while its own cycle is already past the push.
    remoteB.beforePull = (table) async {
      if (table != 'accounts') return;
      remoteB.beforePull = null;
      await engine(a, FakeSyncRemote(server: server)).syncOnce();
      await b.customUpdate(
        "UPDATE accounts SET name = 'From B', updated_at = 200, sync_state = 1 WHERE id = 'x'",
        updates: {b.accounts},
      );
    };
    final syncB = engine(b, remoteB);
    await syncB.syncOnce();
    expect((await localRow(b, 'accounts', 'x'))!['name'], 'From B');
    expect((await localRow(b, 'accounts', 'x'))!['sync_state'], 1);

    await syncB.syncOnce();
    expect(remoteB.rows('accounts')['x']!['name'], 'From B');
  });

  group('duplicate natural key: server row wins and references are repointed', () {
    test('user_settings', () async {
      final a = device();
      final b = device();
      await addSettings(a, 'settings-a', base: 'USD');
      await addSettings(b, 'settings-b');
      final remote = FakeSyncRemote(server: server);
      await engine(a, remote).syncOnce();

      final report = await engine(b, remote).syncOnce();

      expect(report.completed, isTrue);
      final settings = await localRows(b, 'user_settings');
      expect(settings, hasLength(1));
      expect(settings.single['id'], 'settings-a');
      expect(settings.single['base_currency'], 'USD');
      expect(settings.single['sync_state'], 0);
      expect(remote.rows('user_settings').keys, ['settings-a']);
      expect(await engine(b, remote).pendingCount(), 0);
    });

    test('card_statement_notes', () async {
      final a = device();
      final b = device();
      final remote = FakeSyncRemote(server: server);
      await addAccount(a, 'card');
      await engine(a, remote).syncOnce();
      await engine(b, remote).syncOnce();
      await addNote(a, 'note-a', accountId: 'card', minPayment: 700);
      await addNote(b, 'note-b', accountId: 'card', minPayment: 900);
      await engine(a, remote).syncOnce();

      await engine(b, remote).syncOnce();
      await engine(b, remote).syncOnce();

      final mine = (await localRow(b, 'card_statement_notes', 'note-b'))!;
      expect(mine['deleted_at'], isNotNull);
      final theirs = (await localRow(b, 'card_statement_notes', 'note-a'))!;
      expect(theirs['deleted_at'], isNull);
      expect(theirs['min_payment_minor'], 700);
      expect(remote.rows('card_statement_notes')['note-b']!['deleted_at'], isNotNull);
      expect(remote.rows('card_statement_notes')['note-a']!['deleted_at'], isNull);
    });

    test('recurring occurrence with a tag adopts the server id', () async {
      final a = device();
      final b = device();
      final remote = FakeSyncRemote(server: server);
      await addAccount(a, 'acc');
      await addTag(a, 'tag');
      await engine(a, remote).syncOnce();
      await engine(b, remote).syncOnce();
      await addTx(a, 'occ-a', accountId: 'acc', ruleId: 'rule', dueOn: '2026-02-01');
      await addTx(b, 'occ-b', accountId: 'acc', ruleId: 'rule', dueOn: '2026-02-01');
      await addTxTag(b, 'tt-b', 'occ-b', 'tag');
      await engine(a, remote).syncOnce();

      final report = await engine(b, remote).syncOnce();

      expect(report.completed, isTrue);
      final txs = await localRows(b, 'transactions');
      expect(txs.map((t) => t['id']), ['occ-a']);
      expect((await localRow(b, 'transaction_tags', 'tt-b'))!['transaction_id'], 'occ-a');
      expect(remote.rows('transaction_tags')['tt-b']!['transaction_id'], 'occ-a');
      expect(remote.rows('transactions').keys, ['occ-a']);
    });

    test('a colliding row arriving by pull tombstones the local one', () async {
      final a = device();
      final b = device();
      final remote = FakeSyncRemote(server: server);
      await addAccount(a, 'card');
      await engine(a, remote).syncOnce();
      await engine(b, remote).syncOnce();
      await addNote(a, 'note-a', accountId: 'card');
      await engine(a, remote).syncOnce();
      // B's note was refused earlier, so it is not pushed again.
      await addNote(b, 'note-b', accountId: 'card');
      await b.customUpdate(
        "UPDATE card_statement_notes SET sync_state = 2 WHERE id = 'note-b'",
        updates: {b.cardStatementNotes},
      );

      await engine(b, remote).syncOnce();

      expect((await localRow(b, 'card_statement_notes', 'note-b'))!['deleted_at'], isNotNull);
      expect((await localRow(b, 'card_statement_notes', 'note-a'))!['sync_state'], 0);
    });
  });

  test('rejected rows do not block the rest and count as rejected', () async {
    final db = device();
    final remote = HookRemote(server: server)..rejectIds.add('bad');
    await addAccount(db, 'good');
    await addAccount(db, 'bad');
    await addTx(db, 't1', accountId: 'good');
    final sync = engine(db, remote);

    final report = await sync.syncOnce();

    expect(report.completed, isTrue);
    expect(report.rejected, 1);
    expect((await localRow(db, 'accounts', 'bad'))!['sync_state'], 2);
    expect((await localRow(db, 'accounts', 'good'))!['sync_state'], 0);
    expect((await localRow(db, 'transactions', 't1'))!['sync_state'], 0);
    expect(await sync.rejectedCount(), 1);
    expect(await sync.pendingCount(), 0);
  });

  for (final error in [const SyncNetworkException(), const SyncAuthException()]) {
    test('network or auth failure leaves rows pending and completed=false '
        '(${error.runtimeType})', () async {
      final db = device();
      final remote = FakeSyncRemote(server: server);
      await addAccount(db, 'a1');
      await addAccount(db, 'a2');
      remote.failOnCall(2, error: error); // serverNowMs, then the push
      final sync = engine(db, remote);

      final report = await sync.syncOnce();

      expect(report.completed, isFalse);
      expect(await sync.pendingCount(), 2);
      final meta = await db.select(db.appMeta).get();
      expect(meta.map((m) => m.key), isNot(contains('sync.last_success_ms')));

      final retry = await sync.syncOnce();
      expect(retry.completed, isTrue);
      expect(await sync.pendingCount(), 0);
    });
  }

  test('an auth failure because the account is gone is flagged in the report', () async {
    final db = device();
    final remote = FakeSyncRemote(server: server)
      ..failOnCall(1, error: const SyncAuthException.accountGone());
    final report = await engine(db, remote).syncOnce();
    expect(report.failure, SyncFailure.auth);
    expect(report.accountGone, isTrue);

    remote.failOnCall(1, error: const SyncAuthException());
    expect((await engine(db, remote).syncOnce()).accountGone, isFalse);
    remote.failOnCall(1);
    expect((await engine(db, remote).syncOnce()).accountGone, isFalse);
  });

  test('a call during a cycle shares the running cycle', () async {
    final db = device();
    await addAccount(db, 'a1');
    final sync = engine(db, FakeSyncRemote(server: server));
    final first = sync.syncOnce();
    final second = sync.syncOnce();
    expect(identical(first, second), isTrue);
    expect((await first).pushed, 1);
  });

  test("clock skew: a late device's new edit still wins", () async {
    var t = _now;
    server.clock = () => t;
    final a = device();
    final b = device();
    final skewA = ClockSkew();
    final skewB = ClockSkew();
    int lateB() => t - 3 * 3600 * 1000;
    final syncA = engine(
      a,
      FakeSyncRemote(server: server),
      nowMs: () => t,
      skew: skewA,
    );
    final syncB = engine(
      b,
      FakeSyncRemote(server: server),
      nowMs: lateB,
      skew: skewB,
    );
    await addAccount(a, 'x', updatedAt: t);
    await syncA.syncOnce();
    await syncB.syncOnce();
    expect(skewB.ms, 3 * 3600 * 1000);
    expect(
      (await b.select(b.appMeta).get()).firstWhere((m) => m.key == 'sync.clock_skew_ms').value,
      '${3 * 3600 * 1000}',
    );

    t += 60000;
    final repoA = DriftAccountRepository(a, _DeviceClock(() => t, skewA), IdGenerator());
    await repoA.setArchived('x', archived: true);
    await syncA.syncOnce();
    t += 60000;
    final repoB = DriftAccountRepository(b, _DeviceClock(lateB, skewB), IdGenerator());
    await repoB.setArchived('x', archived: false);
    await syncB.syncOnce();
    await syncA.syncOnce();

    expect(server.table(userId, 'accounts')['x']!['is_archived'], isFalse);
    expect((await localRow(a, 'accounts', 'x'))!['is_archived'], 0);
  });

  test('the stored skew and stamp high-water mark are restored', () async {
    final db = device();
    final used = ClockSkew();
    await addAccount(db, 'a1');
    await engine(
      db,
      FakeSyncRemote(server: server),
      nowMs: () => _now - 4000,
      skew: used,
    ).syncOnce();
    final skew = ClockSkew();
    await db.restoreClockState(skew);
    expect(skew.ms, 4000);
    expect(skew.highWaterMs, used.highWaterMs);
    expect(skew.highWaterMs, greaterThan(0));

    final measured = ClockSkew()..measured(-7);
    await db.restoreClockState(measured);
    expect(measured.ms, -7, reason: 'a fresh measurement is never overwritten');
  });

  test('skew is measured at the midpoint of the round trip', () async {
    expect(SyncEngine.skewAtMidpoint(serverMs: 10000, t0: 1000, t1: 3000), 8000);
    expect(SyncEngine.skewAtMidpoint(serverMs: 10000, t0: 1000, t1: 1001), 9000);

    final db = device();
    final remote = HookRemote(server: server);
    var device0 = _now - 5000;
    // The device clock moves 2 s while the request is in flight.
    remote.duringServerNow = () => device0 += 2000;
    final skew = ClockSkew();
    await engine(db, remote, nowMs: () => device0, skew: skew).syncOnce();
    expect(skew.ms, 4000);
  });

  test('stamps never go backwards when the skew drops', () async {
    var t = _now;
    server.clock = () => t;
    final db = device();
    final skew = ClockSkew();
    int ahead() => t + 3600 * 1000; // device clock 1 h ahead
    final sync = engine(
      db,
      FakeSyncRemote(server: server),
      nowMs: ahead,
      skew: skew,
    );
    final repo = DriftAccountRepository(db, _DeviceClock(ahead, skew), IdGenerator());
    await addAccount(db, 'x', updatedAt: 1);
    await sync.syncOnce();
    expect(skew.ms, -3600 * 1000);

    // Edited while the skew was not known yet (as before a first sync).
    skew.measured(0);
    await repo.setArchived('x', archived: true);
    final first = (await localRow(db, 'accounts', 'x'))!['updated_at']! as int;
    await sync.syncOnce(); // measures -1 h again and pushes the first edit
    expect(server.table(userId, 'accounts')['x']!['is_archived'], isTrue);

    t += 60000;
    await repo.setArchived('x', archived: false);
    final second = (await localRow(db, 'accounts', 'x'))!['updated_at']! as int;
    expect(second, greaterThan(first));
    final report = await sync.syncOnce();

    expect(report.stale, 0);
    expect(server.table(userId, 'accounts')['x']!['is_archived'], isFalse);
    expect((await localRow(db, 'accounts', 'x'))!['sync_state'], 0);
  });

  test('a stale push adopts the server row', () async {
    var t = _now;
    server.clock = () => t;
    final db = device();
    final remote = FakeSyncRemote(server: server);
    await addAccount(db, 'x', name: 'Newer', updatedAt: 100);
    final sync = engine(db, remote, nowMs: () => t);
    await sync.syncOnce();
    // A later row moves the cursor 60 s on: x falls outside the 5 s overlap
    // and is never pulled again.
    t += 60000;
    await addAccount(db, 'y');
    await sync.syncOnce();
    // The device clock went back: a later local edit carries an older stamp,
    // and the server's version is already behind this device's cursor.
    await db.customUpdate(
      "UPDATE accounts SET name = 'Older', updated_at = 50, sync_state = 1 WHERE id = 'x'",
      updates: {db.accounts},
    );

    final report = await sync.syncOnce();

    expect(report.completed, isTrue);
    expect(report.stale, 1);
    expect(remote.rows('accounts')['x']!['name'], 'Newer');
    final local = (await localRow(db, 'accounts', 'x'))!;
    expect(local['name'], 'Newer');
    expect(local['updated_at'], 100);
    expect(local['sync_state'], 0);
    expect(local['server_updated_at'], isNotNull);
  });

  test('orphan installments beyond the term are tombstoned after pull', () async {
    final a = device();
    final b = device();
    final remote = FakeSyncRemote(server: server);
    await addAccount(a, 'acc');
    await addLoan(a, 'loan', accountId: 'acc');
    for (var seq = 1; seq <= 3; seq++) {
      await addInstallment(a, 'i$seq', loanId: 'loan', seq: seq);
    }
    await engine(a, remote).syncOnce();
    await engine(b, remote).syncOnce();
    // B had generated a longer schedule that lost to A's.
    await addInstallment(b, 'i4', loanId: 'loan', seq: 4, syncState: 0);
    await addInstallment(b, 'i5', loanId: 'loan', seq: 5, syncState: 0);

    await engine(b, remote).syncOnce();

    for (final id in ['i4', 'i5']) {
      final row = (await localRow(b, 'loan_installments', id))!;
      expect(row['deleted_at'], isNotNull, reason: id);
      expect(row['sync_state'], 1, reason: id);
    }
    expect((await localRow(b, 'loan_installments', 'i3'))!['deleted_at'], isNull);
  });
}

extension<T> on T {
  void let(void Function(T) f) => f(this);
}
