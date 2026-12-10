import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';
import '../../../core/utils/dates.dart';
import '../../transactions/domain/transaction_entry.dart';
import 'csv_safety.dart';

enum CsvDateFormat {
  ymd('AAAA-MM-DD'),
  dmy('DD/MM/AAAA'),
  mdy('MM/DD/AAAA');

  const CsvDateFormat(this.label);
  final String label;
}

enum CsvAmountMode {
  /// One column; positive = income, negative = expense.
  signed('Una columna con signo'),

  /// Separate debit (expense) and credit (income) columns.
  debitCredit('Columnas débito y crédito');

  const CsvAmountMode(this.label);
  final String label;
}

/// How the columns of a bank CSV map to transaction fields.
class CsvMapping {
  const CsvMapping({
    required this.accountId,
    required this.currency,
    required this.dateColumn,
    this.dateFormat = CsvDateFormat.dmy,
    this.descriptionColumn,
    this.amountMode = CsvAmountMode.signed,
    this.amountColumn,
    this.debitColumn,
    this.creditColumn,
    this.invertSign = false,
    this.decimalSeparator = '.',
    this.hasHeader = true,
  });

  final String accountId;
  final Currency currency;
  final int dateColumn;
  final CsvDateFormat dateFormat;
  final int? descriptionColumn;
  final CsvAmountMode amountMode;
  final int? amountColumn;
  final int? debitColumn;
  final int? creditColumn;

  /// Some banks export expenses as positive numbers.
  final bool invertSign;
  final String decimalSeparator;
  final bool hasHeader;
}

/// One parsed CSV line: a draft ready to save, or the reason it was skipped.
class CsvRowResult {
  const CsvRowResult.ok(this.line, TransactionDraft this.draft, this.externalRef) : error = null;
  const CsvRowResult.error(this.line, String this.error) : draft = null, externalRef = null;

  /// 1-based line number in the file.
  final int line;
  final TransactionDraft? draft;
  final String? externalRef;
  final String? error;

  bool get isOk => draft != null;
}

abstract final class CsvImportPlanner {
  static const int maxRows = 20000;

  static List<CsvRowResult> plan(List<List<String>> rows, CsvMapping m) {
    final results = <CsvRowResult>[];
    final seen = <String, int>{};
    final start = m.hasHeader ? 1 : 0;
    final end = rows.length < start + maxRows ? rows.length : start + maxRows;

    for (var i = start; i < end; i++) {
      final line = i + 1;
      final row = rows[i];
      if (row.every((c) => c.trim().isEmpty)) continue;
      String cell(int? index) => (index != null && index < row.length) ? row[index].trim() : '';

      final date = parseDate(cell(m.dateColumn), m.dateFormat);
      if (date == null) {
        results.add(CsvRowResult.error(line, 'Fecha no válida'));
        continue;
      }

      int? signed;
      if (m.amountMode == CsvAmountMode.signed) {
        signed = parseAmount(cell(m.amountColumn), m.currency, m.decimalSeparator);
      } else {
        final debit = parseAmount(cell(m.debitColumn), m.currency, m.decimalSeparator);
        final credit = parseAmount(cell(m.creditColumn), m.currency, m.decimalSeparator);
        if ((credit ?? 0) != 0) {
          signed = credit!.abs();
        } else if ((debit ?? 0) != 0) {
          signed = -debit!.abs();
        }
      }
      if (signed == null || signed == 0) {
        results.add(CsvRowResult.error(line, 'Monto no válido'));
        continue;
      }
      if (m.invertSign) signed = -signed;

      final description = sanitizeImportedText(cell(m.descriptionColumn));
      final baseKey =
          'csv|${m.accountId}|${LocalDates.format(date)}|$signed|${description.toLowerCase()}';
      // Identical lines in the same file are different movements.
      final occurrence = seen.update(baseKey, (n) => n + 1, ifAbsent: () => 1);
      final externalRef = '$baseKey#$occurrence';

      results.add(
        CsvRowResult.ok(
          line,
          TransactionDraft(
            kind: signed > 0 ? TransactionKind.income : TransactionKind.expense,
            accountId: m.accountId,
            amountMinor: signed.abs(),
            occurredAt: DateTime(date.year, date.month, date.day, 12),
            description: description,
            origin: TransactionOrigin.importCsv,
            externalRef: externalRef,
          ),
          externalRef,
        ),
      );
    }
    return results;
  }

  static DateTime? parseDate(String text, CsvDateFormat format) {
    final parts = text.split(RegExp(r'[^0-9]+')).where((p) => p.isNotEmpty).toList();
    if (parts.length < 3) return null;
    final numbers = parts.take(3).map(int.tryParse).toList();
    if (numbers.contains(null)) return null;
    final (y, mo, d) = switch (format) {
      CsvDateFormat.ymd => (numbers[0]!, numbers[1]!, numbers[2]!),
      CsvDateFormat.dmy => (numbers[2]!, numbers[1]!, numbers[0]!),
      CsvDateFormat.mdy => (numbers[2]!, numbers[0]!, numbers[1]!),
    };
    final year = y < 100 ? 2000 + y : y;
    if (year < 1970 || year > 2100 || mo < 1 || mo > 12 || d < 1 || d > 31) return null;
    final date = DateTime(year, mo, d);
    return date.month == mo ? date : null; // rejects 31/02
  }

  /// Parses bank amounts like "RD$ -1,234.50", "(45.00)" or "1.234,50".
  static int? parseAmount(String text, Currency currency, String decimalSeparator) {
    if (text.isEmpty) return null;
    var negative = false;
    var clean = text.trim();
    if (clean.startsWith('(') && clean.endsWith(')')) {
      negative = true;
      clean = clean.substring(1, clean.length - 1);
    }
    clean = clean.replaceAll(RegExp(r'[^0-9.,\-\u2212]'), '');
    if (clean.endsWith('-')) {
      negative = true;
      clean = clean.substring(0, clean.length - 1);
    }
    final result = MoneyParser.parse(
      clean,
      currency,
      decimalSeparator: decimalSeparator,
      allowNegative: true,
    );
    if (!result.isOk) return null;
    return negative ? -result.value!.abs() : result.value;
  }
}
