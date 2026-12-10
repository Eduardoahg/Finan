import 'package:csv/csv.dart';
import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/fx_converter.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/result/result.dart';
import '../../transactions/domain/transaction_repository.dart';
import '../domain/backup_models.dart';
import '../domain/csv_import.dart';
import '../domain/csv_safety.dart';

/// Outcome of importing CSV lines.
typedef CsvImportOutcome = ({int imported, int duplicates, int failed});

class CsvService {
  CsvService(this._db, this._transactions);

  final AppDatabase _db;
  final TransactionRepository _transactions;

  static const _plain = MoneyFormatter(groupSeparator: '');

  static const List<String> exportHeader = [
    'fecha',
    'tipo',
    'cuenta',
    'monto',
    'moneda',
    'cuenta_destino',
    'monto_destino',
    'moneda_destino',
    'tasa_a_base',
    'monto_base',
    'moneda_base',
    'categoria',
    'fuente_ingreso',
    'contraparte',
    'metodo_pago',
    'descripcion',
    'nota',
    'etiquetas',
    'estado',
    'id',
  ];

  /// All live transactions as a spreadsheet-friendly CSV (UTF-8 BOM, CRLF).
  Future<String> exportTransactions() async {
    final settings = await _db.select(_db.userSettings).getSingle();
    final accounts = {for (final a in await _db.select(_db.accounts).get()) a.id: a};
    final categories = {for (final c in await _db.select(_db.categories).get()) c.id: c};
    final sources = {for (final s in await _db.select(_db.incomeSources).get()) s.id: s};
    final parties = {for (final c in await _db.select(_db.counterparties).get()) c.id: c};
    final tagNames = {for (final t in await _db.select(_db.tags).get()) t.id: t.name};
    final links = await (_db.select(_db.transactionTags)..where((l) => l.deletedAt.isNull())).get();
    final tagsByTx = <String, List<String>>{};
    for (final l in links) {
      final name = tagNames[l.tagId];
      if (name != null) tagsByTx.putIfAbsent(l.transactionId, () => []).add(name);
    }

    final rows =
        await (_db.select(_db.transactions)
              ..where((t) => t.deletedAt.isNull())
              ..orderBy([(t) => OrderingTerm.asc(t.occurredAt)]))
            .get();

    String amount(int? minor, String? code) {
      if (minor == null || code == null) return '';
      final currency = Currency.tryParse(code);
      if (currency == null) return '';
      final text = _plain.formatNumber(minor.abs(), currency.exponent);
      return minor < 0 ? '-$text' : text;
    }

    String categoryName(String? id) {
      final c = id == null ? null : categories[id];
      if (c == null) return '';
      final parent = c.parentId == null ? null : categories[c.parentId];
      return parent == null ? c.name : '${parent.name} > ${c.name}';
    }

    final data = <List<String>>[
      exportHeader,
      for (final t in rows)
        [
          t.occurredOn,
          t.kind,
          accounts[t.accountId]?.name ?? '',
          amount(t.amountMinor, t.currencyCode),
          t.currencyCode,
          t.toAccountId == null ? '' : accounts[t.toAccountId]?.name ?? '',
          amount(t.toAmountMinor, t.toCurrencyCode),
          t.toCurrencyCode ?? '',
          FxConverter.formatRate(t.fxRateE8),
          amount(t.baseAmountMinor, settings.baseCurrency),
          settings.baseCurrency,
          categoryName(t.categoryId),
          t.incomeSourceId == null ? '' : sources[t.incomeSourceId]?.name ?? '',
          t.counterpartyId == null ? '' : parties[t.counterpartyId]?.name ?? '',
          t.paymentMethod ?? '',
          t.description,
          t.note ?? '',
          (tagsByTx[t.id] ?? const []).join(', '),
          t.status,
          t.id,
        ],
    ];
    final safe = [for (final row in data) row.map(neutralizeCsvCell).toList()];
    return Csv(addBom: true).encode(safe);
  }

  /// Parses CSV text (delimiter auto-detected) into string cells.
  static Result<List<List<String>>> parse(String text) {
    if (text.length > kMaxImportBytes) {
      return const Err(ValidationFailure({'file': 'El archivo es demasiado grande'}));
    }
    try {
      final rows = Csv().decode(text.startsWith('﻿') ? text.substring(1) : text);
      final cells = [
        for (final row in rows) [for (final cell in row) cell?.toString() ?? ''],
      ];
      if (cells.isEmpty) {
        return const Err(ValidationFailure({'file': 'El archivo está vacío'}));
      }
      return Ok(cells);
    } on Object {
      return const Err(ValidationFailure({'file': 'No se pudo leer el CSV'}));
    }
  }

  /// Marks which planned lines already exist (imported before).
  Future<Set<String>> duplicatesOf(List<CsvRowResult> planned) =>
      _transactions.existingExternalRefs([
        for (final r in planned)
          if (r.externalRef != null) r.externalRef!,
      ]);

  /// Saves every valid, non-duplicate line. Each line is validated by the
  /// transaction repository like a manual entry.
  Future<CsvImportOutcome> import(List<CsvRowResult> planned, {int? fxRateE8}) async {
    final duplicates = await duplicatesOf(planned);
    var imported = 0;
    var failed = 0;
    for (final row in planned) {
      final draft = row.draft;
      if (draft == null) {
        failed++;
        continue;
      }
      if (duplicates.contains(row.externalRef)) continue;
      final result = await _transactions.save(draft.copyWith(fxRateE8: fxRateE8));
      result.isOk ? imported++ : failed++;
    }
    return (imported: imported, duplicates: duplicates.length, failed: failed);
  }
}
