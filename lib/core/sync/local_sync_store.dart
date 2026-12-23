import 'package:drift/drift.dart';

import '../db/app_database.dart';
import '../utils/deterministic_ids.dart';
import '../utils/generated_stamp.dart';
import 'pending_row.dart';
import 'sync_remote.dart';
import 'sync_tables.dart';

/// A local row as a column map (snake_case keys, booleans as 0/1).
typedef LocalRow = Map<String, Object?>;

/// The sync engine's door to the local database. It writes rows directly,
/// bypassing the repositories, so nothing here marks rows pending unless it
/// says so.
///
/// Raw SQL only with bound variables: table and column names come from the
/// generated [TableInfo]s or from the constants in `sync_tables.dart`
/// (checked against the [TableInfo] before use).
class LocalSyncStore {
  LocalSyncStore(this.db) : _tables = {for (final t in db.allTables) t.actualTableName: t};

  final AppDatabase db;
  final Map<String, TableInfo<Table, dynamic>> _tables;

  TableInfo<Table, dynamic> table(String name) =>
      _tables[name] ?? (throw ArgumentError.value(name, 'table', 'unknown table'));

  /// [column] of [table], refusing any name the table does not have.
  String _column(String table, String column) {
    if (!this.table(table).$columns.any((c) => c.name == column)) {
      throw ArgumentError.value(column, 'column', 'not a column of $table');
    }
    return column;
  }

  Variable<Object> _v(Object? value) => Variable<Object>(value);

  Future<List<LocalRow>> _select(String table, String where, List<Object?> args) async {
    final t = this.table(table);
    final rows = await db
        .customSelect(
          'SELECT * FROM ${t.actualTableName} WHERE $where',
          variables: [for (final a in args) _v(a)],
          readsFrom: {t},
        )
        .get();
    return [for (final r in rows) r.data];
  }

  Future<void> _update(String table, String sql, List<Object?> args, {UpdateKind? kind}) =>
      db.customUpdate(
        sql,
        variables: [for (final a in args) _v(a)],
        updates: {this.table(table)},
        updateKind: kind ?? UpdateKind.update,
      );

  String _placeholders(int n) => List.filled(n, '?').join(', ');

  // ---- push side ----

  /// Ids of rows waiting for upload, in push order. In `categories`, roots
  /// come before subcategories.
  Future<List<String>> pendingIds(String table) async {
    final t = this.table(table);
    final categories = db.categories;
    final order = t.actualTableName == categories.actualTableName
        ? '(${categories.parentId.name} IS NOT NULL), id'
        : 'id';
    final rows = await db
        .customSelect(
          'SELECT id FROM ${t.actualTableName} WHERE sync_state = 1 ORDER BY $order',
          readsFrom: {t},
        )
        .get();
    return [for (final r in rows) r.read<String>('id')];
  }

  /// Rows of [ids] still pending, in the order of [ids].
  Future<List<LocalRow>> pendingRows(String table, List<String> ids) async {
    final rows = await _select(
      table,
      'sync_state = 1 AND id IN (${_placeholders(ids.length)})',
      ids,
    );
    final byId = {for (final r in rows) r['id']! as String: r};
    return [for (final id in ids) ?byId[id]];
  }

  /// Sets `sync_state` after a push, only if the row was not edited since it
  /// was read (same `updated_at`, still pending).
  Future<void> settlePushed(String table, String id, int readUpdatedAt, int state) => _update(
    table,
    'UPDATE ${this.table(table).actualTableName} SET sync_state = ? '
    'WHERE id = ? AND updated_at = ? AND sync_state = 1',
    [state, id, readUpdatedAt],
  );

  /// Every row waiting for upload, with its stamp.
  Future<Set<PendingRow>> pendingSnapshot() async {
    final pending = <PendingRow>{};
    for (final name in syncTableOrder) {
      final t = table(name);
      final rows = await db
          .customSelect(
            'SELECT id, updated_at FROM ${t.actualTableName} WHERE sync_state = 1',
            readsFrom: {t},
          )
          .get();
      for (final r in rows) {
        pending.add((table: name, id: r.read<String>('id'), updatedAt: r.read<int>('updated_at')));
      }
    }
    return pending;
  }

