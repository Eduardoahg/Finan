import '../alert_amount.dart';
import '../read_alert.dart';
import 'reader_fields.dart';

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

  /// After `en`, whole names that say where, not in which shop. Written
  /// without accents, as [_plain] leaves them.
  static const _places = {
    // Provinces and towns.
    'azua', 'bahoruco', 'bani', 'barahona', 'bavaro', 'bayahibe', 'bella vista', 'boca chica', //
    'bonao', 'cabarete', 'cap cana', 'constanza', 'cotui', 'dajabon',
    'distrito nacional', 'duarte', 'el seibo', 'elias piña', 'espaillat',
    'haina', 'hato mayor', 'hermanas mirabal', 'higuey', 'independencia',
    'jarabacoa', 'juan dolio', 'la altagracia', 'la romana', 'la vega',
    'las terrenas', 'los alcarrizos', 'mao', 'maria trinidad sanchez', 'moca',
    'monseñor nouel', 'monte cristi', 'monte plata', 'montecristi', 'naco', 'nagua',
    'pedernales', 'peravia', 'piantini', 'puerto plata', 'punta cana', 'samana',
    'san cristobal', 'san francisco de macoris', 'san jose de ocoa',
    'san juan', 'san juan de la maguana', 'san pedro de macoris',
    'sanchez ramirez', 'santiago', 'santiago de los caballeros',
    'santiago rodriguez', 'santo domingo', 'santo domingo este',
    'santo domingo norte', 'santo domingo oeste', 'sosua', 'valverde',
    'villa mella',
    // Abroad.
    'alemania', 'argentina', 'brasil', 'canada', 'chile', 'china', 'colombia',
    'el exterior', 'españa', 'estados unidos', 'europa', 'florida', 'francia',
    'haiti',
    'italia',
    'los angeles',
    'madrid',
    'mexico',
    'miami',
    'miami beach',
    'new jersey',
    'new york',
    'nueva york', 'orlando', 'panama', 'peru', 'puerto rico',
    'republica dominicana', 'united states', 'usa', 'venezuela',
  };

  /// What may follow a place: `Santiago RD`, `Santo Domingo D.N.`.
  static final _placeSuffix = RegExp(
    r'(?: (?:rd|r|do|dom|d|dn|sd|rep|republica dominicana|fl|ny|pr|us|usa)){1,4}$',
  );

  /// After `en`, words that open a bank, a card, a channel, a currency or a
  /// date. Written without accents.
  static const _notShops = {
    'ademi',
    'adopem',
    'agencia',
    'ahorro',
    'ahorros',
    'alaver',
    'apap',
    'asociacion',
    'bancamerica',
    'banco', //
    'caja', 'comercios', 'establecimiento', 'establecimientos', 'estafeta', 'portal',
    'transito', 'web', 'banesco', 'banreservas', 'bhd', 'caso', 'citibank', 'cooperativa',
    'dolares', 'euros', 'lafise', 'mastercard', 'nuestra', 'nuestras',
    'nuestro', 'nuestros', 'oficina', 'pesos', 'popular', 'proceso',
    'promerica', 'qik', 'scotiabank', 'subagente', 'sucursal', 'tiempo',
    'ventanilla', 'vimenca', 'visa',
    'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto',
    'septiembre', 'octubre', 'noviembre', 'diciembre',
  };

  /// A capitalized name after `en` needs one of these words or an amount
  /// before it in its sentence: `Síguenos en Instagram` is not a purchase.
  static final _purchase = RegExp(
    r'(?<!\p{L})(?:compra|consumo|pago|transacci[oó]n|us[oó]|usaste|pagaste|usad[ao]|utiliz[oó]|utilizad[ao]|cargo)(?!\p{L})|\$\s?\d',
    caseSensitive: false,
    unicode: true,
  );

  /// Footers that also name a purchase: `Gane 10% por cada compra en…`.
  static final _footer = RegExp(
    r's[ií]gue|descarg|pague|visit|aprovech|(?<!\p{L})(?:gan[ae]|cada|pued[ae]s?)(?!\p{L})',
    caseSensitive: false,
    unicode: true,
  );
  static final _sentenceEnd = RegExp(r'\n|[.!?]\s{1,3}(?=\p{Lu})', unicode: true);

  /// Lower-case words a capitalized name may carry, but not end with.
  static const _connectors = {'and', 'de', 'del', 'la', 'las', 'los', 'of', 'y'};

  /// `en colmado la esquina`: without capitals, only a kind of shop followed
  /// by its name is taken.
  static final _enShop = RegExp(
    r'\ben[ \t]{1,3}(?=((?:colmado|farmacia|supermercado|minimarket|ferreter[ií]a|panader[ií]a'
    r'|reposter[ií]a|restaurante|cafeter[ií]a|pizzer[ií]a|helader[ií]a|pica[ ]pollo|tienda'
    r'|estaci[oó]n|bomba|gasolinera|librer[ií]a|papeler[ií]a|zapater[ií]a|muebler[ií]a'
    r'|joyer[ií]a|[oó]ptica|cl[ií]nica|laboratorio|barber[ií]a|sal[oó]n|lavander[ií]a'
    r'|gimnasio|hotel|veterinaria|carnicer[ií]a|repuestos)[ ]'
    '$_segment)',
    unicode: true,
  );

  /// In lower case nothing tells a name from the rest of the sentence, so a
  /// phrase with one of these words is not taken at all.
  static const _notInName = {
    'a', 'afiliada', 'afiliado', 'al', 'cada', 'cercana', 'cercano', 'cualquier', 'cuando', //
    'donde', 'en', 'es', 'esta', 'este', 'favorita', 'favorito', 'física', 'fisica', 'fue',
    'ha', 'hoy', 'local', 'mas', 'más', 'mediante', 'mi', 'no', 'o', 'online', 'para',
    'participante', 'pero', 'preferida', 'preferido', 'que', 'se', 'si', 'sin', 'su', 'sus',
    'tu', 'tus', 'u', 'usando', 'virtual', 'ya', 'y',
  };

  static const _maxShopWords = 6;

  static String? _afterEnShop(String text) {
    switch (ReaderFields.kindOf(text.toLowerCase())) {
      case AlertKind.income || AlertKind.withdrawal:
        return null;
      default:
    }
    for (final m in _enShop.allMatches(text)) {
      final name = _shopIn(text, m.end, m.group(1)!);
      if (name != null && _followsPurchase(text, m.start)) return name;
    }
    return null;
  }

  static String? _shopIn(String text, int start, String segment) {
    final words = segment.split(' ').where((w) => w.isNotEmpty).toList();
    final kind = words.first == 'pica' ? 2 : 1;
    var length = kind;
    while (length < words.length && !_endsShop(words, length)) {
      length++;
    }
    if (length == words.length) {
      final end = start + segment.length;
      if (_nameEnd.matchAsPrefix(text, end) == null) return null;
      // `en farmacia demo RD$300`: the `RD` belongs to the amount.
      if (_isCurrencySign(words.last.toUpperCase())) length--;
    }
    if (length <= kind || length > _maxShopWords) return null;
    final name = words.take(length).toList();
    if (name.skip(kind).any(_notInName.contains) || _connectors.contains(name.last)) return null;
    // `en tienda santiago` says where.
    if (_places.contains(_plain(name.skip(kind).join(' ')))) return null;
    final joined = name.join(' ');
    return joined.length > _maxLength ? null : joined;
  }

  /// `el` is part of the name (`colmado el sol`) unless a date follows.
  static bool _endsShop(List<String> words, int i) {
    final word = words[i].toLowerCase();
    if (word == 'el') return i + 1 < words.length && _digit.hasMatch(words[i + 1]);
    return _endWords.contains(word);
  }

  static String? find(String text) =>
      _after(_label, text, _Key.label) ??
      _afterEn(text) ??
      _after(_at, text, _Key.at) ??
      _after(_payment, text, _Key.payment) ??
      _afterEnCapitalized(text) ??
      _afterEnShop(text);

  /// Money that comes in or goes out in cash names a teller or a branch.
  static String? _afterEnCapitalized(String text) =>
      switch (ReaderFields.kindOf(text.toLowerCase())) {
        AlertKind.income || AlertKind.withdrawal => null,
        _ => _after(_enCapitalized, text, _Key.en),
      };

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
      if (key == _Key.en && (!_isShop(name) || !_followsPurchase(text, m.start))) continue;
      return name;
    }
    return null;
  }

  static bool _isShop(String name) {
    // `St. Demo Shop` is cut at its period.
    if (name.length < 3) return false;
    final plain = _plain(name);
    return !_places.contains(plain.replaceFirst(_placeSuffix, '')) &&
        !_notShops.contains(plain.split(' ').first);
  }

  static bool _followsPurchase(String text, int key) {
    final sentence = text.substring(key < 200 ? 0 : key - 200, key).split(_sentenceEnd).last;
    return _purchase.hasMatch(sentence) && !_footer.hasMatch(sentence);
  }

  /// Lower case without accents; `ñ` stays.
  static String _plain(String name) => name
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll(RegExp('[úü]'), 'u');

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
