import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/money/currency.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../domain/backup_models.dart';

/// Thrown inside the DB transaction to roll back a dry run.
class _DryRun implements Exception {
  const _DryRun(this.summary);
  final ImportSummary summary;
}

typedef _Handler = ({
  String name,
  TableInfo<Table, DataClass> table,
  Insertable<DataClass> Function(Map<String, dynamic> json) fromJson,
});

/// Full JSON backup of every synced table, tombstones included.
///
/// Import is all-or-nothing (one DB transaction) and the database CHECK and
/// foreign-key constraints act as the final validation layer.
///
/// Merging is last-writer-wins per row (`updatedAt`), except for the rows of
/// a loan present on both sides (R30): the side whose loan row wins supplies
/// that loan's installments, payments and loan-linked transactions whole,
/// since a terms edit regenerates installments under new ids.
class JsonBackupService {
  JsonBackupService(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  /// Tables in dependency order (parents before children).
  late final List<_Handler> _handlers = [
    (name: 'accounts', table: _db.accounts, fromJson: AccountRow.fromJson),
    (name: 'categories', table: _db.categories, fromJson: CategoryRow.fromJson),
    (name: 'counterparties', table: _db.counterparties, fromJson: CounterpartyRow.fromJson),
    (name: 'incomeSources', table: _db.incomeSources, fromJson: IncomeSourceRow.fromJson),
    (name: 'tags', table: _db.tags, fromJson: TagRow.fromJson),
    (name: 'exchangeRates', table: _db.exchangeRates, fromJson: ExchangeRateRow.fromJson),
    // Before transactions: they reference rules via recurring_rule_id.
    (name: 'recurringRules', table: _db.recurringRules, fromJson: RecurringRuleRow.fromJson),
    // Loans reference accounts and counterparties; installments reference loans.
    (name: 'loans', table: _db.loans, fromJson: LoanRow.fromJson),
    (name: 'loanInstallments', table: _db.loanInstallments, fromJson: LoanInstallmentRow.fromJson),
    (name: 'transactions', table: _db.transactions, fromJson: TransactionRow.fromJson),
    // Payments reference installments and the transactions they created.
    (name: 'loanPayments', table: _db.loanPayments, fromJson: LoanPaymentRow.fromJson),
    (name: 'transactionTags', table: _db.transactionTags, fromJson: TransactionTagRow.fromJson),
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
      tables[name] = maps;
    }
    if (totalRows > 500000) return bad('El respaldo tiene demasiadas filas');
    if (tables['userSettings']!.length > 1) return bad('Respaldo dañado (preferencias)');
    return Ok(tables);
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
      // Fresh install: drop the default seed so the backup is restored exactly.
      await _db.delete(_db.categories).go();
      await _db.delete(_db.counterparties).go();
      await _db.delete(_db.tags).go();
      await _db.delete(_db.exchangeRates).go();
    }

    await _applySettings(tables['userSettings']!, summary, pristine: pristine);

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