  Future<int> countState(int state) async {
    var total = 0;
    for (final name in syncTableOrder) {
      final t = table(name);
      final row = await db
          .customSelect(
            'SELECT COUNT(*) AS c FROM ${t.actualTableName} WHERE sync_state = ?',
            variables: [Variable<int>(state)],
            readsFrom: {t},
          )
          .getSingle();
      total += row.read<int>('c');
    }
    return total;
  }

  // ---- pull side ----

  Future<LocalRow?> byId(String table, String id) async {
    final rows = await _select(table, 'id = ?', [id]);
    return rows.isEmpty ? null : rows.single;
  }

  /// Inserts or overwrites [row] (every column) with [syncState].
  Future<void> upsert(String table, LocalRow row, {required int syncState}) {
    final t = this.table(table);
    final names = [for (final c in t.$columns) c.name];
    final values = [for (final n in names) n == 'sync_state' ? syncState : row[n]];
    final updates = [
      for (final n in names)
        if (n != 'id') '$n = excluded.$n',
    ].join(', ');
    return _update(
      table,
      'INSERT INTO ${t.actualTableName} (${names.join(', ')}) '
      'VALUES (${_placeholders(names.length)}) '
      'ON CONFLICT(id) DO UPDATE SET $updates',
      values,
      kind: UpdateKind.insert,
    );
  }

  /// Ids among [ids] that exist in [table] (live or tombstone).
  Future<Set<String>> existingIds(String table, Set<String> ids) async {
    final found = <String>{};
    final list = ids.toList();
    for (var i = 0; i < list.length; i += 500) {
      final chunk = list.sublist(i, i + 500 > list.length ? list.length : i + 500);
      final t = this.table(table);
      final rows = await db
          .customSelect(
            'SELECT id FROM ${t.actualTableName} WHERE id IN (${_placeholders(chunk.length)})',
            variables: [for (final id in chunk) Variable<String>(id)],
            readsFrom: {t},
          )
          .get();
      found.addAll(rows.map((r) => r.read<String>('id')));
    }
    return found;
  }

  /// Ids of [rows] that cannot be written yet because a parent row (foreign
  /// key to a synced table) is not in the local database. A parent in the
  /// same batch counts as present unless it is blocked itself.
  Future<Set<String>> blockedRows(String table, List<LocalRow> rows) async {
    final fks = [
      for (final fk in syncForeignKeys)
        if (fk.childTable == table) fk,
    ];
    if (fks.isEmpty || rows.isEmpty) return {};
    final present = <String, Set<String>>{};
    for (final fk in fks) {
      final ids = {
        for (final r in rows)
          if (r[_column(table, fk.column)] case final String id) id,
      };
      present.putIfAbsent(fk.parentTable, () => {}).addAll(await existingIds(fk.parentTable, ids));
    }
    final batchIds = {for (final r in rows) r['id']! as String};
    final blocked = <String>{};
    var changed = true;
    while (changed) {
      changed = false;
      for (final r in rows) {
        final id = r['id']! as String;
        if (blocked.contains(id)) continue;
        for (final fk in fks) {
          final parent = r[fk.column];
          if (parent is! String) continue;
          final ok =
              present[fk.parentTable]!.contains(parent) ||
              (fk.parentTable == table && batchIds.contains(parent) && !blocked.contains(parent));
          if (!ok) {
            blocked.add(id);
            changed = true;
            break;
          }
        }
      }
    }
    return blocked;
  }

  /// Other local rows holding a natural key of [row]: `(key, other id)`.
  /// Keys with a null never collide; keys outside [tombstoneNaturalKeys] only
  /// bind live rows. A null local `user_id` is the session's own.
  Future<List<(List<String>, String)>> collisions(String table, LocalRow row) async {
    final out = <(List<String>, String)>[];
    final live = row['deleted_at'] == null;
    for (final key in naturalKeys[table] ?? const <List<String>>[]) {
      if (key.any((c) => row[c] == null)) continue;
      final bindsTombstones = isTombstoneKey(table, key);
      if (!live && !bindsTombstones) continue;
      final where = [
        'id <> ?',
        for (final c in key)
          c == 'user_id' ? '(user_id = ? OR user_id IS NULL)' : '${_column(table, c)} = ?',
        if (!bindsTombstones) 'deleted_at IS NULL',
      ].join(' AND ');
      final others = await _select(table, where, [row['id'], for (final c in key) row[c]]);
      out.addAll([for (final o in others) (key, o['id']! as String)]);
    }
    return out;
  }

