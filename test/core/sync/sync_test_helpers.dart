import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/seed.dart';
import 'package:finan_app/core/sync/sync_remote.dart';

import 'fake_sync_remote.dart';

const userId = 'user-1';

/// A device: an empty in-memory account database.
AppDatabase newDevice() => AppDatabase(NativeDatabase.memory(), seeder: const Seeder.none());

Future<void> addAccount(AppDatabase db, String id, {int updatedAt = 10, String name = 'Cash'}) => db
    .into(db.accounts)
    .insert(
      AccountsCompanion.insert(
        id: id,
        userId: const Value(userId),
        createdAt: 1,
        updatedAt: updatedAt,
        name: name,
        type: 'cash',
        currencyCode: 'DOP',
        openingDate: '2026-01-01',
      ),
    );

Future<void> addCategory(AppDatabase db, String id, {String? parentId, int updatedAt = 10}) => db
    .into(db.categories)
    .insert(
      CategoriesCompanion.insert(
        id: id,
        userId: const Value(userId),
        createdAt: 1,
        updatedAt: updatedAt,
        kind: 'expense',
        name: 'Cat $id',
        parentId: Value(parentId),
      ),
    );

Future<void> addTx(
  AppDatabase db,
  String id, {
  required String accountId,
  int updatedAt = 10,
  int amountMinor = 100,
  String? ruleId,
  String? dueOn,
}) => db
    .into(db.transactions)
    .insert(
      TransactionsCompanion.insert(
        id: id,
        userId: const Value(userId),
        createdAt: 1,
        updatedAt: updatedAt,
        kind: 'expense',
        occurredAt: 1,
        occurredOn: '2026-01-01',
        accountId: accountId,
        amountMinor: amountMinor,
        currencyCode: 'DOP',
        fxRateE8: 100000000,
        baseAmountMinor: amountMinor,
        recurringRuleId: Value(ruleId),
        recurringDueOn: Value(dueOn),
      ),
    );

Future<void> addTag(AppDatabase db, String id) => db
    .into(db.tags)
    .insert(
      TagsCompanion.insert(
        id: id,
        userId: const Value(userId),
        createdAt: 1,
        updatedAt: 10,
        name: 'Tag',
      ),
    );

Future<void> addTxTag(AppDatabase db, String id, String txId, String tagId) => db
    .into(db.transactionTags)
    .insert(
      TransactionTagsCompanion.insert(
        id: id,
        userId: const Value(userId),
        createdAt: 1,
        updatedAt: 10,
        transactionId: txId,
        tagId: tagId,
      ),
    );

Future<void> addSettings(AppDatabase db, String id, {int updatedAt = 10, String base = 'DOP'}) => db
    .into(db.userSettings)
    .insert(
      UserSettingsCompanion.insert(
        id: id,
        userId: const Value(userId),
        createdAt: 1,
        updatedAt: updatedAt,
        baseCurrency: base,
      ),
    );

Future<void> addNote(
  AppDatabase db,
  String id, {
  required String accountId,
  String statementOn = '2026-01-31',
  int minPayment = 500,
  int updatedAt = 10,
}) => db
    .into(db.cardStatementNotes)
    .insert(
      CardStatementNotesCompanion.insert(
        id: id,
        userId: const Value(userId),
        createdAt: 1,
        updatedAt: updatedAt,
        accountId: accountId,
        statementOn: statementOn,
        minPaymentMinor: minPayment,
      ),
    );

Future<void> addLoan(AppDatabase db, String id, {required String accountId, int term = 3}) => db
    .into(db.loans)
    .insert(
      LoansCompanion.insert(
        id: id,
        userId: const Value(userId),
        createdAt: 1,
        updatedAt: 10,
        name: 'Loan',
        direction: 'payable',
        accountId: accountId,
        principalMinor: 300000,
        currencyCode: 'DOP',
        interestRateBp: 0,
        interestMethod: 'none',
        startOn: '2026-01-01',
        frequency: 'monthly',
        termCount: Value(term),
      ),
    );

Future<void> addInstallment(
  AppDatabase db,
  String id, {
  required String loanId,
  required int seq,
  int syncState = 1,
}) => db
    .into(db.loanInstallments)
    .insert(
      LoanInstallmentsCompanion.insert(
        id: id,
        userId: const Value(userId),
        createdAt: 1,
        updatedAt: 10,
        loanId: loanId,
        seq: seq,
        dueOn: '2026-0${seq % 9 + 1}-01',
        principalMinor: 100000,
        interestMinor: 0,
        syncState: Value(syncState),
      ),
    );

/// Raw local rows of [table] (snake_case keys), ordered by id.
Future<List<Map<String, Object?>>> localRows(AppDatabase db, String table) async {
  final info = db.allTables.firstWhere((t) => t.actualTableName == table);
  final rows = await db
      .customSelect('SELECT * FROM ${info.actualTableName} ORDER BY id', readsFrom: {info})
      .get();
  return [for (final r in rows) r.data];
}

Future<Map<String, Object?>?> localRow(AppDatabase db, String table, String id) async {
  final rows = await localRows(db, table);
  for (final r in rows) {
    if (r['id'] == id) return r;
  }
  return null;
}

/// [FakeSyncRemote] with hooks to act in the middle of a cycle and to refuse
/// chosen rows.
class HookRemote extends FakeSyncRemote {
  HookRemote({required super.server, super.sharedBatchStamp});

  Future<void> Function(String table)? beforePull;
  Future<void> Function(String table, List<RemoteRow> rows)? afterPush;
  final Set<String> rejectIds = {};
  final List<(String, SyncCursor)> pulls = [];
  void Function()? duringServerNow;

  @override
  Future<int> serverNowMs() async {
    duringServerNow?.call();
    return super.serverNowMs();
  }

  @override
  Future<List<RemoteRow>> pull(
    String table, {
    required SyncCursor since,
    required int limit,
  }) async {
    pulls.add((table, since));
    await beforePull?.call(table);
    return super.pull(table, since: since, limit: limit);
  }

  @override
  Future<List<PushRowResult>> push(String table, List<RemoteRow> rows) async {
    final kept = [
      for (final r in rows)
        if (!rejectIds.contains(r['id'])) r,
    ];
    final stored = await super.push(table, kept);
    final byId = {for (final r in stored) r.id: r};
    await afterPush?.call(table, rows);
    return [for (final r in rows) byId[r['id']] ?? PushRejected(r['id']! as String, '23514')];
  }
}
