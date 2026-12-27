import 'dart:io';

import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/sync/sync_tables.dart';
import 'package:flutter_test/flutter_test.dart';

/// Tables that sync with Supabase and must exist on the server.
const syncTables = [
  'user_settings',
  'accounts',
  'categories',
  'counterparties',
  'income_sources',
  'tags',
  'transactions',
  'transaction_tags',
  'exchange_rates',
  'recurring_rules',
  'loans',
  'loan_installments',
  'loan_payments',
  'loan_rate_changes',
  'loan_insurances',
  'loan_guarantees',
  'savings_profiles',
  'savings_rates',
  'savings_goals',
  'goal_contributions',
  'couriers',
  'online_purchases',
  'card_statement_notes',
];

/// Drift tables that never leave the device.
const localOnlyTables = {
  'recurring_pending_notices',
  'app_meta',
  'sync_cursors',
  'pending_items',
  'processed_messages',
};

/// Server tables that are not synced and have no Drift table.
const serverOnlyTables = {'bug_reports'};

/// Sync tables with foreign keys to other rows: they need an owner trigger.
const ownerTables = [
  'categories',
  'income_sources',
  'recurring_rules',
  'transactions',
  'transaction_tags',
  'loans',
  'loan_installments',
  'loan_payments',
  'loan_rate_changes',
  'loan_insurances',
  'loan_guarantees',
  'savings_profiles',
  'savings_rates',
  'savings_goals',
  'goal_contributions',
  'online_purchases',
  'card_statement_notes',
];

/// Lines inside `create table` that declare constraints, not columns.
const _constraintKeywords = {'constraint', 'check', 'unique', 'primary', 'foreign', 'exclude'};

/// All migration files concatenated, lower-cased, with `--` comments removed.
String _readMigrations() {
  final dir = Directory('supabase/migrations');
  if (!dir.existsSync()) return '';
  final files = dir.listSync().whereType<File>().where((f) => f.path.endsWith('.sql')).toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  return files
      .map((f) => f.readAsStringSync().replaceAll('\r\n', '\n'))
      .join('\n')
      .split('\n')
      .map((l) {
        final i = l.indexOf('--');
        return i < 0 ? l : l.substring(0, i);
      })
      .join('\n')
      .toLowerCase();
}

/// Column names of `create table public.<table> (...)`, or null if absent.
///
/// Expects each column or constraint to start a line indented by exactly two
/// spaces (continuation lines are indented further) and the closing `);` on
/// its own line.
Set<String>? _serverColumns(String sql, String table) {
  final start = RegExp('create table public\\.$table \\(\n').firstMatch(sql);
  if (start == null) return null;
  final end = sql.indexOf('\n);', start.end);
  final columnStart = RegExp(r'^  ("?[a-z_][a-z0-9_]*"?)\s');
  final columns = <String>{};
  for (final line in sql.substring(start.end, end).split('\n')) {
    final match = columnStart.firstMatch(line);
    if (match == null) continue;
    final name = match.group(1)!.replaceAll('"', '');
    if (_constraintKeywords.contains(name)) continue;
    columns.add(name);
  }
  // Columns added by later migrations.
  for (final alter in RegExp('alter table public\\.$table\\s([^;]*);').allMatches(sql)) {
    for (final m in RegExp(r'add column (?:if not exists )?(\w+)').allMatches(alter.group(1)!)) {
      columns.add(m.group(1)!);
    }
  }
  return columns;
}

/// (column, referenced table) pairs of every row foreign key of [table]:
/// inline `references public.<t>` columns plus later
/// `alter table ... add constraint ... foreign key (<c>) references public.<t>`.
Set<String> _foreignKeys(String sql, String table) {
  final pairs = <String>{};
  final start = RegExp('create table public\\.$table \\(\n').firstMatch(sql);
  if (start != null) {
    final body = sql.substring(start.end, sql.indexOf('\n);', start.end));
    for (final m in RegExp(
      r'^  (\w+) uuid [^\n]*references public\.(\w+)',
      multiLine: true,
    ).allMatches(body)) {
      pairs.add("'${m.group(1)}', '${m.group(2)}'");
    }
  }
  final altered = RegExp(
    'alter table public\\.$table\\s+add constraint \\w+\\s+'
    r'foreign key \((\w+)\) references public\.(\w+)',
  );
  for (final m in altered.allMatches(sql)) {
    pairs.add("'${m.group(1)}', '${m.group(2)}'");
  }
  return pairs;
}

final _uniqueIndex = RegExp(
  r'(drop index (?:if exists )?public\.(\w+))|'
  r'(create unique index (\w+)\s+on public\.(\w+) \(([^)]*)\)([^;]*);)',
);

