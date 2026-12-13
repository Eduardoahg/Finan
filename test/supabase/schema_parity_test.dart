import 'dart:io';

import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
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
];

/// Sync tables with foreign keys to other rows: they need an owner trigger.
const ownerTables = [
  'categories',
  'income_sources',
  'recurring_rules',
  'transactions',
  'transaction_tags',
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
  return columns;
}

void main() {
  final sql = _readMigrations();

  test('core tables have rls, policies and sync trigger', () {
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
    final missing = [
      for (final t in ownerTables)
        if (!sql.contains('create trigger trg_${t}_owner before insert or update on public.$t')) t,
    ];
    expect(missing, isEmpty);
    final last = sql.lastIndexOf('create trigger trg_transactions_owner');
    final body = sql.substring(last, sql.indexOf(';', last));
    expect(body, contains("'recurring_rule_id', 'recurring_rules'"));
  });

  test('unique indexes on transactions start with user_id', () {
    // Later migrations override earlier ones: keep the last definition per name.
    final firstColumn = <String, String>{};
    final statement = RegExp(
      r'(drop index (?:if exists )?public\.(\w+))|'
      r'(create unique index (\w+)\s+on public\.transactions \(\s*(\w+))',
    );
    for (final m in statement.allMatches(sql)) {
      if (m.group(1) != null) {
        firstColumn.remove(m.group(2));
      } else {
        firstColumn[m.group(4)!] = m.group(5)!;
      }
    }
    expect(firstColumn, isNotEmpty);
    expect({
      for (final e in firstColumn.entries)
        if (e.value != 'user_id') e.key: e.value,
    }, isEmpty);
  });

  test('core tables match drift columns', () {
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
}
