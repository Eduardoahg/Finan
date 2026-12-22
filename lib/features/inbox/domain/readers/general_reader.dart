import '../../../../core/money/currency.dart';
import '../alert_amount.dart';
import '../read_alert.dart';
import 'alert_reader.dart';
import 'reader_fields.dart';

/// Reads an alert of any bank: amount next to a currency token, date, last
/// four card digits and the kind by keywords. Works on text already passed
/// through [AlertReaders.normalize].
final class GeneralReader implements AlertReader {
  GeneralReader({required this.baseCurrency});

  final String baseCurrency;

  // Patterns are flat and bounded: Dart regexes backtrack.
  static final _before = RegExp(
    r'(RD\s?\$|US\s?\$|\$|\b[A-Z]{3}\b)\s{0,3}(\d[\d.,]{0,24})',
    caseSensitive: false,
  );
  static final _after = RegExp(r'(\d[\d.,]{0,24})\s{0,3}([A-Z]{3})\b');
  static final _afterWord = RegExp(
    r'(\d[\d.,]{0,24})\s{0,3}(pesos?|d[oó]lar(?:es)?)\b',
    caseSensitive: false,
  );

  /// Words that mark the next amount as a balance, not the movement.
  static final _balance = RegExp(r'balance|saldo|disponible', caseSensitive: false);
  static final _merchant = RegExp(
    r"\ben\s+([A-Z][A-Z0-9 .&'-]{1,40}?)(?=\s+(?:con|el|por)\b|[,.;]|\n|$)",
  );

  @override
  ReadAlert? read(String text) {
    final amounts = <({int minor, String currency, bool explicit})>[];
    void add(String token, String number) {
      final trimmed = number.replaceAll(RegExp(r'[.,]+$'), '');
      final code = AlertAmount.currencyOf(token, baseCurrency: baseCurrency);
      if (code == null) return;
      final minor = AlertAmount.parse(trimmed, Currency.of(code));
      if (minor == null) return;
      amounts.add((minor: minor, currency: code, explicit: token.trim() != r'$'));
    }

    var previousEnd = 0;
    var sawBalance = false;
    for (final m in _before.allMatches(text)) {
      final token = m.group(1)!;
      // A three-letter word only counts in upper case (USD, not "por").
      if (token.length == 3 && token != token.toUpperCase()) continue;
      // Only the words since the previous amount (at most 30 characters)
      // say whether this one is a balance.
      final from = m.start - 30 > previousEnd ? m.start - 30 : previousEnd;
      previousEnd = m.end;
      if (_balance.hasMatch(text.substring(from, m.start))) {
        sawBalance = true;
        continue;
      }
      add(token, m.group(2)!);
    }
    if (amounts.isEmpty && !sawBalance) {
      for (final m in _after.allMatches(text)) {
        add(m.group(2)!, m.group(1)!);
      }
    }
    if (amounts.isEmpty && !sawBalance) {
      for (final m in _afterWord.allMatches(text)) {
        add(m.group(2)!, m.group(1)!);
      }
    }
    if (amounts.isEmpty) return null;

    final first = amounts.first;
    final lower = text.toLowerCase();
    final kind = ReaderFields.kindOf(lower);
    final date = ReaderFields.dateOf(text);
    final distinct = amounts.map((a) => (a.minor, a.currency)).toSet().length;

    var confidence = 8500;
    if (!first.explicit) confidence -= 2000;
    if (date == null) confidence -= 2000;
    if (distinct > 1) confidence -= 2000;
    if (kind == null) confidence -= 2000;

    return ReadAlert(
      kind: kind ?? AlertKind.expense,
      amountMinor: first.minor,
      currencyCode: first.currency,
      occurredOn: date,
      last4: ReaderFields.last4Of(text),
      merchant: _merchant.firstMatch(text)?.group(1)?.trim(),
      confidenceBp: confidence < 1000 ? 1000 : confidence,
    );
  }
}
