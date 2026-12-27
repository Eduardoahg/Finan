import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../appearance/domain/appearance.dart';
import '../domain/backup_models.dart';
import 'backup_rekey.dart';

/// Thrown inside the DB transaction to roll back a dry run.
class _DryRun implements Exception {
  const _DryRun(this.summary);
  final ImportSummary summary;
}

/// One table of the backup. [D] must be written out where it is created: the
/// table refuses a row of any other type.
class _Handler<D extends DataClass> {
  const _Handler(this.name, this.table, this._fromJson);

  final String name;
  final TableInfo<Table, DataClass> table;
  final Insertable<D> Function(Map<String, dynamic> json) _fromJson;

  /// [json] as a row that also writes the columns the file carries as null.
  /// A data class upsert leaves them alone, so a field emptied, a movement
  /// brought back or a transfer turned into an expense would keep the old
  /// value on the local row it replaces.
  ///
  /// A column the file does not carry (it comes from an older version) keeps
  /// its local value, unless [clearMissing].
  Insertable<D> row(Map<String, dynamic> json, {required bool clearMissing}) {
    final row = _fromJson(json);
    final columns = row.toColumns(false);
    if (!clearMissing) {
      // Backup fields are the camel case of the column names.
      final carried = {for (final key in json.keys) key.toLowerCase()};
      final withValue = row.toColumns(true);
      columns.removeWhere(
        (name, _) => !withValue.containsKey(name) && !carried.contains(name.replaceAll('_', '')),
      );
    }
    return RawValuesInsertable<D>(columns);
  }
}

/// Full JSON backup of every synced table, tombstones included.
///
/// Import is all-or-nothing (one DB transaction) and the database CHECK and
/// foreign-key constraints act as the final validation layer.
///
/// Merging is last-writer-wins per row (`updatedAt`), except for the rows of
/// a loan present on both sides (R30): the side whose loan row wins supplies
/// that loan's installments, payments, rate changes, insurances, guarantees
/// and loan-linked transactions whole,
/// since a terms edit regenerates installments under new ids. Card plans are
/// columns of the loan row, so they travel with it. An online purchase is an
/// aggregate with the transactions linked to it: when the backup's purchase
/// wins, the links it brings replace the local ones. Savings
/// profiles and rates are matched by their natural key (account; account and
/// day), not by id, so two devices that created the same one under different
/// ids keep a single live row: the newer one.
class JsonBackupService {
  JsonBackupService(this._db, this._clock, {String? currentUserId}) : _userId = currentUserId;

  final AppDatabase _db;
  final Clock _clock;

  /// Account that owns what is written; `null` without cloud (rows keep the
  /// `userId` of the file).
  final String? _userId;

  Value<String?> get _owner => Value.absentIfNull(_userId);

  /// Tables in dependency order (parents before children).
  late final List<_Handler<DataClass>> _handlers = [
    _Handler<AccountRow>('accounts', _db.accounts, AccountRow.fromJson),
    _Handler<CategoryRow>('categories', _db.categories, CategoryRow.fromJson),
    _Handler<CounterpartyRow>('counterparties', _db.counterparties, CounterpartyRow.fromJson),
    _Handler<IncomeSourceRow>('incomeSources', _db.incomeSources, IncomeSourceRow.fromJson),
    _Handler<TagRow>('tags', _db.tags, TagRow.fromJson),
    _Handler<ExchangeRateRow>('exchangeRates', _db.exchangeRates, ExchangeRateRow.fromJson),
    // Before transactions: they reference rules via recurring_rule_id.
    _Handler<RecurringRuleRow>('recurringRules', _db.recurringRules, RecurringRuleRow.fromJson),
    // Loans reference accounts and counterparties; installments reference loans.
    _Handler<LoanRow>('loans', _db.loans, LoanRow.fromJson),
    _Handler<LoanInstallmentRow>(
      'loanInstallments',
      _db.loanInstallments,
      LoanInstallmentRow.fromJson,
    ),
    // RD terms of a loan: part of the loan aggregate (R30). Guarantees also
    // reference accounts, which are already written.
    _Handler<LoanRateChangeRow>('loanRateChanges', _db.loanRateChanges, LoanRateChangeRow.fromJson),
    _Handler<LoanInsuranceRow>('loanInsurances', _db.loanInsurances, LoanInsuranceRow.fromJson),
    _Handler<LoanGuaranteeRow>('loanGuarantees', _db.loanGuarantees, LoanGuaranteeRow.fromJson),
    // Purchases reference couriers and loans, and transactions reference them.
    _Handler<CourierRow>('couriers', _db.couriers, CourierRow.fromJson),
    _Handler<OnlinePurchaseRow>('onlinePurchases', _db.onlinePurchases, OnlinePurchaseRow.fromJson),
    _Handler<TransactionRow>('transactions', _db.transactions, TransactionRow.fromJson),
    // Statement notes reference accounts only.
    _Handler<CardStatementNoteRow>(
      'cardStatementNotes',
      _db.cardStatementNotes,
      CardStatementNoteRow.fromJson,
    ),
    // Payments reference installments and the transactions they created.
    _Handler<LoanPaymentRow>('loanPayments', _db.loanPayments, LoanPaymentRow.fromJson),
    _Handler<TransactionTagRow>('transactionTags', _db.transactionTags, TransactionTagRow.fromJson),
    // Profiles and rates reference accounts; goals reference accounts;
    // contributions reference goals and the transfers they created.
    _Handler<SavingsProfileRow>('savingsProfiles', _db.savingsProfiles, SavingsProfileRow.fromJson),
    _Handler<SavingsRateRow>('savingsRates', _db.savingsRates, SavingsRateRow.fromJson),
    _Handler<SavingsGoalRow>('savingsGoals', _db.savingsGoals, SavingsGoalRow.fromJson),
    _Handler<GoalContributionRow>(
      'goalContributions',
      _db.goalContributions,
      GoalContributionRow.fromJson,
    ),
  ];

  // --------------------------------------------------------------- export