  /// Points every synced foreign key to [fromId] in [parentTable] at [toId];
  /// the touched children are stamped and marked pending.
  Future<void> repoint(String parentTable, String fromId, String toId, int stamp) async {
    for (final fk in syncForeignKeys) {
      if (fk.parentTable != parentTable) continue;
      final column = _column(fk.childTable, fk.column);
      await _update(
        fk.childTable,
        'UPDATE ${table(fk.childTable).actualTableName} '
        'SET $column = ?, updated_at = ?, sync_state = 1 WHERE $column = ?',
        [toId, stamp, fromId],
      );
    }
  }

  /// Soft-deletes [id] (keeps an earlier `deleted_at`) with [syncState].
  Future<void> tombstone(String table, String id, int stamp, {required int syncState}) => _update(
    table,
    'UPDATE ${this.table(table).actualTableName} '
    'SET deleted_at = COALESCE(deleted_at, ?), updated_at = ?, sync_state = ? WHERE id = ?',
    [stamp, stamp, syncState, id],
  );

  /// Clears the nullable columns of [key] on row [id] (never `user_id`). With
  /// [stamp] the change is an edit to upload; without it the row keeps its
  /// stamp and `sync_state`.
  Future<void> clearKey(String table, String id, List<String> key, {int? stamp}) async {
    final t = this.table(table);
    final nullable = [
      for (final c in t.$columns)
        if (key.contains(c.name) && c.name != 'user_id' && c.$nullable) c.name,
    ];
    if (nullable.isEmpty) return;
    await _update(
      table,
      'UPDATE ${t.actualTableName} SET ${nullable.map((c) => '$c = NULL').join(', ')}'
      '${stamp == null ? '' : ', updated_at = ?, sync_state = 1'} WHERE id = ?',
      [?stamp, id],
    );
  }

  /// Changes the primary key of row [fromId] to [toId].
  Future<void> rekey(String table, String fromId, String toId) => _update(
    table,
    'UPDATE ${this.table(table).actualTableName} SET id = ? WHERE id = ?',
    [toId, fromId],
  );

  /// Tombstones live installments whose `seq` is past their loan's term. The
  /// new stamp always passes the row's own (it may come from a clock that
  /// ran ahead); otherwise the server would return the live row every time.
  /// Returns how many rows changed.
  Future<int> tombstoneInstallmentsBeyondTerm(int stamp) {
    final i = db.loanInstallments;
    final l = db.loans;
    final inst = i.actualTableName;
    final term = l.termCount.name;
    return db.customUpdate(
      'UPDATE $inst SET ${i.deletedAt.name} = ?, '
      '${i.updatedAt.name} = MAX(?, ${i.updatedAt.name} + 1), ${i.syncState.name} = 1 '
      'WHERE ${i.deletedAt.name} IS NULL AND ${i.seq.name} > ('
      'SELECT l.$term FROM ${l.actualTableName} l '
      'WHERE l.${l.id.name} = $inst.${i.loanId.name} AND l.$term IS NOT NULL)',
      variables: [Variable<int>(stamp), Variable<int>(stamp)],
      updates: {i},
    );
  }

