import '../alert_amount.dart';

/// How a merchant name has to be written after a given key.
enum _Names { any, capitals, title }

/// Finds the merchant named in the text of a bank alert. The text is
/// untrusted, so anything doubtful is dropped: no merchant is better than a
/// wrong one.
abstract final class MerchantFinder {
  static const _maxLength = 40;

  /// The stretch after a key that may hold a name, bounded and on one line.
  static const _segment = r"[\p{L}\d &'-]{0,120})";

  /// Where a merchant is named, most explicit first. Only the `Comercio:`
  /// label says that whatever follows is the merchant. The name is captured
  /// inside a lookahead, so a rejected match does not hide the next key.
  static final _keys = [
    (
      RegExp('\\b[Cc](?:omercio|OMERCIO)[ \t]{0,3}:[ \t]{0,3}(?=(\\p{L}$_segment)', unicode: true),
      _Names.any,
    ),
    (RegExp('\\ben\\s{1,3}(?=(\\p{Lu}$_segment)', unicode: true), _Names.capitals),
    (RegExp('\\bat\\s{1,3}(?=(\\p{Lu}$_segment)', unicode: true), _Names.title),
    (
      RegExp(
        '\\b(?:[Pp]ago de [Ss]ervicio|PAGO DE SERVICIO)[ \t]{1,3}(?=(\\p{Lu}$_segment)',
        unicode: true,
      ),
      _Names.title,
    ),
  ];

  /// What may follow a name that no word cut short: punctuation, an amount or
  /// the end of the text.
  static final _nameEnd = RegExp(r'[ ]{0,3}(?:[,.;:|$\t\n]|$)');

  /// Words that name another field of the alert, or the state of the
  /// movement. A name never starts with one and ends before one.
  static const _fieldWords = {
    'autorizacion', 'autorización', 'balance', 'canal', 'categoria', 'categoría', //
    'codigo', 'código', 'comprobante', 'cuenta', 'descripcion', 'descripción',
    'detalle', 'disponible', 'estado', 'estatus', 'fecha', 'hora', 'lugar',
    'moneda', 'monto', 'numero', 'número', 'ref', 'referencia', 'saldo',
    'tarjeta', 'terminada', 'terminado', 'tipo', 'transaccion', 'transacción',
  };
  static const _statusWords = {
    'aplicada', 'aplicado', 'aprobada', 'aprobado', 'completada', 'completado', //
    'confirmada', 'confirmado', 'declinada', 'declinado', 'denegada',
    'denegado', 'exitosa', 'exitoso', 'pendiente', 'procesada', 'procesado',
    'realizada', 'realizado', 'rechazada', 'rechazado',
  };

  /// Words that end a name, in any case.
  static const _endWords = {
    ..._fieldWords, ..._statusWords, //
    'at', 'con', 'desde', 'dop', 'el', 'for', 'on', 'por', 'usd', 'with',
  };

  /// Words that open a phrase which is not a merchant.
  static const _notNames = {
    ..._fieldWords, ..._statusWords, //
    'a', 'al', 'con', 'de', 'del', 'desde', 'en', 'por', 'su', 'tu', 'your',
    'am', 'app', 'atm', 'cajero', 'comercio', 'credito', 'crédito', 'cuotas',
    'debito', 'débito', 'efectivo', 'electronico', 'electrónico', 'internet',
    'linea', 'línea', 'no', 'pm', 'the',
  };

  static const _notPhrases = {'el exterior'};

  /// Lower-case words a capitalized name may carry, but not end with.
  static const _connectors = {'and', 'de', 'del', 'la', 'las', 'los', 'of', 'y'};

  static String? find(String text) {
    for (final (key, names) in _keys) {
      for (final m in key.allMatches(text)) {
        final name = _nameIn(text, m.end, m.group(1)!);
        if (name != null && _isName(name, names)) return name;
      }
    }
    return null;
  }

  /// The words of [segment], which starts at [start] in [text], up to the
  /// first one that ends a name. Null when the name runs into anything else.
  static String? _nameIn(String text, int start, String segment) {
    final words = segment.split(' ').where((w) => w.isNotEmpty).toList();
    var length = 1;
    while (length < words.length && !_endsName(words, length)) {
      length++;
    }
    if (length == words.length) {
      final end = start + segment.length;
      if (_nameEnd.matchAsPrefix(text, end) == null) return null;
      final rest = text.substring(end).trimLeft();
      // `No.` numbers something, and `RD$` starts an amount.
      final last = words.last.toLowerCase();
      if (length > 1 &&
          ((last == 'no' && rest.startsWith('.')) ||
              ((last == 'rd' || last == 'us') && rest.startsWith(r'$')) ||
              rest.startsWith(':'))) {
        length--;
      } else if (rest.startsWith(':')) {
        return null;
      }
    }
    return words.take(length).join(' ');
  }

  static bool _endsName(List<String> words, int i) {
    final word = words[i].toLowerCase();
    if (word == 'a') return i + 1 < words.length && words[i + 1].toLowerCase() == 'las';
    return _endWords.contains(word);
  }

  static bool _isName(String name, _Names names) {
    if (name.length > _maxLength) return false;
    final words = name.split(' ');
    final first = words.first;
    if (_notNames.contains(first.toLowerCase())) return false;
    if (_notPhrases.contains(name.toLowerCase())) return false;
    if (_connectors.contains(words.last)) return false;
    if (AlertAmount.currencyOf(first, baseCurrency: 'DOP') != null) return false;
    return switch (names) {
      _Names.any => true,
      _Names.capitals => name == name.toUpperCase(),
      _Names.title => words.every((w) => _connectors.contains(w) || !_startsLower(w)),
    };
  }

  static bool _startsLower(String word) => word[0] != word[0].toUpperCase();
}
