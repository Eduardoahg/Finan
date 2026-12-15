import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/backup/data/json_backup_service.dart';
import 'package:finan_app/features/backup/domain/backup_models.dart';
import 'package:finan_app/features/goals/data/drift_goal_repository.dart';
import 'package:finan_app/features/goals/domain/goal.dart';
import 'package:finan_app/features/savings/data/drift_savings_repository.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

import '../loans/data/loan_fixture.dart';

/// A row as text without its edit time and settings id: a restore re-stamps
/// rows and keeps the local settings id (sync).
String _row(Object r) => r
    .toString()
    .replaceAll(RegExp(r'updatedAt: \d+'), 'updatedAt: _')
    .replaceAll(RegExp(r'UserSettingsRow\(id: [^,]+'), 'UserSettingsRow(id: _');

/// Loan fixture plus the savings and goal repositories on the same DB.
class _Env {
  _Env(DateTime now) : f = LoanFixture(now) {
    final ids = IdGenerator();
    savings = DriftSavingsRepository(f.db, f.clock, ids);
    goals = DriftGoalRepository(f.db, f.clock, ids, f.txs);
    backup = JsonBackupService(f.db, f.clock);
  }

  final LoanFixture f;
  late final DriftSavingsRepository savings;
  late final DriftGoalRepository goals;
  late final JsonBackupService backup;

  AppDatabase get db => f.db;

  void at(DateTime now) => f.clock.current = now;

  Future<Account> account(String name, AccountType type, {int opening = 0}) async => ok(
    await f.accounts.save(
      Account(
        id: '',
        name: name,
        type: type,
        currencyCode: 'DOP',
        openingBalanceMinor: opening,
        openingDate: DateTime(2026, 1),
      ),
    ),
  );

  SavingsProfileDraft demand(String accountId, {int rate = 650, String from = '2026-01-01'}) =>
      SavingsProfileDraft(
        accountId: accountId,
        institution: SavingsInstitution.bank,
        kind: SavingsKind.demand,
        compounding: Compounding.monthly,
        initialRateBp: rate,
        initialRateFrom: from,
      );

  /// Rows of the four savings and goals tables, as text.
  Future<List<String>> savingsDump() async => [
    ...await db.select(db.savingsProfiles).get(),
    ...await db.select(db.savingsRates).get(),
    ...await db.select(db.savingsGoals).get(),
    ...await db.select(db.goalContributions).get(),
  ].map(_row).toList()..sort();

  /// Every synced table plus the settings row.
  Future<List<String>> fullDump() async => [
    ...await db.select(db.userSettings).get(),
    ...await db.select(db.accounts).get(),
    ...await (db.select(db.categories)..where((r) => r.deletedAt.isNull())).get(),
    ...await (db.select(db.counterparties)..where((r) => r.deletedAt.isNull())).get(),
    ...await (db.select(db.tags)..where((r) => r.deletedAt.isNull())).get(),
    ...await (db.select(db.exchangeRates)..where((r) => r.deletedAt.isNull())).get(),
    ...await db.select(db.loans).get(),
    ...await db.select(db.loanInstallments).get(),
    ...await db.select(db.transactions).get(),
    ...await db.select(db.loanPayments).get(),
    ...await db.select(db.transactionTags).get(),
    ...await savingsDump(),
  ].map(_row).toList()..sort();

  Future<List<SavingsRateRow>> liveRates(String accountId, String on) =>
      (db.select(db.savingsRates)..where(
            (r) => r.accountId.equals(accountId) & r.effectiveOn.equals(on) & r.deletedAt.isNull(),
          ))
          .get();

  Future<List<SavingsProfileRow>> liveProfiles(String accountId) => (db.select(
    db.savingsProfiles,
  )..where((p) => p.accountId.equals(accountId) & p.deletedAt.isNull())).get();

  Future<void> close() => f.close();
}

/// Ids of the rows [_seed] creates.
typedef _Seed = ({
  String checking,
  String saving,
  String certificate,
  String goal,
  String otherGoal,
  String loanTx,
  String loanAccount,
  String expenseTx,
});

