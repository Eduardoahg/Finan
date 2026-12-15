import 'package:drift/drift.dart';

import 'sync_remote.dart';

/// UTC milliseconds to the ISO-8601 string PostgREST filters accept.
String msToIso(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toIso8601String();

/// ISO-8601 timestamp to UTC milliseconds. Sub-millisecond digits are
/// truncated, so a pull cursor never skips a row (it may return one twice).
int isoToMs(String iso) => DateTime.parse(iso).toUtc().millisecondsSinceEpoch;

/// Converts rows between Drift (local) and Supabase (remote) shape, driven by
/// the table's columns. Integers are never routed through `double`.
class RowCodec {
  const RowCodec();

  static const _localOnly = {'sync_state', 'server_updated_at'};

  /// Local column map to a server row: drops `sync_state` and
  /// `server_updated_at`, turns 0/1 into `bool` and forces `user_id`.
  RemoteRow toRemote(
    TableInfo<Table, dynamic> table,
    Map<String, Object?> localRow,
    String userId,
  ) {
    final out = <String, Object?>{};
    for (final column in table.$columns) {
      final name = column.name;
      if (_localOnly.contains(name)) continue;
      if (name == 'user_id') {
        out[name] = userId;
        continue;
      }
      final value = localRow[name];
      out[name] = column.type == DriftSqlType.bool
          ? _toBool(table, name, value)
          : _check(table, name, value);
    }
    return out;
  }

  /// Server row to local column map: `server_updated_at` becomes ms and
  /// booleans become 0/1. `sync_state` is left to the caller.
  Map<String, Object?> fromRemote(TableInfo<Table, dynamic> table, RemoteRow row) {
    final out = <String, Object?>{};
    for (final column in table.$columns) {
      final name = column.name;
      if (name == 'sync_state') continue;
      final value = row[name];
      if (name == 'server_updated_at') {
        out[name] = switch (value) {
          null => null,
          final String iso => isoToMs(iso),
          final int ms => ms,
          _ => throw FormatException('${table.actualTableName}.$name is not a timestamp'),
        };
      } else if (column.type == DriftSqlType.bool) {
        out[name] = switch (value) {
          null => null,
          final bool b => b ? 1 : 0,
          final int i => i == 0 ? 0 : 1,
          _ => throw FormatException('${table.actualTableName}.$name is not a boolean'),
        };
      } else {
        out[name] = _check(table, name, value);
      }
    }
    return out;
  }

  bool? _toBool(TableInfo<Table, dynamic> table, String name, Object? value) => switch (value) {
    null => null,
    final bool b => b,
    final int i => i != 0,
    _ => throw FormatException('${table.actualTableName}.$name is not a boolean'),
  };

  /// Rejects `double`: money, rates and counters are always `int`.
  Object? _check(TableInfo<Table, dynamic> table, String name, Object? value) {
    if (value is double) {
      throw FormatException('${table.actualTableName}.$name is a double');
    }
    return value;
  }
}
