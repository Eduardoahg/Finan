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

  static final _word = RegExp(r'^[A-Za-z]{3}$');

  /// Words that mark the next amount as a balance, not the movement.
  static final _balance = RegExp(r'balance|saldo|disponible', caseSensitive: false);

  /// `Tiene RD$500 disponibles`: only with both sides is it a balance, since
  /// `Depósito de RD$500 disponible` is a movement.
  static final _have = RegExp(
    r'\b(?:tienes?|quedan?|cuentas?\s{1,3}con|dispones?\s{1,3}de|you\s{1,3}have)\s{1,3}$',
    caseSensitive: false,
  );
  static final _balanceAfter = RegExp(
    r'\s{0,3}(?:disponibles?|available|(?:de|en)\s{1,3}(?:balance|saldo))\b',
    caseSensitive: false,
  );

  /// What joins a balance named far back to its amount: `es de`, a colon or a
  /// new line.
  static final _states = RegExp(
    r'(?::|\n|\b(?:es|son|is)(?:\s{1,3}de)?)\s{0,3}$',
    caseSensitive: false,
  );
  static final _paidFor = RegExp(r'\b(?:por|for)\s{1,3}$', caseSensitive: false);
  static final _sentenceEnd = RegExp(r'[.!?]\s{1,3}(?=\p{Lu})', unicode: true);

  /// A debit card or a payroll account is a product, not a movement.
  static final _product = RegExp(
    r'(?:cuenta|tarjeta)\s{1,3}de\s{1,3}(?:d[eé]bito|cr[eé]dito|n[oó]mina)',
    caseSensitive: false,
  );

  /// Words of a movement that [ReaderFields.kindOf] does not know.
  static final _movement = RegExp(
    r'transf|transac|movimiento|env[ií]|recib|ingreso|acredit|abon|debit|utiliz|usad|'
    r'us[oó](?!\p{L})|usaste|pag[oó](?!\p{L})|pagad|pagaste|retir[aeó]|gast[aeó]|descont|'
    r'cobr|cheque|insuficien|comisi[oó]n|inter[eé]s|remesa|reembols|devoluci|desembols|'
    r'consum|compr[oó]|cargad|cuota|operaci|suscripci|credited|recarg|avance|cashback|purchase|payment|deposit|withdr|spent|charge|refund|'
    r'(?<!\p{L})(?:sent|used|paid|received)(?!\p{L})',
    caseSensitive: false,
    unicode: true,
  );

  /// `Tras su compra, el balance…` only says when.
  static final _aside = RegExp(
    r'(?<!\p{L})(?:tras|luego\s{1,3}de|despu[eé]s\s{1,3}de)\s{1,3}(?:su|la|el|tu)'
    r'(?:\s{1,3}\p{L}{1,20}){1,2}\s{0,3},',
    caseSensitive: false,
    unicode: true,
  );

  /// `Alerta de saldo` is the title of any alert.
  static final _title = RegExp(
    r'(?:alerta|aviso|notificaci[oó]n)\s{1,3}de\s{1,3}(?:balance|saldo)|balance\s{1,3}alert',
    caseSensitive: false,
  );

  static bool _namesMovement(String text) {
    final rest = text.replaceAll(_product, ' ').replaceAll(_aside, ' ');
    return _movement.hasMatch(rest) || ReaderFields.kindOf(rest.toLowerCase()) != null;
  }

  /// Whether the amount between [start] and [end] is a balance. Only the text
  /// since the [previousEnd] amount counts. Losing a movement is worse than
  /// taking a balance for one, so past the closest words the text has to say
  /// plainly that the amount is the balance, and name no movement.
  /// [trailing] is for amounts written before their currency.
  static bool _isBalance(
    String text,
    int previousEnd,
    int start,
    int end, {
    bool trailing = false,
  }) {
    final far = start - 200 > previousEnd ? start - 200 : previousEnd;
    final before = text.substring(far, start);
    final sentence = before.split(_sentenceEnd).last;
    final inSentence = _balance.hasMatch(sentence);
    final near = start - 30 > previousEnd ? start - 30 : previousEnd;
    if (_balance.hasMatch(text.substring(near, start))) {
      if (trailing) {
        return inSentence && !_paidFor.hasMatch(before) && !_namesMovement(sentence);
      }
      return inSentence || !_namesMovement(sentence);
    }
    if (_namesMovement(before)) return false;
    if (_have.hasMatch(before) && _balanceAfter.matchAsPrefix(text, end) != null) return true;
    return _balance.hasMatch(sentence.replaceAll(_title, ' ')) && _states.hasMatch(before);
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
        if (_isBalance(text, from, m.start, m.end, trailing: true)) continue;
        add(m.group(2)!, m.group(1)!);
      }
    }

    var previousEnd = 0;
    var sawBalance = false;
    for (final m in _before.allMatches(text)) {
      final token = m.group(1)!;
      // A three-letter word only counts in upper case (USD, not "por").
      if (_word.hasMatch(token) && token != token.toUpperCase()) continue;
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
      mixedLast4: ReaderFields.hasMixedLast4(text),
      merchant: MerchantFinder.find(text),
      confidenceBp: confidence < 1000 ? 1000 : confidence,
    );
  }
}