/// Live unique indexes of the server by name (later migrations override
/// earlier ones), as `table` + comma-joined columns + whether partial.
List<({String table, String columns, bool partial})> _serverUniqueIndexes(String sql) {
  final byName = <String, ({String table, String columns, bool partial})>{};
  for (final m in _uniqueIndex.allMatches(sql)) {
    if (m.group(1) != null) {
      byName.remove(m.group(2));
    } else {
      byName[m.group(4)!] = (
        table: m.group(5)!,
        columns: m.group(6)!.split(',').map((c) => c.trim()).join(','),
        partial: m.group(7)!.contains('where deleted_at is null'),
      );
    }
  }
  return byName.values.toList();
}

/// Unique keys of the server as `table` to `{columns: partial}`; includes the
/// inline `user_id ... unique` of user_settings (not partial).
Map<String, Map<String, bool>> _serverUniqueKeys(String sql) {
  expect(sql, contains('user_id uuid not null unique references auth.users'));
  final keys = <String, Map<String, bool>>{
    'user_settings': {'user_id': false},
  };
  for (final i in _serverUniqueIndexes(sql)) {
    (keys[i.table] ??= {})[i.columns] = i.partial;
  }
  return keys;
}

/// Comma-joined column lists of the unique indexes of [table] in Drift.
Future<Set<String>> _localUniqueKeys(AppDatabase db, String table) async {
  final keys = <String>{};
  final indexes = await db.customSelect('PRAGMA index_list($table)').get();
  for (final index in indexes) {
    if (index.read<int>('unique') != 1) continue;
    final name = index.read<String>('name');
    final columns = await db.customSelect('PRAGMA index_info($name)').get();
    keys.add(columns.map((c) => c.read<String>('name')).join(','));
  }
  return keys;
}

