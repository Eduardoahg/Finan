import '../alert_amount.dart';

/// What comes before a merchant name.
enum _Key { label, at, payment, en }

/// Finds the merchant named in the text of a bank alert. The text is
/// untrusted, so anything doubtful is dropped: no merchant is better than a
/// wrong one.
abstract final class MerchantFinder {
  static const _maxLength = 40;

  /// The stretch after a key that may hold a name, bounded and on one line.
  static const _segment = r"[\p{L}\d &'-]{0,120})";

  /// `Comercio:` says that whatever follows is the merchant.
  static final _label = RegExp(
    '\\b[Cc](?:omercio|OMERCIO)[ \t]{0,3}:[ \t]{0,3}(?=(\\p{L}$_segment)',
    unicode: true,
  );

  /// Words before a `Comercio:` label that make it about the kind or the
  /// number of merchant, not its name.
  static final _kindLabel = RegExp(
    r'\b(?:tipo|categor[ií]a|c[oó]digo|n[uú]mero|clase|rubro|giro)\s{1,3}del?\s{1,3}$',
    caseSensitive: false,
    unicode: true,
  );

  /// How a state ends (`Reversado`, `Fallida`); after "pago de servicio" such
  /// a word is not a merchant.
  static final _stateEnding = RegExp(r'[ai]d[oa]$', caseSensitive: false);

  /// `en X`, where only a name in capitals is taken, as written.
  static final _en = RegExp(
    r"\ben\s+([A-Z][A-Z0-9 .&'-]{1,40}?)(?=\s+(?:con|el|por)\b|[,.;]|\n|$)",
  );

  /// `en SU CUENTA` names where the money is, not the merchant.
  static final _ownProduct = RegExp(r'^(?:SU|TU)\s+(?:CUENTA|TARJETA)\b');

  // The name is captured inside a lookahead, so a rejected match does not
  // hide the next key.
  static final _enCapitalized = RegExp('\\ben[ \t]{1,3}(?=(\\p{Lu}$_segment)', unicode: true);
  static final _at = RegExp('\\bat\\s{1,3}(?=(\\p{Lu}$_segment)', unicode: true);
  static final _payment = RegExp(
    '\\b(?:[Pp]ago de [Ss]ervicio|PAGO DE SERVICIO)[ \t]{1,3}(?=(\\p{Lu}$_segment)',
    unicode: true,
  );

  /// What may follow a name that no word cut short: punctuation, an amount or
  /// the end of the text.
  static final _nameEnd = RegExp(r'[ ]{0,3}(?:[,.;:|$\t\n]|$)');

  /// Words that name another field of the alert, or the state of the
  /// movement. A name never starts with one and ends before one.
  static const _fieldWords = {
    'autorizacion', 'autorización', 'balance', 'canal', 'categoria', 'categoría', //
    'codigo', 'código', 'comprobante', 'cuenta', 'descripcion', 'descripción',
    'detalle', 'digitos', 'dígitos', 'disponible', 'estado', 'estatus', 'fecha',
    'hora', 'limite', 'límite', 'lugar', 'moneda', 'monto', 'numero', 'número',
    'ref', 'referencia', 'saldo', 'tarjeta', 'terminada', 'terminado', 'tipo',
    'transaccion', 'transacción', 'ultimos', 'últimos', 'valor',
  };
  static const _statusWords = {
    'aplicada', 'aplicado', 'aprobada', 'aprobado', 'completada', 'completado', //
    'confirmada', 'confirmado', 'declinada', 'declinado', 'denegada',
    'denegado', 'exitosa', 'exitosamente', 'exitoso', 'pendiente', 'procesada',
    'procesado', 'programada', 'programado', 'realizada', 'realizado',
    'rechazada', 'rechazado', 'recibida', 'recibido',
  };

  /// Words that end a name, in any case.
  static const _endWords = {
    ..._fieldWords, ..._statusWords, //
    'at', 'con', 'desde', 'dop', 'el', 'for', 'on', 'por', 'usd', 'with',
  };

  static const _english = {'at', 'for', 'on', 'with'};

  /// What may follow `CON` when it is not part of the name.
  static const _afterCon = {'la', 'su', 'tarjeta', 'tu'};
  static const _amountWords = {'dop', 'usd'};
  static final _digit = RegExp(r'^\d');

  /// Words that open a phrase which is not a merchant.
  static const _notNames = {
    ..._fieldWords, ..._statusWords, //
    'a', 'al', 'con', 'de', 'del', 'desde', 'en', 'por', 'su', 'tu', 'your', //
    'am', 'app', 'atm', 'automatico', 'automático', 'cajero', 'comercio', //
    'credito', 'crédito', 'cuotas', 'debito', 'débito', 'efectivo', //
    'electronico', 'electrónico', 'internet', 'linea', 'línea', 'no', 'pm', //
    'the',
  };

  /// After `en`, whole names that say where or how, not in which shop.
  static const _places = {
    'azua', 'bani', 'baní', 'bavaro', 'bávaro', 'bonao', 'boca chica', //
    'el exterior', 'españa', 'estados unidos', 'florida', 'haina', 'higuey', 'higüey',
    'la romana', 'la vega', 'miami', 'moca', 'new york', 'nueva york',
    'puerto plata', 'punta cana', 'republica dominicana',
    'república dominicana', 'san cristobal', 'san cristóbal',
    'san francisco de macoris', 'san francisco de macorís', 'san juan',
    'san pedro de macoris', 'san pedro de macorís', 'santiago',
    'santiago de los caballeros', 'santo domingo', 'santo domingo este',
    'santo domingo norte', 'santo domingo oeste', 'sosua', 'sosúa',
  };