  Future<String> exportJson({String appVersion = '1.0.0'}) async {
    final settings = await _db.select(_db.userSettings).getSingle();
    final tables = <String, Object>{
      'userSettings': [settings.toJson()],
    };
    for (final h in _handlers) {
      final rows = await _db.select(h.table).get();
      tables[h.name] = [for (final r in rows) r.toJson()];
    }
    return const JsonEncoder.withIndent('  ').convert({
      'format': kBackupFormat,
      'schemaVersion': kBackupSchemaVersion,
      'appVersion': appVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'baseCurrency': settings.baseCurrency,
      'tables': tables,
    });
  }

  // --------------------------------------------------------------- import

  /// Validates the file and reports what an import would change, without
  /// writing anything.
  Future<Result<ImportSummary>> preview(String text) => _run(text, dryRun: true);

  Future<Result<ImportSummary>> import(String text) => _run(text, dryRun: false);

  Future<Result<ImportSummary>> _run(String text, {required bool dryRun}) async {
    final parsed = _parse(text);
    if (parsed case Err(:final failure)) return Err(failure);
    final tables = (parsed as Ok<Map<String, List<Map<String, dynamic>>>>).value;

    try {
      final summary = await _db.transaction(() async {
        await _prepare(tables);
        final summary = await _apply(tables);
        if (dryRun) throw _DryRun(summary);
        return summary;
      });
      return Ok(summary);
    } on _DryRun catch (dry) {
      return Ok(dry.summary);
    } on _ImportRejected catch (rejected) {
      return Err(ValidationFailure({'file': rejected.message}));
    } on Object catch (error, stack) {
      // Constraint violations or type errors: the file has invalid data.
      AppLogger.error('Backup import failed', error, stack);
      return const Err(
        ValidationFailure({'file': 'El archivo contiene datos no válidos. No se importó nada.'}),
      );
    }
  }

  /// Makes the parsed file writable under sync: another account's file is
  /// re-keyed, installments get their deterministic ids and every row is
  /// owned by the current account.
  ///
  /// A file without owners comes from before accounts. The account that
  /// adopted that data holds the same ids and keeps them; for any other one
  /// they may exist on the server under their real owner, which would refuse
  /// the upload forever, so it counts as another account's.
  Future<void> _prepare(BackupTables tables) async {
    final user = _userId;
    if (user != null &&
        (BackupRekey.isForeign(tables, user) ||
            (BackupRekey.isUnowned(tables) && !await _holdsAnyRow(tables)))) {
      BackupRekey.rekey(tables, user);
    }
    BackupRekey.normaliseInstallments(tables);
    if (user == null) return;
    for (final rows in tables.values) {
      for (final row in rows) {
        row['userId'] = user;
      }
    }
  }

  /// Whether this database has any row of the file (settings aside), by id.
  Future<bool> _holdsAnyRow(BackupTables tables) async {
    for (final h in _handlers) {
      // Table name comes from generated code, never from the file.
      final local = {
        for (final r in await _db.customSelect('SELECT id FROM ${h.table.actualTableName}').get())
          r.read<String>('id'),
      };
      if (tables[h.name]!.any((r) => local.contains(r['id']))) return true;
    }
    return false;
  }

  Result<Map<String, List<Map<String, dynamic>>>> _parse(String text) {
    Err<T> bad<T>(String message) => Err(ValidationFailure({'file': message}));
    if (text.length > kMaxImportBytes) return bad('El archivo es demasiado grande');
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      return bad('El archivo no es un JSON válido');
    }
    if (decoded is! Map<String, dynamic> || decoded['format'] != kBackupFormat) {
      return bad('El archivo no es un respaldo de Finan');
    }
    final version = decoded['schemaVersion'];
    if (version is! int || version < 1 || version > kBackupSchemaVersion) {
      return bad('Versión de respaldo no compatible');
    }
    final rawTables = decoded['tables'];
    if (rawTables is! Map<String, dynamic>) return bad('Respaldo incompleto');