void main() {
  final sql = _readMigrations();

  test('sync tables have rls, policies and sync trigger', () {
    final missing = <String>[];
    for (final t in syncTables) {
      final required = [
        'create table public.$t (',
        'alter table public.$t enable row level security;',
        'alter table public.$t force row level security;',
        'create policy ${t}_select on public.$t',
        'create policy ${t}_insert on public.$t',
        'create policy ${t}_update on public.$t',
        'revoke all on public.$t from anon;',
        'revoke delete, truncate, references, trigger on public.$t from authenticated;',
        'create trigger trg_${t}_sync before insert or update on public.$t',
      ];
      for (final r in required) {
        if (!sql.contains(r)) missing.add(r);
      }
    }
    expect(missing, isEmpty);
    expect(sql, isNot(contains('for delete')));
  });

  test('every policy checks the owner', () {
    final weak = <String>[];
    for (final t in syncTables) {
      for (final op in ['select', 'insert', 'update']) {
        final start = sql.indexOf('create policy ${t}_$op on public.$t');
        if (start < 0) {
          weak.add('${t}_$op missing');
          continue;
        }
        final body = sql.substring(start, sql.indexOf(';', start));
        final checks = '(select auth.uid()) = user_id'.allMatches(body).length;
        if (checks < (op == 'update' ? 2 : 1)) weak.add('${t}_$op');
      }
    }
    expect(weak, isEmpty);
  });

  test('tables with foreign keys have an owner trigger', () {
    final withForeignKeys = [
      for (final t in syncTables)
        if (_foreignKeys(sql, t).isNotEmpty) t,
    ];
    expect(ownerTables.toSet(), withForeignKeys.toSet());
    final uncovered = <String, List<String>>{};
    for (final t in ownerTables) {
      final last = sql.lastIndexOf(
        'create trigger trg_${t}_owner before insert or update on public.$t',
      );
      if (last < 0) {
        uncovered[t] = ['no trigger'];
        continue;
      }
      final body = sql.substring(last, sql.indexOf(';', last));
      final missing = [
        for (final pair in _foreignKeys(sql, t))
          if (!body.contains(pair)) pair,
      ];
      if (missing.isNotEmpty) uncovered[t] = missing;
    }
    expect(uncovered, isEmpty);
    final last = sql.lastIndexOf('create trigger trg_transactions_owner');
    final body = sql.substring(last, sql.indexOf(';', last));
    for (final pair in [
      "'account_id', 'accounts'",
      "'to_account_id', 'accounts'",
      "'category_id', 'categories'",
      "'income_source_id', 'income_sources'",
      "'counterparty_id', 'counterparties'",
      "'recurring_rule_id', 'recurring_rules'",
      "'loan_id', 'loans'",
      "'online_purchase_id', 'online_purchases'",
    ]) {
      expect(body, contains(pair));
    }
  });

  test('unique indexes start with user_id', () {
    // Later migrations override earlier ones: keep the last definition per name.
    final firstColumn = <String, String>{};
    final statement = RegExp(
      r'(drop index (?:if exists )?public\.(\w+))|'
      r'(create unique index (\w+)\s+on public\.\w+ \(\s*(\w+))',
    );
    for (final m in statement.allMatches(sql)) {
      if (m.group(1) != null) {
        firstColumn.remove(m.group(2));
      } else {
        firstColumn[m.group(4)!] = m.group(5)!;
      }
    }
    for (final name in [
      'idx_tx_recurring_occurrence',
      'idx_tx_purchase_role',
      'idx_installment_seq',
      'idx_loan_rate_change_day',
      'idx_loan_guarantee_account',
      'idx_savings_profile_account',
      'idx_savings_rate_day',
      'idx_goal_contribution_tx',
      'idx_card_statement_note',
    ]) {
      expect(firstColumn, contains(name));
    }
    expect({
      for (final e in firstColumn.entries)
        if (e.value != 'user_id') e.key: e.value,
    }, isEmpty);
  });

  test('exactly 23 sync tables', () {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final driftSynced = {
      for (final t in db.allTables)
        if (!localOnlyTables.contains(t.actualTableName)) t.actualTableName,
    };
    expect(syncTables, hasLength(23));
    expect(syncTables.toSet(), driftSynced);
    final created = RegExp(r'create table public\.(\w+) \(').allMatches(sql).map((m) => m.group(1));
    expect(created.toSet().difference(serverOnlyTables), driftSynced);
  });

  test('sync tables match drift columns', () {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final drift = {
      for (final t in db.allTables)
        t.actualTableName: {
          for (final c in t.$columns)
            if (c.name != 'sync_state') c.name,
        },
    };
    for (final t in syncTables) {
      expect(drift[t], isNotNull, reason: 'Drift has no table $t');
      expect(_serverColumns(sql, t), drift[t], reason: 'columns of $t');
    }
  });
  test('syncTableOrder holds exactly the sync tables, parents first', () {
    expect(syncTableOrder, hasLength(syncTables.length));
    expect(syncTableOrder.toSet(), syncTables.toSet());
    for (final fk in syncForeignKeys) {
      if (fk.childTable == fk.parentTable) continue;
      expect(
        syncTableOrder.indexOf(fk.parentTable),
        lessThan(syncTableOrder.indexOf(fk.childTable)),
        reason: '${fk.parentTable} before ${fk.childTable}',
      );
    }
  });

  test('syncForeignKeys match the server migrations exactly', () {
    for (final t in syncTables) {
      final declared = {
        for (final fk in syncForeignKeys)
          if (fk.childTable == t) "'${fk.column}', '${fk.parentTable}'",
      };
      expect(declared, _foreignKeys(sql, t), reason: 'foreign keys of $t');
    }
  });

  test('syncForeignKeys match the local Drift foreign keys', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    for (final t in syncTables) {
      final rows = await db.customSelect('PRAGMA foreign_key_list($t)').get();
      final local = {
        for (final r in rows) "'${r.read<String>('from')}', '${r.read<String>('table')}'",
      };
      final declared = {
        for (final fk in syncForeignKeys)
          if (fk.childTable == t) "'${fk.column}', '${fk.parentTable}'",
      };
      // transactions.recurring_rule_id has no foreign key on either side.
      expect(local, declared, reason: 'foreign keys of $t');
    }
  });

  test('naturalKeys exist as unique indexes on the server and locally', () async {
    final server = _serverUniqueKeys(sql);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    for (final entry in naturalKeys.entries) {
      for (final key in entry.value) {
        final serverKey = key.first == 'user_id' ? 'user_id' : ['user_id', ...key].join(',');
        expect(server[entry.key], contains(serverKey), reason: 'server key ${entry.key} $key');
        // user_settings is a single-row table in a one-account database: no
        // local unique index on user_id (it is null until the first sync).
        if (entry.key == 'user_settings') continue;
        final local = await _localUniqueKeys(db, entry.key);
        expect(local, contains(key.join(',')), reason: 'local key ${entry.key} $key');
      }
    }
  });

  test('tombstoneNaturalKeys are exactly the non-partial server keys', () {
    final server = _serverUniqueKeys(sql);
    for (final entry in naturalKeys.entries) {
      for (final key in entry.value) {
        final serverKey = key.first == 'user_id' ? 'user_id' : ['user_id', ...key].join(',');
        final tombstone = (tombstoneNaturalKeys[entry.key] ?? const <List<String>>[]).any(
          (k) => k.join() == key.join(),
        );
        expect(server[entry.key]![serverKey], !tombstone, reason: 'partial? ${entry.key} $key');
      }
    }
  });
}
