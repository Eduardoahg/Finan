import 'dart:convert';

import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/utils/deterministic_ids.dart';
import 'package:finan_app/features/backup/data/json_backup_service.dart';
import 'package:finan_app/features/loans/domain/payment_split.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../loans/data/loan_fixture.dart';

const _syncTables = [
  'accounts',
  'categories',
  'counterparties',
  'income_sources',
  'tags',
  'exchange_rates',
  'recurring_rules',
  'loans',
  'loan_installments',
  'loan_rate_changes',
  'loan_insurances',
  'loan_guarantees',
  'couriers',
  'online_purchases',
  'transactions',
  'card_statement_notes',
  'loan_payments',
  'transaction_tags',
  'savings_profiles',
  'savings_rates',
  'savings_goals',
  'goal_contributions',
];

/// Makes any physical DELETE on a sync table fail the statement.
Future<void> _forbidHardDeletes(AppDatabase db) async {
  for (final t in _syncTables) {
    await db.customStatement(
      'CREATE TRIGGER no_del_$t BEFORE DELETE ON $t '
      "BEGIN SELECT RAISE(ABORT, 'hard delete on $t'); END",
    );
  }
}

Future<Set<String>> _ids(AppDatabase db, String table) async => {
  for (final r in await db.customSelect('SELECT id FROM $table').get()) r.read<String>('id'),
};

SplitParts _full(LoanInstallmentRow i) => (
  feeMinor: i.feeMinor,
  insuranceMinor: 0,
  interestMinor: i.interestMinor,
  principalMinor: i.principalMinor,
);

