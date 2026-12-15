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

  test('server_updated_at grows with every accepted write', () async {
    await remote.push('accounts', [_account('a1'), _account('a2')]);
    final rows = await remote.pull('accounts', sinceMs: 0, limit: 10);
    final stamps = [for (final r in rows) isoToMs(r['server_updated_at']! as String)];
    expect(stamps[0], lessThan(stamps[1]));
  });

  test('last write wins by updated_at; stale writes are ignored', () async {
    await remote.push('accounts', [_account('a1', updatedAt: 20, name: 'New')]);
    final result = await remote.push('accounts', [_account('a1', updatedAt: 10, name: 'Old')]);
    expect(result.single, isA<PushAccepted>());
    expect(remote.rows('accounts')['a1']!['name'], 'New');
    await remote.push('accounts', [_account('a1', updatedAt: 30, name: 'Newer')]);
    expect(remote.rows('accounts')['a1']!['name'], 'Newer');
  });

  test('pull pages by cursor, oldest first', () async {
    await remote.push('accounts', [for (var i = 0; i < 5; i++) _account('a$i')]);
    var since = 0;
    final seen = <String>[];
    while (true) {
      final page = await remote.pull('accounts', sinceMs: since, limit: 2);
      if (page.isEmpty) break;
      expect(page.length, lessThanOrEqualTo(2));
      seen.addAll([for (final r in page) r['id']! as String]);
      since = isoToMs(page.last['server_updated_at']! as String);
    }
    expect(seen, ['a0', 'a1', 'a2', 'a3', 'a4']);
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
    expect(await b.pull('accounts', sinceMs: 0, limit: 10), isEmpty);
  });

  test('failOnCall throws a network error once', () async {
    remote.failOnCall(2);
    await remote.serverNowMs();
    await expectLater(remote.serverNowMs(), throwsA(isA<SyncNetworkException>()));
    await remote.serverNowMs();
  });
}
