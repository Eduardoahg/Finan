import '../../../../core/money/currency.dart';
import '../alert_amount.dart';
import '../read_alert.dart';
import 'alert_reader.dart';
import 'merchant_finder.dart';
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

  /// The same, right after an amount (`RD$500 disponibles`). Before another
  /// amount or a colon it names the next one.
  static final _balanceAfter = RegExp(
    r'\s{0,3}(?:disponibles?|(?:de|en)\s{1,3}(?:balance|saldo))\b(?!\s{0,3}(?::|\$|RD|US|\d))',
    caseSensitive: false,
  );
  static final _sentenceEnd = RegExp(r'[.!?]\s{1,3}(?=\p{Lu})', unicode: true);

  /// A debit card or a payroll account is a product, not a movement.
  static final _product = RegExp(
    r'(?:cuenta|tarjeta)\s{1,3}de\s{1,3}(?:d[eé]bito|cr[eé]dito|n[oó]mina)',
    caseSensitive: false,
  );

  /// Whether the amount between [start] and [end] is a balance. Only the text
  /// since the [previousEnd] amount counts: a balance word close to it, or
  /// one farther back in its sentence with no movement named after it.
  static bool _isBalance(String text, int previousEnd, int start, int end) {
    final near = start - 30 > previousEnd ? start - 30 : previousEnd;
    if (_balance.hasMatch(text.substring(near, start))) return true;
    if (_balanceAfter.matchAsPrefix(text, end) != null) return true;
    final far = start - 200 > previousEnd ? start - 200 : previousEnd;
    final sentence = text.substring(far, start).split(_sentenceEnd).last;
    final word = _balance.allMatches(sentence).lastOrNull;
    if (word == null) return false;
    final rest = sentence.substring(word.end).replaceAll(_product, ' ').toLowerCase();
    return ReaderFields.kindOf(rest) == null;
  }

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

    /// Amounts written before their currency.
    void addTrailing(RegExp pattern) {
      var previousEnd = 0;
      for (final m in pattern.allMatches(text)) {
        final from = previousEnd;
        previousEnd = m.end;
        if (!_isBalance(text, from, m.start, m.end)) add(m.group(2)!, m.group(1)!);
      }
    }

    var previousEnd = 0;
    var sawBalance = false;
    for (final m in _before.allMatches(text)) {
      final token = m.group(1)!;
      // A three-letter word only counts in upper case (USD, not "por").
      if (token.length == 3 && token != token.toUpperCase()) continue;
      final from = previousEnd;
      previousEnd = m.end;
      if (_isBalance(text, from, m.start, m.end)) {
        sawBalance = true;
        continue;
      }
      add(token, m.group(2)!);
    }
    if (amounts.isEmpty && !sawBalance) {
      addTrailing(_after);
    }
    if (amounts.isEmpty && !sawBalance) {
      addTrailing(_afterWord);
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
      merchant: MerchantFinder.find(text),
      confidenceBp: confidence < 1000 ? 1000 : confidence,
    );
  }
}