  /// After `en`, words that open a bank, a channel, a currency or a date.
  static const _notShops = {
    'agencia', 'asociacion', 'asociación', 'banco', 'banreservas', 'bhd', //
    'caso', 'cooperativa', 'dolares', 'dólares', 'enero', 'febrero',
    'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre',
    'octubre', 'noviembre', 'diciembre', 'euros', 'nuestra', 'nuestro',
    'oficina', 'pesos', 'popular', 'scotiabank', 'sucursal',
  };

  /// Lower-case words a capitalized name may carry, but not end with.
  static const _connectors = {'and', 'de', 'del', 'la', 'las', 'los', 'of', 'y'};

  static String? find(String text) =>
      _after(_label, text, _Key.label) ??
      _afterEn(text) ??
      _after(_at, text, _Key.at) ??
      _after(_payment, text, _Key.payment) ??
      _after(_enCapitalized, text, _Key.en);

  static String? _afterEn(String text) {
    for (final m in _en.allMatches(text)) {
      final name = m.group(1)!.trim();
      if (!_ownProduct.hasMatch(name) && !_isCurrencySign(name)) return name;
    }
    return null;
  }

  /// The first acceptable name after [key]. A `Comercio:` value may be written
  /// any way; after other keys it has to be capitalized.
  static String? _after(RegExp pattern, String text, _Key key) {
    for (final m in pattern.allMatches(text)) {
      if (key == _Key.label && _isAboutKind(text, m.start)) continue;
      final name = _nameIn(text, m.end, m.group(1)!, key);
      if (name == null || !_isName(name, labelled: key == _Key.label)) continue;
      if (key == _Key.payment && _stateEnding.hasMatch(name.split(' ').first)) continue;
      if (key == _Key.en && !_isShop(name)) continue;
      return name;
    }
    return null;
  }

  static bool _isShop(String name) {
    final lower = name.toLowerCase();
    return !_places.contains(lower) && !_notShops.contains(lower.split(' ').first);
  }

  static bool _isAboutKind(String text, int label) =>
      _kindLabel.hasMatch(text.substring(label < 30 ? 0 : label - 30, label));

  /// The `RD` or `US` of an amount, left alone before its `$`.
  static bool _isCurrencySign(String name) => name == 'US' || name == 'RD';

  /// The words of [segment], which starts at [start] in [text], up to the
  /// first one that ends a name. Null when the name runs into anything else.
  static String? _nameIn(String text, int start, String segment, _Key key) {
    final words = segment.split(' ').where((w) => w.isNotEmpty).toList();
    final after = text.substring(start + segment.length).trimLeft();
    var length = 1;
    while (length < words.length && !_endsName(words, length, after, key)) {
      length++;
    }
    // After `en`, `Hotel Valor Real` and `Tienda Fecha 12` look the same.
    if (key == _Key.en && length < words.length) {
      final end = words[length];
      if (end != end.toLowerCase() && _fieldWords.contains(end.toLowerCase())) return null;
    }
    if (length == words.length) {
      final end = start + segment.length;
      if (_nameEnd.matchAsPrefix(text, end) == null) return null;
      // `No.` numbers something, and `RD$` starts an amount.
      final last = words.last.toLowerCase();
      if (length > 1 &&
          ((last == 'no' && after.startsWith('.')) ||
              ((last == 'rd' || last == 'us') && after.startsWith(r'$')) ||
              after.startsWith(':'))) {
        length--;
      } else if (after.startsWith(':')) {
        return null;
      }
    }
    return words.take(length).join(' ');
  }

  /// Whether the word at [i] is the first one past the name; [after] is what
  /// follows the last word.
  /// In a service payment, `CON` and `POR` open how it was paid.
  static bool _endsName(List<String> words, int i, String after, _Key key) {
    final word = words[i].toLowerCase();
    final next = i + 1 < words.length ? words[i + 1].toLowerCase() : null;
    if (word == 'a') return next == 'las';
    if (word == 'no') return next != null && _statusWords.contains(next);
    if (word == 'en') return next == 'proceso' || (key == _Key.en && words[i] == word);
    if (key == _Key.payment && (word == 'con' || word == 'por')) return true;
    if (!_endWords.contains(word)) return false;
    // Written with capitals, `CON`, `EL` and `POR` are often part of a name
    // (`COLMADO EL SOL`), so they need what proves they are not.
    if (words[i] == word) return true;
    if (key == _Key.en && _english.contains(word)) return false;
    return switch (word) {
      'con' => _afterCon.contains(next),
      'el' => next != null && _digit.hasMatch(next),
      'por' =>
        next == null
            ? after.startsWith(r'$')
            : _digit.hasMatch(next) ||
                  _amountWords.contains(next) ||
                  ((next == 'rd' || next == 'us') &&
                      i + 2 == words.length &&
                      after.startsWith(r'$')),
      _ => true,
    };
  }

  static bool _isName(String name, {required bool labelled}) {
    if (name.length > _maxLength || _isCurrencySign(name.toUpperCase())) return false;
    final words = name.split(' ');
    final first = words.first;
    if (_notNames.contains(first.toLowerCase())) return false;
    if (_connectors.contains(words.last)) return false;
    if (AlertAmount.currencyOf(first, baseCurrency: 'DOP') != null) return false;
    return labelled || words.every((w) => _connectors.contains(w) || !_startsLower(w));
  }

  static bool _startsLower(String word) => word[0] != word[0].toUpperCase();
}