/// Two profiles (demand with two rates, certificate), two goals with every
/// contribution kind, and a loan with its disbursement transfer.
Future<_Seed> _seed(_Env e) async {
  final checking = await e.account('Corriente', AccountType.checking, opening: 500000);
  final saving = await e.account('Ahorro', AccountType.savings, opening: 100000);
  final certificate = await e.account('Certificado', AccountType.savings, opening: 200000);

  ok(await e.savings.saveProfile(e.demand(saving.id)));
  ok(await e.savings.addRate(saving.id, rateBp: 700, effectiveOn: '2026-06-01'));
  ok(
    await e.savings.saveProfile(
      SavingsProfileDraft(
        accountId: certificate.id,
        institution: SavingsInstitution.association,
        kind: SavingsKind.certificate,
        compounding: Compounding.atMaturity,
        dayCount: 365,
        withholdingBp: 1000,
        startOn: '2026-02-01',
        termMonths: 12,
        autoRenew: true,
        payout: CertificatePayout.account,
        payoutAccountId: checking.id,
        earlyPenaltyBp: 2500,
        initialRateBp: 900,
        initialRateFrom: '2026-02-01',
      ),
    ),
  );

  final goal = ok(
    await e.goals.save(
      GoalDraft(
        name: 'Viaje',
        targetMinor: 100000,
        currencyCode: 'DOP',
        accountId: saving.id,
        startOn: '2026-12-01',
        deadline: '2027-06-01',
        notes: 'Vacaciones',
      ),
    ),
  );
  final other = ok(
    await e.goals.save(
      GoalDraft(
        name: 'Fondo',
        targetMinor: 50000,
        currencyCode: 'DOP',
        accountId: saving.id,
        startOn: '2026-12-01',
      ),
    ),
  );
  ok(
    await e.goals.deposit(
      goal.id,
      fromAccountId: checking.id,
      amountMinor: 30000,
      occurredOn: '2026-12-05',
    ),
  );
  ok(
    await e.goals.withdraw(
      goal.id,
      toAccountId: checking.id,
      amountMinor: 5000,
      occurredOn: '2026-12-06',
    ),
  );
  ok(await e.goals.assign(goal.id, 1000, '2026-12-07'));
  ok(await e.goals.release(goal.id, 500, '2026-12-08'));
  ok(await e.goals.assign(other.id, 2000, '2026-12-08'));

  final loan = ok(
    await e.f.repo.create(e.f.draft(paymentAccountId: checking.id, disbursement: true)),
  );
  final loanTx = (await e.f.allTransactions()).firstWhere((t) => t.loanId == loan.id);
  final expenseTx = ok(
    await e.f.txs.save(
      TransactionDraft(
        kind: TransactionKind.expense,
        accountId: saving.id,
        amountMinor: 30000,
        occurredAt: DateTime(2026, 12, 5, 9),
      ),
    ),
  );

  return (
    checking: checking.id,
    saving: saving.id,
    certificate: certificate.id,
    goal: goal.id,
    otherGoal: other.id,
    loanTx: loanTx.id,
    loanAccount: loan.accountId,
    expenseTx: expenseTx.id,
  );
}

typedef _Tables = Map<String, dynamic>;

List<Map<String, dynamic>> _rows(_Tables tables, String name) =>
    (tables[name] as List<dynamic>).cast<Map<String, dynamic>>();

String _edit(String json, void Function(_Tables tables) change) {
  final decoded = jsonDecode(json) as Map<String, dynamic>;
  change(decoded['tables'] as _Tables);
  return jsonEncode(decoded);
}