  /// Settles what an automatic card plan posting left behind when the user
  /// had decided otherwise on another device. The rows of the user are never
  /// touched; the automatic payment of an installment becomes a tombstone when
  /// - payments made by hand also cover the installment, so that together
  ///   they exceed it (one that only completes it stays), or
  /// - the user undid its posting (the installment is skipped and does not
  ///   count it; undoing only a hand payment that completed it leaves it), or
  /// - its loan or the installment itself was deleted;
  ///
  /// and so does every transaction of an automatic payment that is deleted or
  /// does not name it. Each stamp is one past the row's own, so every device
  /// writes the same. Returns how many rows changed.
  Future<int> voidSupersededAutoPayments() => db.transaction(() async {
    final p = db.loanPayments;
    final i = db.loanInstallments;
    final l = db.loans;
    final rows = await (db.select(p).join([
      innerJoin(i, i.id.equalsExp(p.installmentId)),
      innerJoin(l, l.id.equalsExp(p.loanId)),
    ])..where(l.cardAccountId.isNotNull() & p.kind.equals('installment'))).get();
    final paymentCount = <String, int>{};
    for (final r in rows) {
      paymentCount.update(r.readTable(p).installmentId!, (n) => n + 1, ifAbsent: () => 1);
    }
    // Number of each automatic payment in the series of its installment.
    final autoN = <String, int>{
      for (final MapEntry(key: installmentId, value: count) in paymentCount.entries)
        for (var n = 0; n < count; n++) DeterministicIds.installmentPayment(installmentId, n): n,
    };
    int applied(LoanPaymentRow row) => row.principalMinor + row.interestMinor + row.insuranceMinor;
    final paidByHand = <String, int>{};
    for (final r in rows) {
      final row = r.readTable(p);
      if (row.deletedAt != null || autoN.containsKey(row.id)) continue;
      paidByHand.update(
        row.installmentId!,
        (sum) => sum + applied(row),
        ifAbsent: () => applied(row),
      );
    }
    var changed = 0;
    for (final r in rows) {
      final payment = r.readTable(p);
      final n = autoN[payment.id];
      if (n == null) continue;
      final installment = r.readTable(i);
      final total =
          installment.principalMinor + installment.interestMinor + installment.insuranceMinor;
      final byHand = paidByHand[installment.id] ?? 0;
      var live = payment.deletedAt == null;
      if (live &&
          ((byHand > 0 && byHand + applied(payment) > total) ||
              (installment.autoPostSkipped && installment.paidMinor < applied(payment)) ||
              installment.deletedAt != null ||
              r.readTable(l).deletedAt != null)) {
        final stamp = GeneratedStamp.after(payment.updatedAt);
        await tombstone(p.actualTableName, payment.id, stamp, syncState: 1);
        live = false;
        changed++;
      }
      final named = {
        payment.principalTxId,
        payment.interestTxId,
        payment.insuranceTxId,
        payment.feeTxId,
      };
      final orphanIds = [
        for (final part in InstallmentPart.values)
          if (DeterministicIds.installmentPaymentTx(installment.id, part, n) case final id
              when !live || !named.contains(id))
            id,
      ];
      if (orphanIds.isEmpty) continue;
      final orphans = await (db.select(
        db.transactions,
      )..where((t) => t.id.isIn(orphanIds) & t.deletedAt.isNull())).get();
      for (final tx in orphans) {
        final stamp = GeneratedStamp.after(tx.updatedAt);
        await tombstone(db.transactions.actualTableName, tx.id, stamp, syncState: 1);
        changed++;
      }
    }
    return changed;
  });

  // ---- cursors and metadata ----

  Future<SyncCursor?> readCursor(String table) async {
    final row = await (db.select(
      db.syncCursors,
    )..where((c) => c.syncedTable.equals(table))).getSingleOrNull();
    return row == null ? null : SyncCursor(row.cursorUs, row.cursorId);
  }

  Future<void> writeCursor(String table, SyncCursor cursor) => db
      .into(db.syncCursors)
      .insertOnConflictUpdate(
        SyncCursorsCompanion.insert(
          syncedTable: table,
          cursorUs: cursor.serverUpdatedAtUs,
          cursorId: Value(cursor.id),
        ),
      );

  Future<String?> readMeta(String key) async {
    final row = await (db.select(db.appMeta)..where((m) => m.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> writeMeta(String key, String value) =>
      db.into(db.appMeta).insertOnConflictUpdate(AppMetaCompanion.insert(key: key, value: value));
}

/// Whether [key] of [table] binds tombstones on the server (non-partial
/// unique index).
bool isTombstoneKey(String table, List<String> key) => _hasKey(tombstoneNaturalKeys, table, key);

/// Whether [key] of [table] is only a link (see [linkNaturalKeys]).
bool isLinkKey(String table, List<String> key) => _hasKey(linkNaturalKeys, table, key);

bool _hasKey(Map<String, List<List<String>>> keys, String table, List<String> key) =>
    (keys[table] ?? const <List<String>>[]).any(
      (k) => k.length == key.length && k.indexed.every((e) => key[e.$1] == e.$2),
    );
