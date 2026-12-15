import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/sync/sync_engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_sync_remote.dart';
import 'sync_test_helpers.dart';

/// ROADMAP criterion: two devices edit the same transaction offline; whatever
/// the sync order, both databases and the server end with the newest version.
void main() {
  late FakeSyncServer server;
  late AppDatabase a;
  late AppDatabase b;
  late SyncEngine syncA;
  late SyncEngine syncB;

  setUp(() async {
    server = FakeSyncServer();
    a = newDevice();
    b = newDevice();
    syncA = SyncEngine(
      db: a,
      remote: FakeSyncRemote(server: server),
      userId: userId,
      nowMs: () => 1000000000000,
    );
    syncB = SyncEngine(
      db: b,
      remote: FakeSyncRemote(server: server),
      userId: userId,
      nowMs: () => 1000000000000,
    );
    await addAccount(a, 'acc');
    await addTx(a, 'tx', accountId: 'acc');
    await syncA.syncOnce();
    await syncB.syncOnce();
  });

  tearDown(() async {
    await a.close();
    await b.close();
  });

  Future<void> edit(AppDatabase db, {required int amount, required int updatedAt}) =>
      db.customUpdate(
        'UPDATE transactions SET amount_minor = ?, base_amount_minor = ?, updated_at = ?, '
        "sync_state = 1 WHERE id = 'tx'",
        variables: [Variable<int>(amount), Variable<int>(amount), Variable<int>(updatedAt)],
        updates: {db.transactions},
      );

  Future<void> remove(AppDatabase db, {required int at}) => db.customUpdate(
    "UPDATE transactions SET deleted_at = ?, updated_at = ?, sync_state = 1 WHERE id = 'tx'",
    variables: [Variable<int>(at), Variable<int>(at)],
    updates: {db.transactions},
  );

  Future<void> runOrder(String order) async {
    for (final device in order.split(',')) {
      final report = await (device == 'A' ? syncA : syncB).syncOnce();
      expect(report.completed, isTrue);
    }
  }

  for (final order in ['A,B,A', 'B,A,B']) {
    test('both edit offline, B later, order $order: everyone keeps B', () async {
      await edit(a, amount: 111, updatedAt: 100);
      await edit(b, amount: 222, updatedAt: 200);

      await runOrder(order);

      expect(server.table(userId, 'transactions')['tx']!['amount_minor'], 222);
      for (final db in [a, b]) {
        final row = (await localRow(db, 'transactions', 'tx'))!;
        expect(row['amount_minor'], 222);
        expect(row['sync_state'], 0);
      }
    });

    test('A deletes after B edited, order $order: the newer tombstone wins', () async {
      await edit(b, amount: 222, updatedAt: 100);
      await remove(a, at: 200);

      await runOrder(order);

      expect(server.table(userId, 'transactions')['tx']!['deleted_at'], 200);
      for (final db in [a, b]) {
        final row = (await localRow(db, 'transactions', 'tx'))!;
        expect(row['deleted_at'], 200);
        expect(row['sync_state'], 0);
      }
    });
  }
}
