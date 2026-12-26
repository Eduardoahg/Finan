import '../../../../core/money/currency.dart';
import '../alert_amount.dart';
import '../read_alert.dart';
import 'alert_reader.dart';
import 'reader_fields.dart';

/// How a merchant name has to be written after a given key.
enum _Names { any, capitals, title }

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

  /// What follows the first letter of a merchant name: it stays on its line,
  /// 40 characters at most in all, and ends at a connecting word, punctuation,
  /// an amount, the `Monto` or `Fecha` field or the next `Label:`.
  static const _rest =
      r"[\p{L}\d &'-]{0,39}?)"
      r'(?=\s{1,3}(?:(?:con|el|por|on|with|for|at|a\s{1,3}las)\b'
      r'|(?:(?:RD|US)\s?)?\$|(?:DOP|USD|Monto|MONTO|Fecha|FECHA)\b|\p{L}{1,20}:)'
      r'|\s{0,3}(?:[,.;|\t\n]|$))';

  /// Where a merchant is named, most explicit first. Only the `Comercio:`
  /// label says that whatever follows is the merchant.
  static final _merchants = [
    (
      RegExp('\\b[Cc](?:omercio|OMERCIO)[ \t]{0,3}:[ \t]{0,3}(\\p{L}$_rest', unicode: true),
      _Names.any,
    ),
    (RegExp('\\ben\\s{1,3}(\\p{Lu}$_rest', unicode: true), _Names.capitals),
    (RegExp('\\bat\\s{1,3}(\\p{Lu}$_rest', unicode: true), _Names.title),
    (
      RegExp(
        '\\b(?:[Pp]ago de [Ss]ervicio|PAGO DE SERVICIO)[ \t]{1,3}(\\p{Lu}$_rest',
        unicode: true,
      ),
      _Names.title,
    ),
  ];

  /// Words that open a phrase which is not a merchant.
  static const _notNames = {
    'a', 'al', 'con', 'de', 'del', 'en', 'por', 'su', 'tu', 'your', //
    'aprobada', 'aprobado', 'declinada', 'declinado', 'exitosa', 'exitoso',
    'procesado', 'realizada', 'realizado', 'rechazado',
    'comercio', 'estatus', 'fecha', 'monto',
    'cuotas', 'efectivo', 'linea', 'línea', 'the', 'no', 'am', 'pm',
    'app', 'atm', 'cajero', 'internet',
  };

  /// Lower-case words a capitalized name may carry.
  static const _connectors = {'and', 'de', 'del', 'la', 'las', 'los', 'of', 'y'};

  static String? _merchantOf(String text) {
    for (final (pattern, names) in _merchants) {
      for (final m in pattern.allMatches(text)) {
        final name = m.group(1)!.trim();
        if (_isName(name, names)) return name;
      }
    }
    return null;
  }

  /// The text comes from an alert, so anything doubtful is dropped: no
  /// merchant is better than a wrong one.
  static bool _isName(String name, _Names names) {
    final words = name.split(' ').where((w) => w.isNotEmpty).toList();
    final first = words.first;
    if (_notNames.contains(first.toLowerCase())) return false;
    if (name.toLowerCase() == 'el exterior') return false;
    if (AlertAmount.currencyOf(first, baseCurrency: 'DOP') != null) return false;
    return switch (names) {
      _Names.any => true,
      _Names.capitals => name == name.toUpperCase(),
      _Names.title => words.every((w) => _connectors.contains(w) || !_startsLower(w)),
    };
  }

  static bool _startsLower(String word) => word[0] != word[0].toUpperCase();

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
      merchant: _merchantOf(text),
      confidenceBp: confidence < 1000 ? 1000 : confidence,
    );
  }
}
