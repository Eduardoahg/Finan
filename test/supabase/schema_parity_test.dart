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
        'create trigger trg_${t}_sync before insert or update on public.$t',
      ];
      for (final r in required) {
        if (!sql.contains(r)) missing.add(r);
      }
    }
    expect(missing, isEmpty);
    expect(sql, isNot(contains('for delete')));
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
