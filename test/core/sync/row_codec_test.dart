import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/sync/row_codec.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../supabase/schema_parity_test.dart' show localOnlyTables;

void main() {
  const codec = RowCodec();
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  /// A local row with one plausible value per column type.
  Map<String, Object?> sample(TableInfo<Table, dynamic> t) => {
    for (final c in t.$columns)
      c.name: switch (c.type) {
        DriftSqlType.bool => 1,
        DriftSqlType.int => 12345,
        _ => 'v-${c.name}',
      },
  };

  test('round-trips a row of every synced table', () {
    for (final t in db.allTables.where((t) => !localOnlyTables.contains(t.actualTableName))) {
      final local = sample(t)..['server_updated_at'] = 1700000000123;
      final remote = codec.toRemote(t, local, 'u1');
      remote['server_updated_at'] = msToIso(1700000000123);
      final back = codec.fromRemote(t, remote);
      expect(back, {...local, 'user_id': 'u1'}..remove('sync_state'), reason: t.actualTableName);
    }
  });

  test('toRemote drops local-only columns and forces user_id', () {
    final local = sample(db.accounts)..['user_id'] = 'someone-else';
    final remote = codec.toRemote(db.accounts, local, 'me');
    expect(remote.containsKey('sync_state'), isFalse);
    expect(remote.containsKey('server_updated_at'), isFalse);
    expect(remote['user_id'], 'me');
  });

  test('booleans are bool remotely and 0/1 locally', () {
    final local = sample(db.accounts)
      ..['is_archived'] = 0
      ..['include_in_net_worth'] = 1;
    final remote = codec.toRemote(db.accounts, local, 'u');
    expect(remote['is_archived'], false);
    expect(remote['include_in_net_worth'], true);
    final back = codec.fromRemote(db.accounts, remote..['server_updated_at'] = null);
    expect(back['is_archived'], 0);
    expect(back['include_in_net_worth'], 1);
  });

  test('nullable values stay null', () {
    final local = sample(db.accounts)..['deleted_at'] = null;
    final remote = codec.toRemote(db.accounts, local, 'u');
    expect(remote['deleted_at'], isNull);
    expect(codec.fromRemote(db.accounts, remote)['server_updated_at'], isNull);
  });

  test('server_updated_at keeps whole milliseconds and drops microseconds', () {
    final row = codec.toRemote(db.accounts, sample(db.accounts), 'u')
      ..['server_updated_at'] = '2026-12-15T10:00:00.123456+00:00';
    expect(
      codec.fromRemote(db.accounts, row)['server_updated_at'],
      DateTime.utc(2026, 12, 15, 10, 0, 0, 123).millisecondsSinceEpoch,
    );
    expect(isoToMs(msToIso(1700000000123)), 1700000000123);
  });

  test('microsecond cursor keeps every digit and round-trips', () {
    const iso = '2026-12-15T10:00:00.123456+00:00';
    final us = DateTime.utc(2026, 12, 15, 10).millisecondsSinceEpoch * 1000 + 123456;
    expect(isoToUs(iso), us);
    expect(isoToUs('2026-12-15T10:00:00+00:00'), us - 123456);
    expect(isoToUs('2026-12-15T10:00:00.5Z'), us - 123456 + 500000);
    expect(usToIso(us), '2026-12-15T10:00:00.123456Z');
    expect(isoToUs(usToIso(us)), us);
    expect(serverUpdatedAtUs({'server_updated_at': iso}), us);
  });

  test('large integers stay exact and doubles are refused', () {
    const big = 1000000000000000;
    final local = sample(db.transactions)..['amount_minor'] = big;
    final remote = codec.toRemote(db.transactions, local, 'u');
    expect(remote['amount_minor'], big);
    expect(remote['amount_minor'], isA<int>());
    local['amount_minor'] = 1.5; // a real fraction is never allowed
    expect(() => codec.toRemote(db.transactions, local, 'u'), throwsFormatException);
  });
}
