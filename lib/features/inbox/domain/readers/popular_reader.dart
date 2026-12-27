import '../../../../core/money/currency.dart';
import '../alert_amount.dart';
import '../read_alert.dart';
import 'alert_reader.dart';
import 'reader_fields.dart';

/// Banco Popular Dominicano alerts (notificaciones@popularenlinea.com):
/// card purchases (approved or declined), branch deposits and withdrawals,
/// and digital transfers received. The text may come as a tab table, a
/// pipe table or the one-line preview. Only the first table is read.
final class PopularReader implements AlertReader {
  const PopularReader();

  static const bankName = 'Banco Popular';

  /// A time of day, which a date cell may carry after the date.
  static const timeSource = r'\d{1,2}:\d{2}(?::\d{2})?(?:\s{0,3}[ap]\.?\s?m\.?(?![a-z]))?';
  static final _leadingTime = RegExp('^\\s{0,3}$timeSource', caseSensitive: false);

  static final _amount = RegExp(r'(RD|US)\s?\$\s?(\d[\d.,]{0,24})', caseSensitive: false);
  static final _date = RegExp(r'\b\d{1,2}/\d{1,2}/\d{4}\b');
  static final _stop = RegExp(
    r'\s(?:Aprobada|Declinada|No posee|Si necesita|En caso)\b',
    caseSensitive: false,
  );

  /// A cell that holds only the status, so the merchant cell was empty.
  static final _status = RegExp(
    r'^(?:(?:aprobada|declinada)[ \t]{0,3}(?:\n|$)|no posee\b)',
    caseSensitive: false,
  );

  @override
  ReadAlert? read(String text) {
    final lower = text.toLowerCase();
    final kind = _kindOf(lower);
    if (kind == null) return null;
    final isPopular = lower.contains('banco popular') || lower.contains('popularenlinea');
    final isCard = kind == AlertKind.expense || kind == AlertKind.declined;
    if (!isPopular &&
        !lower.contains('gracias por utilizar su') &&
        !lower.contains('le informamos los detalles de la transacción')) {
      return null;
    }

    final header = text.indexOf(RegExp(r'\bMonto\b'));
    if (header < 0) return null;
    final amount = _amount.firstMatch(text.substring(header));
    if (amount == null) return null;
    final code = amount.group(1)!.toUpperCase() == 'US' ? 'USD' : 'DOP';
    final minor = AlertAmount.parse(
      amount.group(2)!.replaceAll(RegExp(r'[.,]+$'), ''),
      Currency.of(code),
    );
    if (minor == null) return null;

    final afterAmount = text.substring(header + amount.end);
    final date = _date.firstMatch(afterAmount);
    final occurredOn = date == null ? null : ReaderFields.dateOf(date.group(0)!);
    final field = date == null
        ? null
        : _firstColumn(afterAmount.substring(date.end).replaceFirst(_leadingTime, ''));
    final last4 = ReaderFields.last4Of(text);

    return ReadAlert(
      kind: kind,
      amountMinor: minor,
      currencyCode: code,
      occurredOn: occurredOn,
      last4: last4,
      mixedLast4: ReaderFields.hasMixedLast4(text),
      merchant: isCard ? field : null,
      channel: isCard ? null : field,
      bankName: bankName,
      confidenceBp: (occurredOn != null && last4 != null) ? 9500 : 8000,
    );
  }

  static AlertKind? _kindOf(String lower) {
    if (lower.contains('declinada') || lower.contains('no posee pin')) return AlertKind.declined;
    if (lower.contains('transacción de retiro')) return AlertKind.withdrawal;
    if (lower.contains('transacción de depósito') || lower.contains('transferencia recibida')) {
      return AlertKind.income;
    }
    if (lower.contains('gracias por utilizar su')) return AlertKind.expense;
    return null;
  }

  /// The column that follows the date: up to the next tab or `|`, or, in the
  /// one-line preview, up to the status or closing words.
  static String? _firstColumn(String rest) {
    String value;
    if (rest.contains(RegExp('[\t|]'))) {
      value = rest
          .split(RegExp('[\t|]'))
          .map((s) => s.trim())
          .firstWhere((s) => s.isNotEmpty, orElse: () => '');
    } else {
      final stop = _stop.firstMatch(rest);
      value = (stop == null ? rest : rest.substring(0, stop.start)).trim();
    }
    if (_status.hasMatch(value)) return null;
    final clean = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.isEmpty || clean.startsWith('---')) return null;
    return clean.length > 60 ? clean.substring(0, 60) : clean;
  }
}
