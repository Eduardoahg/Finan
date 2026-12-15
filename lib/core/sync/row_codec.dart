import 'package:drift/drift.dart';

import 'sync_remote.dart';

/// UTC milliseconds to an ISO-8601 string.
String msToIso(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toIso8601String();

/// ISO-8601 timestamp to UTC milliseconds (sub-millisecond digits dropped).
int isoToMs(String iso) => isoToUs(iso) ~/ 1000;

final _fraction = RegExp(r'\.(\d+)');

/// ISO-8601 timestamp to UTC microseconds, keeping every fractional digit up
/// to 6. The fraction is read by hand because Dart on the Web has no
/// sub-millisecond `DateTime`.
int isoToUs(String iso) {
  final match = _fraction.firstMatch(iso);
  final micros = match == null ? 0 : int.parse(match.group(1)!.padRight(6, '0').substring(0, 6));
  final whole = match == null ? iso : iso.replaceFirst(_fraction, '');
  return DateTime.parse(whole).toUtc().millisecondsSinceEpoch * 1000 + micros;
}

/// UTC microseconds to an ISO-8601 string with 6 fractional digits, which is
/// exact for PostgREST `eq` filters on `timestamptz`.
String usToIso(int us) {
  final seconds = DateTime.fromMillisecondsSinceEpoch(
    (us ~/ 1000000) * 1000,
    isUtc: true,
  ).toIso8601String().replaceFirst(RegExp(r'\.\d+Z$'), '');
  return '$seconds.${(us % 1000000).toString().padLeft(6, '0')}Z';
}

/// `server_updated_at` of a server row in microseconds: the pull cursor.
int serverUpdatedAtUs(RemoteRow row) => isoToUs(row['server_updated_at']! as String);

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
    // On the Web every int is also a double: refuse only non-integral numbers.
    if (value is double && value is! int) {
      throw FormatException('${table.actualTableName}.$name is a double');
    }
    return value;
  }
}