    for (final h in _handlers) {
      final counts = summary.table(h.name);
      var rows = tables[h.name]!;
      if (h.name == 'categories') {
        // Parents first so child rows satisfy the foreign key.
        rows = [...rows]
          ..sort((a, b) => (a['parentId'] == null ? 0 : 1) - (b['parentId'] == null ? 0 : 1));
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
        if (h.name == 'transactions') await _assertLoanReference(json);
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
        if (!forced && existing != null && existing.read<int>('updated_at') >= incomingUpdated) {
          counts.skipped++;
          continue;
        }
        json['syncState'] = 1;
        await _db
            .into(h.table)
            .insertOnConflictUpdate(forced ? _exact(h.name, json) : h.fromJson(json));
        existing == null ? counts.inserted++ : counts.updated++;
      }
    }
    AppLogger.info('Backup import applied at $now (${summary.mode.name})');
    return summary;
  }

  /// [json] as a companion that also writes its null columns, so an incoming
  /// row that won its loan fully replaces the local one (a data class upsert
  /// leaves columns that are null in it untouched, e.g. `deletedAt`).
  /// Installments never need it: the local ones were deleted.
  static Insertable<DataClass> _exact(String table, Map<String, dynamic> json) => switch (table) {
    'loanPayments' => LoanPaymentRow.fromJson(json).toCompanion(false),
    'transactions' => TransactionRow.fromJson(json).toCompanion(false),
    _ => LoanInstallmentRow.fromJson(json).toCompanion(false),
  };

  /// Loan id a row of [table] belongs to, for the tables merged per loan.
  static String? _loanOf(String table, Map<String, dynamic> json) {
    if (table != 'loanInstallments' && table != 'loanPayments' && table != 'transactions') {
      return null;
    }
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
  /// incoming rows are written. Payments and transactions become tombstones
  /// (sync still sees them go; incoming rows with the same id overwrite
  /// them); installments are hard-deleted because of the unique
  /// (loan_id, seq) index, after the payments let go of them. Returns how
  /// many live payments and movements it replaced (R32).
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
      ),
    );
    await (_db.delete(_db.loanInstallments)..where((i) => i.loanId.equals(loanId))).go();
    final transactions =
        await (_db.update(
          _db.transactions,
        )..where((t) => t.loanId.equals(loanId) & t.deletedAt.isNull())).write(
          TransactionsCompanion(
            deletedAt: Value(now),
            updatedAt: Value(now),
            syncState: const Value(1),
          ),
        );
    return (payments: payments, transactions: transactions);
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
  }) async {
    final counts = summary.table('userSettings');
    if (rows.isEmpty) return;
    final incoming = UserSettingsRow.fromJson(rows.single);
    if (!Currency.isSupported(incoming.baseCurrency)) {
      throw const _ImportRejected('Moneda base no soportada en el respaldo');
    }
    final local = await _db.select(_db.userSettings).getSingle();
    if (!pristine && incoming.baseCurrency != local.baseCurrency) {
      throw _ImportRejected(
        'El respaldo usa ${incoming.baseCurrency} como moneda base y este dispositivo '
        '${local.baseCurrency}. Solo se puede fusionar con la misma moneda base.',
      );
    }
    if (pristine) {
      await _db.delete(_db.userSettings).go();
      await _db.into(_db.userSettings).insert(incoming.copyWith(syncState: 1));
      counts.inserted++;
    } else if (incoming.updatedAt > local.updatedAt) {
      await (_db.update(_db.userSettings)..where((s) => s.id.equals(local.id))).write(
        UserSettingsCompanion(
          secondaryCurrencies: Value(incoming.secondaryCurrencies),
          themeMode: Value(incoming.themeMode),
          locale: Value(incoming.locale),
          firstDayOfWeek: Value(incoming.firstDayOfWeek),
          updatedAt: Value(incoming.updatedAt),
          syncState: const Value(1),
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
    for (final key in const ['currencyCode', 'toCurrencyCode', 'fromCurrency', 'toCurrency']) {
      final code = json[key];
      if (code != null && (code is! String || !Currency.isSupported(code))) {
        throw _ImportRejected('Moneda no soportada en $table');
      }
    }
    if (table == 'loanInstallments') _assertInstallment(json);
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
    ];
    if (parts.any((v) => v is! int)) {
      throw const _ImportRejected('Cuota no válida en loanInstallments');
    }
    final total = (parts[0] as int) + (parts[1] as int) + (parts[2] as int);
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

  /// Local `YYYY-MM-DD` columns compared as text, so their format matters.
  static const _dateKeys = {
    'recurringRules': ['startOn', 'endOn', 'nextDueOn'],
    'transactions': ['recurringDueOn'],
    'loans': ['startOn', 'firstDueOn'],
    'loanInstallments': ['dueOn'],
    'loanPayments': ['paidOn'],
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