void main() {
  late LoanFixture source;
  late LoanFixture target;

  setUp(() {
    source = LoanFixture(DateTime.utc(2026, 12, 10, 9));
    target = LoanFixture(DateTime.utc(2026, 12, 9, 9));
  });
  tearDown(() async {
    await source.close();
    await target.close();
  });

  void tick(LoanFixture f) => f.clock.current = f.clock.current.add(const Duration(minutes: 1));

  Future<(String, String)> seed(LoanFixture f) async {
    final pay = await f.newAccount('DOP');
    final loan = ok(await f.repo.create(f.draft(paymentAccountId: pay.id, disbursement: true)));
    tick(f);
    final first = (await f.installments(loan.id)).first;
    ok(await f.repo.payInstallment(loan.id, parts: _full(first), paidOn: '2026-12-05'));
    tick(f);
    return (loan.id, pay.id);
  }

  test('restore re-stamps rows and tombstones rows missing from the backup', () async {
    await seed(source);
    final json = await JsonBackupService(source.db, source.clock).exportJson();
    final now = target.clock.nowUtcMs();

    await target.db
        .into(target.db.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'local-only',
            createdAt: 1,
            updatedAt: 1,
            name: 'Solo local',
            kind: 'expense',
          ),
        );
    final before = {for (final t in _syncTables) t: await _ids(target.db, t)};
    await _forbidHardDeletes(target.db);

    ok(await JsonBackupService(target.db, target.clock).import(json));

    for (final t in _syncTables) {
      expect(await _ids(target.db, t), containsAll(before[t]!), reason: 'no row left in $t');
    }
    final local = await (target.db.select(
      target.db.categories,
    )..where((c) => c.id.equals('local-only'))).getSingle();
    expect(local.deletedAt, now);
    expect(local.updatedAt, now);
    expect(local.syncState, 1);

    final accounts = await target.db.select(target.db.accounts).get();
    expect(accounts, isNotEmpty);
    for (final a in accounts) {
      expect(a.updatedAt, now);
      expect(a.syncState, 1);
    }
    for (final i in await target.db.select(target.db.loanInstallments).get()) {
      expect(i.updatedAt, now);
    }
  });

  test('merge never hard-deletes installments', () async {
    final (loanId, payId) = await seed(source);
    final old = await JsonBackupService(source.db, source.clock).exportJson();
    // Same loan, but the file carries installments under legacy random ids.
    final legacy = jsonDecode(old) as Map<String, dynamic>;
    final tables = legacy['tables'] as Map<String, dynamic>;
    final remap = <String, String>{};
    for (final i in tables['loanInstallments'] as List<dynamic>) {
      final m = i as Map<String, dynamic>;
      remap[m['id'] as String] = 'legacy-${m['seq']}';
      m['id'] = remap[m['id']];
    }
    for (final p in tables['loanPayments'] as List<dynamic>) {
      final m = p as Map<String, dynamic>;
      if (m['installmentId'] != null) m['installmentId'] = remap[m['installmentId']];
    }
    final targetBackup = JsonBackupService(target.db, target.clock);
    ok(await targetBackup.import(old));

    // The source edits the terms later: its loan row wins the merge.
    ok(await source.repo.deleteLastPayment(loanId));
    tick(source);
    ok(
      await source.repo.update(
        source
            .draft(paymentAccountId: payId, disbursement: true, termCount: 10)
            .copyWith(id: loanId),
      ),
    );
    tick(source);
    final newer = await JsonBackupService(source.db, source.clock).exportJson();
    final newerJson = jsonDecode(newer) as Map<String, dynamic>;
    final nt = newerJson['tables'] as Map<String, dynamic>;
    for (final i in nt['loanInstallments'] as List<dynamic>) {
      final m = i as Map<String, dynamic>;
      m['id'] = 'legacy-${m['seq']}';
    }

    final installmentsBefore = await _ids(target.db, 'loan_installments');
    target.clock.current = DateTime.utc(2026, 12, 12);
    await _forbidHardDeletes(target.db);
    ok(await targetBackup.import(jsonEncode(newerJson)));

    final after = await target.db.select(target.db.loanInstallments).get();
    expect(after.map((i) => i.id), containsAll(installmentsBefore));
    final seqs = after.where((i) => i.deletedAt == null).map((i) => i.seq).toSet();
    expect(seqs, {for (var s = 1; s <= 10; s++) s});
    expect(after.length, after.map((i) => i.seq).toSet().length, reason: 'one row per seq');
    for (final i in after) {
      expect(i.id, DeterministicIds.installment(loanId, i.seq));
    }
  });

  test('a winning loan from a merge is written whole with a fresh updated_at', () async {
    final (loanId, payId) = await seed(source);
    final targetBackup = JsonBackupService(target.db, target.clock);
    ok(await targetBackup.import(await JsonBackupService(source.db, source.clock).exportJson()));

    ok(await source.repo.deleteLastPayment(loanId));
    tick(source);
    ok(
      await source.repo.update(
        source
            .draft(paymentAccountId: payId, disbursement: true, termCount: 10)
            .copyWith(id: loanId),
      ),
    );
    tick(source);
    final first = (await source.installments(loanId)).first;
    ok(await source.repo.payInstallment(loanId, parts: _full(first), paidOn: '2026-12-07'));
    final newer = await JsonBackupService(source.db, source.clock).exportJson();

    target.clock.current = DateTime.utc(2026, 12, 12, 8);
    final now = target.clock.nowUtcMs();
    ok(await targetBackup.import(newer));

    final loan = await (target.db.select(
      target.db.loans,
    )..where((l) => l.id.equals(loanId))).getSingle();
    expect(loan.updatedAt, now);
    expect(loan.syncState, 1);
    final rows = [
      ...await (target.db.select(
        target.db.loanInstallments,
      )..where((i) => i.loanId.equals(loanId))).get(),
      ...await (target.db.select(
        target.db.loanPayments,
      )..where((i) => i.loanId.equals(loanId))).get(),
      ...await (target.db.select(
        target.db.transactions,
      )..where((i) => i.loanId.equals(loanId))).get(),
    ];
    expect(rows, isNotEmpty);
    for (final r in rows) {
      expect((r as dynamic).updatedAt, now, reason: r.toString());
      expect((r as dynamic).syncState, 1);
    }
  });

  group('a backup made before accounts (rows without an owner)', () {
    Future<Map<String, int>> live(AppDatabase db) async => {
      for (final t in _syncTables)
        t: (await db.customSelect('SELECT id FROM $t WHERE deleted_at IS NULL').get()).length,
    };

    test('gets new ids in an account that does not hold its rows, the same each time', () async {
      await seed(source);
      final json = await JsonBackupService(source.db, source.clock).exportJson();
      final fileIds = {for (final t in _syncTables) ...await _ids(source.db, t)};
      final backup = JsonBackupService(target.db, target.clock, currentUserId: 'user-b');
      await target.newAccount('USD'); // not a pristine database

      ok(await backup.import(json));
      for (final t in _syncTables) {
        expect((await _ids(target.db, t)).intersection(fileIds), isEmpty, reason: t);
      }
      final loan = await target.db.select(target.db.loans).getSingle();
      expect(loan.userId, 'user-b');
      expect(await target.installments(loan.id), hasLength(12));

      final once = await live(target.db);
      ok(await backup.import(json));
      expect(await live(target.db), once, reason: 'a second import adds nothing');
    });

    test('keeps its ids in the account that holds its rows', () async {
      await seed(source);
      final json = await JsonBackupService(source.db, source.clock).exportJson();
      final before = await live(source.db);
      final ids = {for (final t in _syncTables) t: await _ids(source.db, t)};
      // The account adopted this very data.
      for (final t in _syncTables) {
        await source.db.customStatement("UPDATE $t SET user_id = 'user-a'");
      }

      ok(await JsonBackupService(source.db, source.clock, currentUserId: 'user-a').import(json));
      expect(await live(source.db), before);
      expect({for (final t in _syncTables) t: await _ids(source.db, t)}, ids);
    });
  });

  test('a backup from another account is imported with new ids', () async {
    final (loanId, _) = await seed(source);
    await source.db.customStatement("UPDATE accounts SET user_id = 'user-a'");
    await source.db.customStatement("UPDATE loans SET user_id = 'user-a'");
    final json = await JsonBackupService(source.db, source.clock).exportJson();
    final fileIds = {for (final t in _syncTables) ...await _ids(source.db, t)};

    ok(await JsonBackupService(target.db, target.clock, currentUserId: 'user-b').import(json));

    final db = target.db;
    for (final t in _syncTables) {
      final live = await _ids(db, t);
      expect(live.intersection(fileIds), isEmpty, reason: 'file ids kept in $t');
      final users = await db.customSelect('SELECT DISTINCT user_id AS u FROM $t').get();
      for (final u in users) {
        expect(u.read<String?>('u'), 'user-b', reason: t);
      }
    }
    final fk = await db.customSelect('PRAGMA foreign_key_check').get();
    expect(fk, isEmpty);

    final loan = await db.select(db.loans).getSingle();
    expect(loan.id, isNot(loanId));
    expect(
      await (db.select(db.accounts)..where((a) => a.id.equals(loan.accountId))).get(),
      hasLength(1),
    );
    final installments = await (db.select(
      db.loanInstallments,
    )..where((i) => i.loanId.equals(loan.id))).get();
    expect(installments, hasLength(12));
    for (final i in installments) {
      expect(i.id, DeterministicIds.installment(loan.id, i.seq));
    }
    final ids = installments.map((i) => i.id).toSet();
    final payments = await db.select(db.loanPayments).get();
    expect(payments, isNotEmpty);
    for (final p in payments) {
      expect(p.loanId, loan.id);
      expect(ids, contains(p.installmentId));
      for (final tx in [p.principalTxId, p.interestTxId]) {
        if (tx != null) {
          expect(
            await (db.select(db.transactions)..where((t) => t.id.equals(tx))).get(),
            hasLength(1),
          );
        }
      }
    }
    for (final t in await (db.select(db.transactions)..where((t) => t.loanId.isNotNull())).get()) {
      expect(t.loanId, loan.id);
    }
  });

  test('restore keeps the existing user_settings id', () async {
    final json = await JsonBackupService(source.db, source.clock).exportJson();
    final localId = (await target.db.select(target.db.userSettings).getSingle()).id;
    final decoded = jsonDecode(json) as Map<String, dynamic>;
    final settings =
        ((decoded['tables'] as Map<String, dynamic>)['userSettings'] as List<dynamic>).single
            as Map<String, dynamic>;
    settings['id'] = 'file-settings-id';

    ok(await JsonBackupService(target.db, target.clock).import(jsonEncode(decoded)));

    final row = await target.db.select(target.db.userSettings).getSingle();
    expect(row.id, localId);
    expect(row.updatedAt, target.clock.nowUtcMs());
    expect(row.syncState, 1);
  });
}