    final tables = <String, List<Map<String, dynamic>>>{};
    var totalRows = 0;
    for (final name in ['userSettings', ..._handlers.map((h) => h.name)]) {
      final rows = rawTables[name] ?? const <Object?>[];
      if (rows is! List) return bad('Respaldo dañado ($name)');
      final maps = rows.whereType<Map<String, dynamic>>().toList();
      if (maps.length != rows.length) return bad('Respaldo dañado ($name)');
      if (maps.any((m) => m['id'] is! String || m['updatedAt'] is! int)) {
        return bad('Respaldo dañado ($name)');
      }
      totalRows += maps.length;
      if (version < 5) _fillV5Defaults(name, maps);
      if (version < 6) _fillV6Defaults(name, maps);
      tables[name] = maps;
    }
    if (totalRows > 500000) return bad('El respaldo tiene demasiadas filas');
    if (tables['userSettings']!.length > 1) return bad('Respaldo dañado (preferencias)');
    return Ok(tables);
  }

  /// Columns that schema v5 added to the loan tables, with the value a row
  /// from an older backup has (`NOT NULL` ones only: nullable ones read null).
  static const _v5Defaults = <String, Map<String, Object>>{
    'loans': {
      'rateEntry': 'annual',
      'closingCostMinor': 0,
      'lateFeeKind': 'none',
      'lateFeeBp': 0,
      'lateFeeMinor': 0,
      'lateGraceDays': 0,
      'prepayPenaltyBp': 0,
      'collateralKind': 'none',
    },
    'loanInstallments': {'insuranceMinor': 0},
    'loanPayments': {'insuranceMinor': 0},
  };

  static void _fillV5Defaults(String table, List<Map<String, dynamic>> rows) {
    final defaults = _v5Defaults[table];
    if (defaults == null) return;
    for (final row in rows) {
      for (final entry in defaults.entries) {
        row.putIfAbsent(entry.key, () => entry.value);
      }
    }
  }

  /// `NOT NULL` columns that schema v6 added, with the value a row from an
  /// older backup has (the customs defaults of the app).
  static const _v6Defaults = <String, Map<String, Object>>{
    'userSettings': {'customsThresholdMinor': 20000, 'customsItbisBp': 1800, 'customsDutyBp': 2000},
    'loanInstallments': {'autoPostSkipped': false},
  };

  static void _fillV6Defaults(String table, List<Map<String, dynamic>> rows) {
    final defaults = _v6Defaults[table];
    if (defaults == null) return;
    for (final row in rows) {
      for (final entry in defaults.entries) {
        row.putIfAbsent(entry.key, () => entry.value);
      }
    }
  }

  Future<bool> _isPristine() async {
    Future<bool> empty(TableInfo<Table, DataClass> t) async =>
        (await (_db.select(t)..limit(1)).get()).isEmpty;
    return await empty(_db.accounts) &&
        await empty(_db.transactions) &&
        await empty(_db.incomeSources);
  }

  Future<ImportSummary> _apply(Map<String, List<Map<String, dynamic>>> tables) async {
    final pristine = await _isPristine();
    final summary = ImportSummary(pristine ? ImportMode.restore : ImportMode.merge);
    final now = _clock.nowUtcMs();

    if (pristine) {
      // Fresh install: the default seed that the backup does not carry is
      // buried (never deleted: sync must see it go), so it is restored exactly.
      await _tombstoneMissing(tables, now);
    }

    await _applySettings(tables['userSettings']!, summary, pristine: pristine, now: now);

    final categoryRemap = pristine
        ? const <String, String>{}
        : await _categoryRemap(tables['categories']!);

    final loans = pristine ? _noLoanSides : await _loanSides(tables['loans']!);
    for (final loanId in loans.incoming) {
      final dropped = await _dropLocalLoanRows(loanId, now);
      if (dropped.payments + dropped.transactions > 0) summary.replacedLoans[loanId] = dropped;
    }
    // Incoming loan-linked transactions dropped because the local loan won:
    // their tags go with them.
    final droppedTxIds = <String>{};
    // Purchases whose incoming row won, and the incoming transactions linked
    // to each (id -> purchase id), to apply the links as a unit.
    final wonPurchases = <String>{};
    // Purchase and role claims of the transactions imported in this run, and
    // the links that survived normalising (id -> purchase and role).
    final claimedRoles = <String>{};
    final keptLinks = <String, (String, String)>{};
    final incomingLinks = <String, String>{
      for (final t in tables['transactions']!)
        if (t['deletedAt'] == null &&
            t['onlinePurchaseId'] is String &&
            t['purchaseRole'] is String)
          t['id'] as String: t['onlinePurchaseId'] as String,
    };
    // File tombstones: a local row they cover is never freed, since nothing
    // would re-link it when the local copy is newer (and a newer tombstone
    // deletes it anyway; the unique index only covers live rows).
    final fileTombstones = {
      for (final t in tables['transactions']!)
        if (t['deletedAt'] != null) t['id'] as String,
    };
    // Ids each table wrote in this import, so the cascade counts a row once.
    final written = <String, Set<String>>{};

    for (final h in _handlers) {
      final counts = summary.table(h.name);
      final writtenIds = written[h.name] = <String>{};
      var rows = tables[h.name]!;
      if (h.name == 'categories') {
        // Parents first so child rows satisfy the foreign key.
        rows = [...rows]
          ..sort((a, b) => (a['parentId'] == null ? 0 : 1) - (b['parentId'] == null ? 0 : 1));
      } else if (_naturalKeys.containsKey(h.name) || h.name == 'transactions') {
        // Tombstones first: a live incoming row must not lose its key (or its
        // purchase role) to a local row that this same file deletes.
        rows = [
          ...rows.where((r) => r['deletedAt'] != null),
          ...rows.where((r) => r['deletedAt'] == null),
        ];
      }
      for (final original in rows) {
        final json = _remapCategories(original, categoryRemap);
        final id = json['id'] as String;
        if (h.name == 'categories' && categoryRemap.containsKey(id)) {
          counts.skipped++;
          continue;
        }
        _assertSafe(h.name, json);
        if (h.name == 'loans') await _assertLoanAccount(json);
        if (h.name == 'transactions') {
          await _assertLoanReference(json);
          await _normalisePurchaseLink(json, wonPurchases, claimedRoles);
          if (json['onlinePurchaseId'] != null && json['deletedAt'] == null) {
            keptLinks[id] = (json['onlinePurchaseId'] as String, json['purchaseRole'] as String);
          }
        }
        if (h.name == 'onlinePurchases') await _dropMissingPurchaseLinks(json);
        final loanId = _loanOf(h.name, json);
        if (loanId != null && loans.local.contains(loanId)) {
          if (h.name == 'transactions') droppedTxIds.add(id);
          counts.skipped++;
          continue;
        }
        if (h.name == 'transactionTags' && droppedTxIds.contains(json['transactionId'])) {
          counts.skipped++;
          continue;
        }
        final existing = await _db
            .customSelect(
              // Table name comes from generated code, never from the file.
              'SELECT updated_at FROM ${h.table.actualTableName} WHERE id = ?1',
              variables: [Variable.withString(id)],
            )
            .getSingleOrNull();
        final incomingUpdated = json['updatedAt'] as int;
        // The incoming side won this loan: its rows replace the local ones.
        final forced = loanId != null && loans.incoming.contains(loanId);
        // A restore is the whole truth of the device: nothing is compared.
        if (!pristine &&
            !forced &&
            existing != null &&
            existing.read<int>('updated_at') >= incomingUpdated) {
          counts.skipped++;
          continue;
        }
        if (!await _winsNaturalKey(h, json, now, counts)) {
          counts.skipped++;
          continue;
        }
        json['syncState'] = 1;
        // What wins is written as a fresh edit, so it also wins under sync:
        // a restore, and a whole loan with its rows.
        if (pristine) {
          json['updatedAt'] = now;
        } else if (forced || (h.name == 'loans' && loans.incoming.contains(id))) {
          json['updatedAt'] = now > incomingUpdated ? now : incomingUpdated;
        }
        if (h.name == 'onlinePurchases') {
          await _unlinkLocalTransactions(id, incomingLinks, fileTombstones);
        }
        await _db
            .into(h.table)
            .insertOnConflictUpdate(
              h.row(json, clearMissing: forced || _exactTables.contains(h.name)),
            );
        if (h.name == 'onlinePurchases') wonPurchases.add(id);
        if (h.name == 'transactions' && json['onlinePurchaseId'] == null) {
          // A data class upsert leaves null columns alone: clear the link.
          await _db.customUpdate(
            'UPDATE transactions SET online_purchase_id = NULL, purchase_role = NULL '
            'WHERE id = ?1',
            variables: [Variable.withString(id)],
            updates: {_db.transactions},
            updateKind: UpdateKind.update,
          );
        }
        existing == null ? counts.inserted++ : counts.updated++;
        writtenIds.add(id);
      }
      if (h.name == 'transactions') await _applyPurchaseLinks(wonPurchases, keptLinks);
    }
    await _unlinkDeletedPurchases(now);
    await _cascadeOrphans(now, summary, written);
    await _assertSavingsAndGoals();
    AppLogger.info('Backup import applied at $now (${summary.mode.name})');
    return summary;
  }

  /// Tables whose winning rows always replace the local ones whole: their
  /// nullable columns are cleared on edit (e.g. a certificate profile turned
  /// demand, a goal back to active), and a CHECK ties them together.
  static const _exactTables = {
    'savingsProfiles',
    'savingsRates',
    'savingsGoals',
    'goalContributions',
    'loanRateChanges',
    'loanInsurances',
    'loanGuarantees',
    'onlinePurchases',
  };

  /// Natural keys of the tables with a partial unique index on live rows:
  /// backup field and column, in the same order.
  static const _naturalKeys = {
    'savingsProfiles': [('accountId', 'account_id')],
    'savingsRates': [('accountId', 'account_id'), ('effectiveOn', 'effective_on')],
    'cardStatementNotes': [('accountId', 'account_id'), ('statementOn', 'statement_on')],
  };

  /// For a live incoming row of a table with a natural key, resolves a live
  /// local row with the same key and another id: the newer one stays live
  /// (the local one on a tie). When the incoming row wins, the local one
  /// becomes a tombstone, never older than the row that replaced it.
  /// The replaced local row counts as updated.
  Future<bool> _winsNaturalKey(
    _Handler<DataClass> h,
    Map<String, dynamic> json,
    int now,
    TableImportCounts counts,
  ) async {
    final key = _naturalKeys[h.name];
    if (key == null || json['deletedAt'] != null) return true;
    final values = [for (final (field, _) in key) json[field]];
    if (values.any((v) => v is! String)) {
      throw _ImportRejected('Respaldo dañado (${h.name})');
    }
    final table = h.table.actualTableName;
    // Table and column names come from code, never from the file.
    final where = [for (final (i, (_, column)) in key.indexed) '$column = ?${i + 2}'].join(' AND ');
    final local = await _db
        .customSelect(
          'SELECT id, updated_at FROM $table WHERE deleted_at IS NULL AND id <> ?1 AND $where',
          variables: [
            Variable.withString(json['id'] as String),
            for (final v in values) Variable.withString(v as String),
          ],
        )
        .getSingleOrNull();
    if (local == null) return true;
    final incomingUpdated = json['updatedAt'] as int;
    if (local.read<int>('updated_at') >= incomingUpdated) return false;
    final stamp = now > incomingUpdated ? now : incomingUpdated;
    await _db.customUpdate(
      'UPDATE $table SET deleted_at = ?1, updated_at = ?1, sync_state = 1 WHERE id = ?2',
      variables: [Variable.withInt(stamp), Variable.withString(local.read<String>('id'))],
      updates: {h.table},
    );
    counts.updated++;
    return true;
  }

  /// Rows a multi-device merge can leave orphaned, which the app could not
  /// reach any more, become tombstones (counted as updated), the same way
  /// the app deletes them:
  /// - live contributions of a deleted goal (one side deleted the goal, the
  ///   other added a contribution to it): their transfers stay, as ordinary
  ///   transfers again, as when a goal is deleted;
  /// - live rates of an account with no live profile (one side deleted the
  ///   profile, the other added a rate to it).
  /// The stamp is never older than the live row it replaces. A row this
  /// import already wrote ([written], by table) keeps its count (inserted
  /// or updated): only the untouched local rows add to updated.
  Future<void> _cascadeOrphans(
    int now,
    ImportSummary summary,
    Map<String, Set<String>> written,
  ) async {
    Future<void> bury(String table, TableInfo<Table, DataClass> info, String orphan) async {
      final name = _handlers.firstWhere((h) => h.table == info).name;
      // Table names and conditions come from code, never from the file.
      final ids = await _db
          .customSelect('SELECT id FROM $table WHERE deleted_at IS NULL AND $orphan')
          .map((r) => r.read<String>('id'))
          .get();
      if (ids.isEmpty) return;
      await _db.customUpdate(
        'UPDATE $table SET deleted_at = MAX(?1, updated_at + 1), '
        'updated_at = MAX(?1, updated_at + 1), sync_state = 1 '
        'WHERE deleted_at IS NULL AND $orphan',
        variables: [Variable.withInt(now)],
        updates: {info},
        updateKind: UpdateKind.update,
      );
      final seen = written[name] ?? const <String>{};
      summary.table(name).updated += ids.where((id) => !seen.contains(id)).length;
    }

    await bury(
      'goal_contributions',
      _db.goalContributions,
      'NOT EXISTS (SELECT 1 FROM savings_goals g '
          'WHERE g.id = goal_contributions.goal_id AND g.deleted_at IS NULL)',
    );
    await bury(
      'savings_rates',
      _db.savingsRates,
      'NOT EXISTS (SELECT 1 FROM savings_profiles p '
          'WHERE p.account_id = savings_rates.account_id AND p.deleted_at IS NULL)',
    );
  }

  /// Cross-row rules of the savings and goals tables, checked once every
  /// row is written, on the live rows of the merged result:
  /// - a profile belongs to a `savings` account;
  /// - a goal lives in a non-loan account of its currency;
  /// - a deposit/withdrawal points at a live, non-loan transfer that enters
  ///   (deposit) or leaves (withdrawal) the goal's account, for the amount
  ///   that account sees;
  /// - one transfer backs at most one live contribution (the transaction
  ///   list joins on it).
  Future<void> _assertSavingsAndGoals() async {
    Future<void> none(String sql, String message) async {
      if ((await _db.customSelect('$sql LIMIT 1').get()).isNotEmpty) {
        throw _ImportRejected(message);
      }
    }

    await none(
      'SELECT 1 FROM savings_profiles p JOIN accounts a ON a.id = p.account_id '
          "WHERE p.deleted_at IS NULL AND a.type <> 'savings'",
      'Perfil de rendimiento en una cuenta que no es de ahorro en savingsProfiles',
    );
    await none(
      'SELECT 1 FROM savings_goals g JOIN accounts a ON a.id = g.account_id '
          'WHERE g.deleted_at IS NULL AND '
          "(a.type IN ('loanPayable', 'loanReceivable') OR a.currency_code <> g.currency_code)",
      'Cuenta de meta no válida en savingsGoals',
    );
    const linked =
        'FROM goal_contributions c LEFT JOIN transactions t ON t.id = c.transaction_id '
        'WHERE c.deleted_at IS NULL AND c.transaction_id IS NOT NULL';
    await none(
      'SELECT 1 $linked AND (t.id IS NULL OR t.deleted_at IS NOT NULL)',
      'Aporte con un movimiento inexistente o borrado en goalContributions',
    );
    await none(
      'SELECT 1 $linked AND t.loan_id IS NOT NULL',
      'Aporte con un movimiento de préstamo en goalContributions',
    );
    await none(
      "SELECT 1 $linked AND t.kind <> 'transfer'",
      'Aporte con un movimiento que no es transferencia en goalContributions',
    );
    await none(
      'SELECT 1 FROM goal_contributions c JOIN transactions t ON t.id = c.transaction_id '
          'JOIN savings_goals g ON g.id = c.goal_id WHERE c.deleted_at IS NULL AND '
          "((c.kind = 'deposit' AND t.to_account_id IS NOT g.account_id) OR "
          "(c.kind = 'withdrawal' AND t.account_id <> g.account_id))",
      'Aporte cuya transferencia no mueve dinero de la cuenta de la meta en goalContributions',
    );
    await none(
      'SELECT 1 FROM goal_contributions c JOIN transactions t ON t.id = c.transaction_id '
          'WHERE c.deleted_at IS NULL AND '
          "((c.kind = 'deposit' AND c.amount_minor <> COALESCE(t.to_amount_minor, t.amount_minor)) "
          "OR (c.kind = 'withdrawal' AND c.amount_minor <> -t.amount_minor))",
      'Aporte cuyo monto no coincide con su transferencia en goalContributions',
    );
    await none(
      'SELECT 1 FROM goal_contributions WHERE deleted_at IS NULL AND transaction_id IS NOT NULL '
          'GROUP BY transaction_id HAVING COUNT(*) > 1',
      'Dos aportes con la misma transferencia en goalContributions',
    );
  }

  /// Fresh install: every live local row of a synced table that the backup
  /// does not carry becomes a tombstone stamped [now].
  Future<void> _tombstoneMissing(BackupTables tables, int now) async {
    for (final h in _handlers) {
      final keep = {for (final r in tables[h.name]!) r['id'] as String};
      final table = h.table.actualTableName; // From generated code, not the file.
      final live = await _db
          .customSelect('SELECT id FROM $table WHERE deleted_at IS NULL')
          .map((r) => r.read<String>('id'))
          .get();
      for (final id in live.where((id) => !keep.contains(id))) {
        await _db.customUpdate(
          'UPDATE $table SET deleted_at = ?1, updated_at = ?1, sync_state = 1, '
          'user_id = COALESCE(?2, user_id) WHERE id = ?3',
          variables: [Variable.withInt(now), Variable<String>(_userId), Variable.withString(id)],
          updates: {h.table},
          updateKind: UpdateKind.update,
        );
      }
    }
  }

  /// Loan id a row of [table] belongs to, for the tables merged per loan.
  static String? _loanOf(String table, Map<String, dynamic> json) {
    const perLoan = {
      'loanInstallments',
      'loanPayments',
      'transactions',
      'loanRateChanges',
      'loanInsurances',
      'loanGuarantees',
    };
    if (!perLoan.contains(table)) return null;
    final loanId = json['loanId'];
    return loanId is String ? loanId : null;
  }

  /// For each incoming loan that also exists locally, which side wins: the
  /// same rule as any row (the incoming one only if strictly newer).
  Future<_LoanSides> _loanSides(List<Map<String, dynamic>> incoming) async {
    final ids = [for (final l in incoming) l['id'] as String];
    final local = {
      for (final r in await (_db.select(_db.loans)..where((l) => l.id.isIn(ids))).get())
        r.id: r.updatedAt,
    };
    final sides = (local: <String>{}, incoming: <String>{});
    for (final l in incoming) {
      final localUpdated = local[l['id'] as String];
      if (localUpdated == null) continue;
      (localUpdated >= (l['updatedAt'] as int) ? sides.local : sides.incoming).add(
        l['id'] as String,
      );
    }
    return sides;
  }

  /// Clears the local rows of a loan whose incoming version won, before the
  /// incoming rows are written. Everything becomes a tombstone (sync still
  /// sees it go; incoming rows with the same id, which installments always
  /// have per `seq`, overwrite them), after the payments let go of the
  /// installments. Returns how many live payments and movements it replaced
  /// (R32).
  Future<({int payments, int transactions})> _dropLocalLoanRows(String loanId, int now) async {
    final payments =
        await (_db.update(_db.loanPayments)
              ..where((p) => p.loanId.equals(loanId) & p.deletedAt.isNull()))
            .write(LoanPaymentsCompanion(deletedAt: Value(now)));
    await (_db.update(_db.loanPayments)..where((p) => p.loanId.equals(loanId))).write(
      LoanPaymentsCompanion(
        installmentId: const Value(null),
        updatedAt: Value(now),
        syncState: const Value(1),
        userId: _owner,
      ),
    );
    await (_db.update(
      _db.loanInstallments,
    )..where((i) => i.loanId.equals(loanId) & i.deletedAt.isNull())).write(
      LoanInstallmentsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value(1),
        userId: _owner,
      ),
    );
    // RD terms become tombstones: the incoming ones (same ids overwrite
    // them) are the loan's whole truth, the live unique indexes are freed.
    await (_db.update(
      _db.loanRateChanges,
    )..where((r) => r.loanId.equals(loanId) & r.deletedAt.isNull())).write(
      LoanRateChangesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value(1),
        userId: _owner,
      ),
    );
    await (_db.update(
      _db.loanInsurances,
    )..where((r) => r.loanId.equals(loanId) & r.deletedAt.isNull())).write(
      LoanInsurancesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value(1),
        userId: _owner,
      ),
    );
    await (_db.update(
      _db.loanGuarantees,
    )..where((r) => r.loanId.equals(loanId) & r.deletedAt.isNull())).write(
      LoanGuaranteesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncState: const Value(1),
        userId: _owner,
      ),
    );
    final transactions =
        await (_db.update(
          _db.transactions,
        )..where((t) => t.loanId.equals(loanId) & t.deletedAt.isNull())).write(
          TransactionsCompanion(
            deletedAt: Value(now),
            updatedAt: Value(now),
            syncState: const Value(1),
            userId: _owner,
          ),
        );
    return (payments: payments, transactions: transactions);
  }

  /// A purchase's courier and product loan are plain links: one that points
  /// to no row (in the file or on the device) is dropped, not an error.
  /// Couriers and loans are already written (parents first).
  Future<void> _dropMissingPurchaseLinks(Map<String, dynamic> purchase) async {
    Future<bool> exists(String table, Object? id) async =>
        id is String &&
        (await _db
                .customSelect(
                  // Table name comes from code, never from the file.
                  'SELECT 1 FROM $table WHERE id = ?1',
                  variables: [Variable.withString(id)],
                )
                .getSingleOrNull()) !=
            null;
    if (purchase['courierId'] != null && !await exists('couriers', purchase['courierId'])) {
      purchase['courierId'] = null;
    }
    if (purchase['productLoanId'] != null && !await exists('loans', purchase['productLoanId'])) {
      purchase['productLoanId'] = null;
    }
  }

  /// Normalises the purchase link of an incoming transaction so that the
  /// unique (purchase, role) index of live rows can never be broken:
  /// - a purchase id without role, or the reverse, becomes no link;
  /// - a purchase in neither the file nor the device drops the link;
  /// - on a purchase that stayed local (it did not win), the file only keeps
  ///   a role this same transaction already holds locally;
  /// - a role already claimed in this import by another transaction is dropped.
  /// The transaction itself is always imported.
  Future<void> _normalisePurchaseLink(
    Map<String, dynamic> tx,
    Set<String> wonPurchases,
    Set<String> claimedRoles,
  ) async {
    void unlink() {
      tx['onlinePurchaseId'] = null;
      tx['purchaseRole'] = null;
    }

    final purchaseId = tx['onlinePurchaseId'];
    final role = tx['purchaseRole'];
    if (purchaseId == null && role == null) return;
    if (purchaseId is! String || role is! String) return unlink();
    final found =
        wonPurchases.contains(purchaseId) ||
        await (_db.select(
              _db.onlinePurchases,
            )..where((p) => p.id.equals(purchaseId))).getSingleOrNull() !=
            null;
    if (!found) return unlink();
    // The index only covers live rows.
    if (tx['deletedAt'] != null) return;
    final holder =
        await (_db.select(_db.transactions)..where(
              (t) =>
                  t.onlinePurchaseId.equals(purchaseId) &
                  t.purchaseRole.equals(role) &
                  t.deletedAt.isNull(),
            ))
            .getSingleOrNull();
    // On a local-won purchase only the current holder keeps its role; on a
    // won one, a local row the merge kept (newer than its tombstone) may
    // still hold it.
    if (holder != null && holder.id != tx['id']) return unlink();
    if (holder == null && !wonPurchases.contains(purchaseId)) return unlink();
    if (!claimedRoles.add('$purchaseId|$role')) unlink();
  }

  /// Live transactions still linked to a purchase that ended deleted (e.g. an
  /// incoming tombstone won) are set free, as an edit that sync sees.
  Future<void> _unlinkDeletedPurchases(int now) async {
    final deleted = _db.selectOnly(_db.onlinePurchases)
      ..addColumns([_db.onlinePurchases.id])
      ..where(_db.onlinePurchases.deletedAt.isNotNull());
    await (_db.update(
      _db.transactions,
    )..where((t) => t.deletedAt.isNull() & t.onlinePurchaseId.isInQuery(deleted))).write(
      TransactionsCompanion(
        onlinePurchaseId: const Value(null),
        purchaseRole: const Value(null),
        updatedAt: Value(now),
        syncState: const Value(1),
      ),
    );
  }

  /// The incoming purchase [purchaseId] won: the local live transactions
  /// linked to it that the file does not link are set free (so the unique
  /// purchase and role index holds), as a tombstone-free edit that sync sees.
  Future<void> _unlinkLocalTransactions(
    String purchaseId,
    Map<String, String> incomingLinks,
    Set<String> fileTombstones,
  ) async {
    final keep = [
      for (final e in incomingLinks.entries)
        if (e.value == purchaseId) e.key,
    ];
    final live = _db.update(_db.transactions)
      ..where((t) => t.onlinePurchaseId.equals(purchaseId) & t.deletedAt.isNull());
    // Rows the file also carries are rewritten (or re-linked) right after:
    // they are freed first, without touching their edit time, so the merge
    // still compares them as they were and no unique index is hit in between.
    await (_db.update(_db.transactions)..where(
          (t) => t.onlinePurchaseId.equals(purchaseId) & t.id.isIn(keep) & t.deletedAt.isNull(),
        ))
        .write(
          const TransactionsCompanion(
            onlinePurchaseId: Value(null),
            purchaseRole: Value(null),
            syncState: Value(1),
          ),
        );
    await (live..where((t) => t.id.isNotIn(keep) & t.id.isNotIn(fileTombstones))).write(
      TransactionsCompanion(
        onlinePurchaseId: const Value(null),
        purchaseRole: const Value(null),
        updatedAt: Value(_clock.nowUtcMs()),
        syncState: const Value(1),
      ),
    );
  }

  /// Links the file brings for the purchases that won, on transactions the
  /// merge kept as they were because the local row is newer.
  Future<void> _applyPurchaseLinks(
    Set<String> wonPurchases,
    Map<String, (String, String)> keptLinks,
  ) async {
    for (final MapEntry(key: txId, value: (purchaseId, role)) in keptLinks.entries) {
      if (!wonPurchases.contains(purchaseId)) continue;
      await _db.customUpdate(
        'UPDATE transactions SET online_purchase_id = ?1, purchase_role = ?2, '
        'updated_at = MAX(updated_at, ?3), sync_state = 1 '
        'WHERE id = ?4 AND deleted_at IS NULL '
        'AND (online_purchase_id IS NOT ?1 OR purchase_role IS NOT ?2)',
        variables: [
          Variable.withString(purchaseId),
          Variable.withString(role),
          Variable.withInt(_clock.nowUtcMs()),
          Variable.withString(txId),
        ],
        updates: {_db.transactions},
        updateKind: UpdateKind.update,
      );
    }
  }

  /// R31: `transactions.loan_id` has no FK, so the import checks it. Loans
  /// are already written (parents first): this sees backup and local rows.
  Future<void> _assertLoanReference(Map<String, dynamic> tx) async {
    final loanId = tx['loanId'];
    if (loanId == null) return;
    final found =
        loanId is String &&
        await (_db.select(_db.loans)..where((l) => l.id.equals(loanId))).getSingleOrNull() != null;
    if (!found) {
      throw const _ImportRejected('Movimiento con un préstamo inexistente en transactions');
    }
  }

  Future<void> _applySettings(
    List<Map<String, dynamic>> rows,
    ImportSummary summary, {
    required bool pristine,
    required int now,
  }) async {
    final counts = summary.table('userSettings');
    if (rows.isEmpty) return;
    final incoming = UserSettingsRow.fromJson(rows.single);
    if (!Currency.isSupported(incoming.baseCurrency)) {
      throw const _ImportRejected('Moneda base no soportada en el respaldo');
    }
    final local = await _db.select(_db.userSettings).getSingle();
    // Untrusted: only what this version understands. A backup without it
    // leaves the look as it is.
    final look = Appearance.tryDecode(incoming.appearance)?.encode() ?? local.appearance;
    if (!pristine && incoming.baseCurrency != local.baseCurrency) {
      throw _ImportRejected(
        'El respaldo usa ${incoming.baseCurrency} como moneda base y este dispositivo '
        '${local.baseCurrency}. Solo se puede fusionar con la misma moneda base.',
      );
    }
    if (pristine) {
      // The row keeps the id it has here: it is the one sync knows.
      final restored = UserSettingsRow.fromJson({
        ...rows.single,
        'id': local.id,
        'updatedAt': now,
        'syncState': 1,
        'appearance': look,
      });
      await _db.update(_db.userSettings).replace(restored);
      counts.inserted++;
    } else if (incoming.updatedAt > local.updatedAt) {
      await (_db.update(_db.userSettings)..where((s) => s.id.equals(local.id))).write(
        UserSettingsCompanion(
          secondaryCurrencies: Value(incoming.secondaryCurrencies),
          themeMode: Value(incoming.themeMode),
          locale: Value(incoming.locale),
          firstDayOfWeek: Value(incoming.firstDayOfWeek),
          customsThresholdMinor: Value(incoming.customsThresholdMinor),
          customsItbisBp: Value(incoming.customsItbisBp),
          customsDutyBp: Value(incoming.customsDutyBp),
          appearance: Value(look),
          updatedAt: Value(incoming.updatedAt),
          syncState: const Value(1),
          userId: _owner,
        ),
      );
      counts.updated++;
    } else {
      counts.skipped++;
    }
  }

  /// When merging, maps incoming categories to existing ones with the same
  /// kind, name and parent, so restoring on top of the default seed does not
  /// duplicate "Comida", "Transporte", etc.
  Future<Map<String, String>> _categoryRemap(List<Map<String, dynamic>> incoming) async {
    final local = await (_db.select(_db.categories)..where((c) => c.deletedAt.isNull())).get();
    final localIds = {for (final c in local) c.id};
    String key(String kind, String name, String? parentId) =>
        '$kind|${name.trim().toLowerCase()}|${parentId ?? ''}';
    final localByKey = {for (final c in local) key(c.kind, c.name, c.parentId): c.id};

    final remap = <String, String>{};
    final ordered = [...incoming]
      ..sort((a, b) => (a['parentId'] == null ? 0 : 1) - (b['parentId'] == null ? 0 : 1));
    for (final c in ordered) {
      final id = c['id'];
      final kind = c['kind'];
      final name = c['name'];
      if (id is! String || kind is! String || name is! String || localIds.contains(id)) continue;
      if (c['deletedAt'] != null) continue;
      final parent = c['parentId'] as String?;
      final match = localByKey[key(kind, name, remap[parent] ?? parent)];
      if (match != null) remap[id] = match;
    }
    return remap;
  }

  static Map<String, dynamic> _remapCategories(
    Map<String, dynamic> row,
    Map<String, String> remap,
  ) {
    final copy = Map<String, dynamic>.of(row);
    if (remap.isEmpty) return copy;
    for (final key in const ['parentId', 'categoryId', 'defaultCategoryId']) {
      final value = copy[key];
      if (value is String && remap.containsKey(value)) copy[key] = remap[value];
    }
    return copy;
  }

  /// Extra checks the DB constraints cannot express.
  static void _assertSafe(String table, Map<String, dynamic> json) {
    for (final key in const [
      'currencyCode',
      'toCurrencyCode',
      'fromCurrency',
      'toCurrency',
      'baseCurrency',
    ]) {
      final code = json[key];
      if (code != null && (code is! String || !Currency.isSupported(code))) {
        throw _ImportRejected('Moneda no soportada en $table');
      }
    }
    if (table == 'loanInstallments') _assertInstallment(json);
    if (table == 'savingsRates') _assertRate(json);
    if (table == 'savingsGoals') _assertGoal(json);
    if (table == 'goalContributions') _assertContribution(json);
    for (final key in _dateKeys[table] ?? const <String>[]) {
      final value = json[key];
      if (value != null && (value is! String || !_isLocalDate(value))) {
        throw _ImportRejected('Fecha no válida en $table');
      }
    }
  }

  /// A loan's account must be its hidden loan account: right type for the
  /// direction and the loan's currency. Accounts are already written (parents
  /// first), so this sees both backup and pre-existing rows.
  Future<void> _assertLoanAccount(Map<String, dynamic> loan) async {
    final accountId = loan['accountId'];
    final direction = loan['direction'];
    final currency = loan['currencyCode'];
    final expectedType = switch (direction) {
      'payable' => 'loanPayable',
      'receivable' => 'loanReceivable',
      _ => null,
    };
    final row = accountId is String
        ? await (_db.select(_db.accounts)..where((a) => a.id.equals(accountId))).getSingleOrNull()
        : null;
    if (expectedType == null ||
        row == null ||
        row.type != expectedType ||
        row.currencyCode != currency) {
      throw const _ImportRejected('Cuenta de préstamo no válida en loans');
    }
  }

  static void _assertInstallment(Map<String, dynamic> json) {
    final parts = [
      json['principalMinor'],
      json['interestMinor'],
      json['feeMinor'],
      json['paidMinor'],
      // Absent in v4 backups: no insurance then.
      json['insuranceMinor'] ?? 0,
    ];
    if (parts.any((v) => v is! int)) {
      throw const _ImportRejected('Cuota no válida en loanInstallments');
    }
    final total = (parts[0] as int) + (parts[1] as int) + (parts[2] as int) + (parts[4] as int);
    final paid = parts[3] as int;
    final ok = switch (json['status']) {
      // A partial row is closed as it is when an extra pays the loan off.
      'paid' => paid <= total,
      'due' => paid == 0,
      'partial' => paid > 0 && paid < total,
      'skipped' => paid <= total,
      _ => false,
    };
    if (!ok) throw const _ImportRejected('Cuota no válida en loanInstallments');
  }

  static void _assertRate(Map<String, dynamic> json) {
    final rate = json['rateBp'];
    if (rate is! int || rate < 0 || rate > 100000) {
      throw const _ImportRejected('Tasa no válida en savingsRates');
    }
  }

  static void _assertGoal(Map<String, dynamic> json) {
    final target = json['targetMinor'];
    if (target is! int || target <= 0 || target > kMaxAbsMinor) {
      throw const _ImportRejected('Meta no válida en savingsGoals');
    }
  }

  /// Sign by kind, and a transfer exactly for deposits and withdrawals.
  static void _assertContribution(Map<String, dynamic> json) {
    final amount = json['amountMinor'];
    final withTransfer = json['transactionId'] != null;
    final ok =
        amount is int &&
        amount.abs() <= kMaxAbsMinor &&
        switch (json['kind']) {
          'deposit' => amount > 0 && withTransfer,
          'withdrawal' => amount < 0 && withTransfer,
          'assign' => amount > 0 && !withTransfer,
          'release' => amount < 0 && !withTransfer,
          _ => false,
        };
    if (!ok) throw const _ImportRejected('Aporte no válido en goalContributions');
  }

  /// Local `YYYY-MM-DD` columns compared as text, so their format matters.
  static const _dateKeys = {
    'recurringRules': ['startOn', 'endOn', 'nextDueOn'],
    'transactions': ['recurringDueOn'],
    'loans': ['startOn', 'firstDueOn'],
    'loanInstallments': ['dueOn'],
    'loanRateChanges': ['effectiveOn'],
    'loanInsurances': ['effectiveOn', 'endsOn'],
    'loanPayments': ['paidOn'],
    'savingsProfiles': ['lockedUntil', 'startOn', 'maturityOn'],
    'savingsRates': ['effectiveOn'],
    'savingsGoals': ['startOn', 'deadline', 'achievedOn'],
    'goalContributions': ['occurredOn'],
    'onlinePurchases': ['orderedOn'],
    'cardStatementNotes': ['statementOn'],
  };

  static final RegExp _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// Strict `YYYY-MM-DD` that also round-trips through [DateTime].
  static bool _isLocalDate(String value) {
    if (!_datePattern.hasMatch(value)) return false;
    final d = DateTime.utc(
      int.parse(value.substring(0, 4)),
      int.parse(value.substring(5, 7)),
      int.parse(value.substring(8, 10)),
    );
    return d.toIso8601String().startsWith(value);
  }
}

/// Loans present on both sides, by the side that supplies their rows.
typedef _LoanSides = ({Set<String> local, Set<String> incoming});

const _LoanSides _noLoanSides = (local: <String>{}, incoming: <String>{});

class _ImportRejected implements Exception {
  const _ImportRejected(this.message);
  final String message;
}
