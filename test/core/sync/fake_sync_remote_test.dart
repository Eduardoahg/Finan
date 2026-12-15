import 'package:finan_app/core/sync/row_codec.dart';
import 'package:finan_app/core/sync/sync_remote.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_sync_remote.dart';

RemoteRow _account(String id, {int updatedAt = 10, String name = 'Cash', String user = 'user-1'}) =>
    {
      'id': id,
      'user_id': user,
      'created_at': 1,
      'updated_at': updatedAt,
      'deleted_at': null,
      'name': name,
    };

RemoteRow _tx(String id, {String? rule, String? due, int updatedAt = 10, int? deletedAt}) => {
  'id': id,
  'user_id': 'user-1',
  'created_at': 1,
  'updated_at': updatedAt,
  'deleted_at': deletedAt,
  'account_id': 'a1',
  'recurring_rule_id': rule,
  'recurring_due_on': due,
  'online_purchase_id': null,
  'purchase_role': null,
};

void main() {
  late FakeSyncRemote remote;
  setUp(() => remote = FakeSyncRemote());

  test('server_updated_at grows across pushes and is shared inside one', () async {
    await remote.push('accounts', [_account('a1'), _account('a2')]);
    await remote.push('accounts', [_account('a3')]);
    final rows = await remote.pull('accounts', since: SyncCursor.start, limit: 10);
    final stamps = [for (final r in rows) serverUpdatedAtUs(r)];
    expect(stamps[0], stamps[1]);
    expect(stamps[1], lessThan(stamps[2]));
  });

  test('per-row stamps when sharedBatchStamp is off', () async {
    final solo = FakeSyncRemote(sharedBatchStamp: false);
    await solo.push('accounts', [_account('a1'), _account('a2')]);
    final rows = await solo.pull('accounts', since: SyncCursor.start, limit: 10);
    expect(serverUpdatedAtUs(rows[0]), lessThan(serverUpdatedAtUs(rows[1])));
  });

  test('last write wins by updated_at; stale writes are dropped and reported', () async {
    await remote.push('accounts', [_account('a1', updatedAt: 20, name: 'New')]);
    final result = await remote.push('accounts', [_account('a1', updatedAt: 10, name: 'Old')]);
    expect(result.single, isA<PushStale>());
    expect(remote.rows('accounts')['a1']!['name'], 'New');
    await remote.push('accounts', [_account('a1', updatedAt: 30, name: 'Newer')]);
    expect(remote.rows('accounts')['a1']!['name'], 'Newer');
  });

  Future<List<String>> pageAll(FakeSyncRemote r, String table, int limit) async {
    var since = SyncCursor.start;
    final seen = <String>[];
    while (true) {
      final page = await r.pull(table, since: since, limit: limit);
      if (page.isEmpty) return seen;
      expect(page.length, lessThanOrEqualTo(limit));
      seen.addAll([for (final row in page) row['id']! as String]);
      since = SyncCursor(serverUpdatedAtUs(page.last), page.last['id']! as String);
    }
  }

  test('pull pages by cursor, oldest first', () async {
    for (var i = 0; i < 5; i++) {
      await remote.push('accounts', [_account('a$i')]);
    }
    expect(await pageAll(remote, 'accounts', 2), ['a0', 'a1', 'a2', 'a3', 'a4']);
  });

  test('more rows than the limit sharing one stamp page with no skips or repeats', () async {
    final ids = [for (var i = 0; i < 7; i++) 'id-${String.fromCharCode(103 - i)}'];
    await remote.push('accounts', [for (final id in ids) _account(id)]);
    await remote.push('accounts', [_account('z-later')]);
    final seen = await pageAll(remote, 'accounts', 3);
    expect(
      seen,
      [...ids]
        ..sort()
        ..add('z-later'),
    );
    expect(seen.toSet(), hasLength(seen.length));
  });

  test('duplicate live natural key is refused; deleted partial keys are free', () async {
    await remote.push('accounts', [_account('a1')]);
    await remote.push('transactions', [_tx('t1', rule: 'r', due: '2026-01-01')]);
    final dup = await remote.push('transactions', [_tx('t2', rule: 'r', due: '2026-01-01')]);
    expect(dup.single, isA<PushDuplicateKey>());
    // Same id again is an update, not a duplicate.
    final again = await remote.push('transactions', [
      _tx('t1', rule: 'r', due: '2026-01-01', updatedAt: 20),
    ]);
    expect(again.single, isA<PushAccepted>());
  });

  test('tombstones still hold non-partial keys', () async {
    await remote.push('accounts', [_account('a1')]);
    await remote.push('transactions', [_tx('t1', rule: 'r', due: '2026-01-01', deletedAt: 5)]);
    final dup = await remote.push('transactions', [_tx('t2', rule: 'r', due: '2026-01-01')]);
    expect(dup.single, isA<PushDuplicateKey>());
    final found = await remote.findByNaturalKey('transactions', {
      'recurring_rule_id': 'r',
      'recurring_due_on': '2026-01-01',
    });
    expect(found!['id'], 't1');
    expect(
      await remote.findByNaturalKey('transactions', {
        'recurring_rule_id': 'x',
        'recurring_due_on': 'y',
      }),
      isNull,
    );
  });

  test('findByNaturalKey returns the live row even when tombstones share the key', () async {
    await remote.push('accounts', [_account('a1')]);
    await remote.push('online_purchases', [
      {'id': 'p1', 'user_id': 'user-1', 'created_at': 1, 'updated_at': 1, 'deleted_at': null},
    ]);
    RemoteRow tx(String id, {int? deletedAt, int updatedAt = 10}) => {
      ..._tx(id, deletedAt: deletedAt, updatedAt: updatedAt),
      'online_purchase_id': 'p1',
      'purchase_role': 'product',
    };
    // Partial key: tombstones do not hold it, so a live row can coexist.
    await remote.push('transactions', [tx('dead-new', deletedAt: 50, updatedAt: 50)]);
    await remote.push('transactions', [tx('live', updatedAt: 1)]);
    final key = {'online_purchase_id': 'p1', 'purchase_role': 'product'};
    expect((await remote.findByNaturalKey('transactions', key))!['id'], 'live');
  });

  test('findByNaturalKey returns the newest tombstone when no row is live', () async {
    await remote.push('accounts', [_account('a1')]);
    await remote.push('online_purchases', [
      {'id': 'p1', 'user_id': 'user-1', 'created_at': 1, 'updated_at': 1, 'deleted_at': null},
    ]);
    RemoteRow dead(String id, int updatedAt) => {
      ..._tx(id, deletedAt: updatedAt, updatedAt: updatedAt),
      'online_purchase_id': 'p1',
      'purchase_role': 'product',
    };
    await remote.push('transactions', [dead('old', 5), dead('new', 9)]);
    final key = {'online_purchase_id': 'p1', 'purchase_role': 'product'};
    expect((await remote.findByNaturalKey('transactions', key))!['id'], 'new');
  });

  test('rows of another owner and missing parents are rejected', () async {
    final other = await remote.push('accounts', [_account('a1', user: 'user-2')]);
    expect((other.single as PushRejected).code, '42501');
    final orphan = await remote.push('transactions', [_tx('t1')]);
    expect((orphan.single as PushRejected).code, '23503');
  });

  test('users do not see each other', () async {
    final server = FakeSyncServer();
    final a = FakeSyncRemote(server: server, userId: 'user-1');
    final b = FakeSyncRemote(server: server, userId: 'user-2');
    await a.push('accounts', [_account('a1')]);
    expect(await b.accountHasData(), isFalse);
    expect(await a.accountHasData(), isTrue);
    expect(await b.pull('accounts', since: SyncCursor.start, limit: 10), isEmpty);
  });

  test('failOnCall throws a network error once', () async {
    remote.failOnCall(2);
    await remote.serverNowMs();
    await expectLater(remote.serverNowMs(), throwsA(isA<SyncNetworkException>()));
    await remote.serverNowMs();
  });
}