void main() {
  late _Env source;
  setUp(() async => source = _Env(DateTime(2026, 12, 10, 9)));
  tearDown(() => source.close());

  _Env target([DateTime? now]) {
    final e = _Env(now ?? DateTime(2026, 12, 11, 9));
    addTearDown(e.close);
    return e;
  }

  test('roundtrip into an empty DB keeps every column; summary counts the new tables', () async {
    await _seed(source);
    final json = await source.backup.exportJson();

    final t = target();
    final summary = ok(await t.backup.import(json));
    expect(summary.mode, ImportMode.restore);
    expect(await t.savingsDump(), await source.savingsDump());
    expect(await t.fullDump(), await source.fullDump());

    expect(summary.table('savingsProfiles').inserted, 2);
    expect(summary.table('savingsRates').inserted, 3);
    expect(summary.table('savingsGoals').inserted, 2);
    expect(summary.table('goalContributions').inserted, 5);
    for (final name in ['savingsProfiles', 'savingsRates', 'savingsGoals', 'goalContributions']) {
      expect(kBackupTableLabels, contains(name));
    }
  });

  test('a v3 backup without the new tables imports', () async {
    await _seed(source);
    final decoded = jsonDecode(await source.backup.exportJson()) as Map<String, dynamic>;
    decoded['schemaVersion'] = 3;
    (decoded['tables'] as _Tables)
      ..remove('savingsProfiles')
      ..remove('savingsRates')
      ..remove('savingsGoals')
      ..remove('goalContributions');

    final t = target();
    ok(await t.backup.import(jsonEncode(decoded)));
    expect(await t.savingsDump(), isEmpty);
    expect(await t.db.select(t.db.transactions).get(), isNotEmpty);
  });

  group('rejects and writes nothing', () {
    late _Seed s;
    late String json;
    setUp(() async {
      s = await _seed(source);
      json = await source.backup.exportJson();
    });

    Future<void> expectRejected(String file, [String? message]) async {
      final t = target();
      final before = await t.fullDump();
      final r = await t.backup.import(file);
      expect(r, isA<Err<ImportSummary>>());
      if (message != null) {
        final failure = (r as Err<ImportSummary>).failure as ValidationFailure;
        expect(failure.fieldErrors['file'], contains(message));
      }
      expect(await t.fullDump(), before);
    }

    Map<String, dynamic> contribution(_Tables tables, String kind, {String? goal}) => _rows(
      tables,
      'goalContributions',
    ).firstWhere((c) => c['kind'] == kind && (goal == null || c['goalId'] == goal));

    test('a profile on an account that is not savings', () async {
      await expectRejected(
        _edit(json, (tables) {
          _rows(tables, 'accounts').firstWhere((a) => a['id'] == s.saving)['type'] = 'checking';
        }),
        'cuenta que no es de ahorro',
      );
    });

    test('rate_bp 100 001', () async {
      await expectRejected(
        _edit(json, (tables) => _rows(tables, 'savingsRates').first['rateBp'] = 100001),
        'Tasa no válida',
      );
    });

    test('a positive withdrawal', () async {
      await expectRejected(
        _edit(json, (tables) => contribution(tables, 'withdrawal')['amountMinor'] = 5000),
        'Aporte no válido',
      );
    });

    test('a non-positive goal target', () async {
      await expectRejected(
        _edit(json, (tables) => _rows(tables, 'savingsGoals').first['targetMinor'] = 0),
        'Meta no válida',
      );
    });

    test('a contribution whose transaction does not exist', () async {
      await expectRejected(
        _edit(json, (tables) => contribution(tables, 'deposit')['transactionId'] = 'missing'),
      );
    });

    test('a contribution linked to a loan transaction', () async {
      await expectRejected(
        _edit(json, (tables) => contribution(tables, 'deposit')['transactionId'] = s.loanTx),
        'préstamo',
      );
    });

    test('a deposit whose transfer leaves the goal account', () async {
      await expectRejected(
        _edit(json, (tables) {
          final txId = contribution(tables, 'deposit')['transactionId'];
          final tx = _rows(tables, 'transactions').firstWhere((t) => t['id'] == txId);
          final from = tx['accountId'];
          tx['accountId'] = tx['toAccountId'];
          tx['toAccountId'] = from;
        }),
        'no mueve dinero de la cuenta de la meta',
      );
    });

    test('two live contributions sharing one transaction', () async {
      await expectRejected(
        _edit(json, (tables) {
          final copy = Map<String, dynamic>.of(contribution(tables, 'deposit'))
            ..['id'] = 'dup-contribution'
            ..['goalId'] = s.otherGoal;
          _rows(tables, 'goalContributions').add(copy);
        }),
        'misma transferencia',
      );
    });

    test('a goal on a loan account', () async {
      await expectRejected(
        _edit(json, (tables) {
          _rows(tables, 'savingsGoals').firstWhere((g) => g['id'] == s.goal)['accountId'] =
              s.loanAccount;
        }),
        'Cuenta de meta no válida',
      );
    });

    test('a contribution whose transaction is not a transfer', () async {
      await expectRejected(
        _edit(json, (tables) => contribution(tables, 'deposit')['transactionId'] = s.expenseTx),
        'no es transferencia',
      );
    });

    test('a contribution whose transaction is deleted', () async {
      await expectRejected(
        _edit(json, (tables) {
          final txId = contribution(tables, 'deposit')['transactionId'];
          _rows(tables, 'transactions').firstWhere((t) => t['id'] == txId)['deletedAt'] =
              1765000000000;
        }),
        'inexistente o borrado',
      );
    });

    test('a withdrawal whose transfer does not leave the goal account', () async {
      await expectRejected(
        _edit(json, (tables) {
          final txId = contribution(tables, 'withdrawal')['transactionId'];
          final tx = _rows(tables, 'transactions').firstWhere((t) => t['id'] == txId);
          final from = tx['accountId'];
          tx['accountId'] = tx['toAccountId'];
          tx['toAccountId'] = from;
        }),
        'no mueve dinero de la cuenta de la meta',
      );
    });

    test('contribution amounts that differ from their transfer', () async {
      await expectRejected(
        _edit(json, (tables) => contribution(tables, 'deposit')['amountMinor'] = 29999),
        'no coincide con su transferencia',
      );
      await expectRejected(
        _edit(json, (tables) => contribution(tables, 'withdrawal')['amountMinor'] = -4999),
        'no coincide con su transferencia',
      );
    });

    test('a goal whose currency is not its account currency', () async {
      await expectRejected(
        _edit(json, (tables) {
          _rows(tables, 'savingsGoals').firstWhere((g) => g['id'] == s.goal)['currencyCode'] =
              'USD';
        }),
        'Cuenta de meta no válida',
      );
    });

    test('rate_bp 100 000 is accepted', () async {
      final t = target();
      ok(
        await t.backup.import(
          _edit(json, (tables) => _rows(tables, 'savingsRates').first['rateBp'] = 100000),
        ),
      );
      expect((await t.db.select(t.db.savingsRates).get()).map((r) => r.rateBp), contains(100000));
    });

    test('malformed dates', () async {
      await expectRejected(
        _edit(json, (tables) => _rows(tables, 'savingsRates').first['effectiveOn'] = '2026-02-30'),
        'Fecha no válida en savingsRates',
      );
      await expectRejected(
        _edit(json, (tables) => _rows(tables, 'savingsGoals').first['startOn'] = '2026-1-01'),
        'Fecha no válida en savingsGoals',
      );
      await expectRejected(
        _edit(json, (tables) => contribution(tables, 'assign')['occurredOn'] = 'hoy'),
        'Fecha no válida en goalContributions',
      );
      await expectRejected(
        _edit(json, (tables) {
          _rows(tables, 'savingsProfiles').firstWhere((p) => p['startOn'] != null)['maturityOn'] =
              '2027-02-31';
        }),
        'Fecha no válida en savingsProfiles',
      );
    });
  });

  group('merge by natural key (Review Focus 5)', () {
    late _Seed s;
    late _Env t;
    setUp(() async {
      s = await _seed(source);
      t = target();
      ok(await t.backup.import(await source.backup.exportJson()));
    });

    test('same rate day with different ids: the newer incoming one wins', () async {
      t.at(DateTime(2026, 12, 11, 10));
      ok(await t.savings.addRate(s.saving, rateBp: 900, effectiveOn: '2026-09-01'));
      source.at(DateTime(2026, 12, 12, 9));
      final incoming = ok(
        await source.savings.addRate(s.saving, rateBp: 950, effectiveOn: '2026-09-01'),
      );

      final summary = ok(await t.backup.import(await source.backup.exportJson()));
      final live = await t.liveRates(s.saving, '2026-09-01');
      expect(live.map((r) => (r.id, r.rateBp)), [(incoming.id, 950)]);
      expect(summary.table('savingsRates').inserted, 1);
      expect(summary.table('savingsRates').updated, 1, reason: 'the replaced local rate');

      // Importing again changes nothing.
      final after = await t.savingsDump();
      ok(await t.backup.import(await source.backup.exportJson()));
      expect(await t.savingsDump(), after);
    });

    test('same rate day with different ids: the newer local one stays', () async {
      source.at(DateTime(2026, 12, 10, 10));
      ok(await source.savings.addRate(s.saving, rateBp: 950, effectiveOn: '2026-09-01'));
      t.at(DateTime(2026, 12, 11, 10));
      final local = ok(await t.savings.addRate(s.saving, rateBp: 900, effectiveOn: '2026-09-01'));
      final before = await t.savingsDump();

      final summary = ok(await t.backup.import(await source.backup.exportJson()));
      expect(await t.savingsDump(), before);
      final live = await t.liveRates(s.saving, '2026-09-01');
      expect(live.map((r) => (r.id, r.rateBp)), [(local.id, 900)]);
      expect(summary.table('savingsRates').skipped, greaterThan(0));
    });

    test('same account profile with different ids: newer side wins, one live row', () async {
      // Local re-creation (newer): the backup's profile and rates lose.
      t.at(DateTime(2026, 12, 11, 10));
      ok(await t.savings.deleteProfile(s.saving));
      final local = ok(await t.savings.saveProfile(t.demand(s.saving, rate: 500)));
      ok(await t.backup.import(await source.backup.exportJson()));
      expect((await t.liveProfiles(s.saving)).map((p) => p.id), [local.id]);
      expect((await t.liveRates(s.saving, '2026-01-01')).map((r) => r.rateBp), [500]);

      // Re-creation on the other side, later: the incoming one wins.
      source.at(DateTime(2026, 12, 12, 9));
      ok(await source.savings.deleteProfile(s.saving));
      final incoming = ok(await source.savings.saveProfile(source.demand(s.saving, rate: 777)));
      ok(await t.backup.import(await source.backup.exportJson()));
      expect((await t.liveProfiles(s.saving)).map((p) => p.id), [incoming.id]);
      expect((await t.liveRates(s.saving, '2026-01-01')).map((r) => r.rateBp), [777]);
      expect(await t.liveRates(s.saving, '2026-06-01'), isEmpty);
    });

    test('an incoming tombstone is applied before the live rows of its key', () async {
      // Device C saw the local rate Y, deleted it, then got X (same day) from
      // another device: its file holds X live and Y deleted, X listed first.
      t.at(DateTime(2026, 12, 11, 10));
      final y = ok(await t.savings.addRate(s.saving, rateBp: 900, effectiveOn: '2026-09-01'));
      final yRow = await (t.db.select(
        t.db.savingsRates,
      )..where((r) => r.id.equals(y.id))).getSingle();
      final deletedAt = DateTime(2026, 12, 11, 11).millisecondsSinceEpoch;
      final file = _edit(await source.backup.exportJson(), (tables) {
        final rates = _rows(tables, 'savingsRates');
        rates.addAll([
          {
            ...yRow.toJson(),
            'id': 'rate-x',
            'rateBp': 950,
            'updatedAt': DateTime(2026, 12, 11, 9, 30).millisecondsSinceEpoch,
          },
          {...yRow.toJson(), 'deletedAt': deletedAt, 'updatedAt': deletedAt},
        ]);
      });

      final preview = ok(await t.backup.preview(file));
      final summary = ok(await t.backup.import(file));
      for (final sum in [preview, summary]) {
        expect(sum.table('savingsRates').inserted, 1, reason: 'X');
        expect(sum.table('savingsRates').updated, 1, reason: 'Y deleted');
      }
      final live = await t.liveRates(s.saving, '2026-09-01');
      expect(live.map((r) => (r.id, r.rateBp)), [('rate-x', 950)]);
    });

    test('a newer incoming profile replaces every column, nulls included', () async {
      source.at(DateTime(2026, 12, 12, 9));
      ok(await source.savings.saveProfile(source.demand(s.certificate)));

      ok(await t.backup.import(await source.backup.exportJson()));
      final row = (await t.liveProfiles(s.certificate)).single;
      expect(row.kind, 'demand');
      expect(row.startOn, isNull);
      expect(row.payoutAccountId, isNull);
      expect(
        row.toString(),
        (await (source.db.select(
          source.db.savingsProfiles,
        )..where((p) => p.id.equals(row.id))).getSingle()).toString(),
      );
    });
  });

  group('cascade of rows orphaned by a merge', () {
    late _Seed s;
    late _Env t;
    setUp(() async {
      s = await _seed(source);
      t = target();
      ok(await t.backup.import(await source.backup.exportJson()));
    });

    test('a local contribution to a goal deleted on the other side is buried', () async {
      t.at(DateTime(2026, 12, 11, 10));
      final local = ok(
        await t.goals.deposit(
          s.goal,
          fromAccountId: s.checking,
          amountMinor: 1000,
          occurredOn: '2026-12-09',
        ),
      );
      final txId = (await (t.db.select(
        t.db.goalContributions,
      )..where((c) => c.id.equals(local))).getSingle()).transactionId!;
      source.at(DateTime(2026, 12, 12, 9));
      ok(await source.goals.delete(s.goal));

      final preview = ok(await t.backup.preview(await source.backup.exportJson()));
      final summary = ok(await t.backup.import(await source.backup.exportJson()));
      for (final sum in [preview, summary]) {
        // The goal's four from the backup (newer tombstones) plus the local one.
        expect(sum.table('goalContributions').updated, 5);
      }

      final live = await (t.db.select(
        t.db.goalContributions,
      )..where((c) => c.goalId.equals(s.goal) & c.deletedAt.isNull())).get();
      expect(live, isEmpty);
      final buried = await (t.db.select(
        t.db.goalContributions,
      )..where((c) => c.id.equals(local))).getSingle();
      expect(buried.syncState, 1);
      expect(buried.updatedAt, greaterThan(DateTime(2026, 12, 11, 10).millisecondsSinceEpoch));
      // Its transfer stays, as an ordinary transfer again.
      final tx = await (t.db.select(
        t.db.transactions,
      )..where((x) => x.id.equals(txId))).getSingle();
      expect(tx.deletedAt, isNull);
    });

    test('a rate added on the other side to a locally deleted profile is buried', () async {
      source.at(DateTime(2026, 12, 11, 10));
      ok(await source.savings.addRate(s.saving, rateBp: 800, effectiveOn: '2026-09-01'));
      t.at(DateTime(2026, 12, 12, 9));
      ok(await t.savings.deleteProfile(s.saving));

      final preview = ok(await t.backup.preview(await source.backup.exportJson()));
      final summary = ok(await t.backup.import(await source.backup.exportJson()));
      for (final sum in [preview, summary]) {
        // Inserted and then buried in the same import: counted once, as new.
        expect(sum.table('savingsRates').inserted, 1);
        expect(sum.table('savingsRates').updated, 0);
      }
      expect(t.liveProfiles(s.saving), completion(isEmpty));
      expect(
        await (t.db.select(
          t.db.savingsRates,
        )..where((r) => r.accountId.equals(s.saving) & r.deletedAt.isNull())).get(),
        isEmpty,
      );

      // The profile can be created again from that same day.
      ok(await t.savings.saveProfile(t.demand(s.saving, from: '2026-09-01')));
      expect((await t.liveRates(s.saving, '2026-09-01')).single.rateBp, 650);
    });
  });
}
