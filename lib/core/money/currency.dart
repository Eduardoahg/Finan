/// ISO-4217 currency metadata.
///
/// [exponent] is the number of digits of the minor unit (DOP = 2, JPY = 0,
/// KWD = 3). Never assume 2: always read it from here.
final class Currency {
  const Currency._(this.code, this.exponent, this.symbol, this.name);

  final String code;
  final int exponent;
  final String symbol;
  final String name;

  /// 10^exponent, i.e. how many minor units make one major unit.
  int get minorPerMajor {
    var factor = 1;
    for (var i = 0; i < exponent; i++) {
      factor *= 10;
    }
    return factor;
  }

  static const dop = Currency._('DOP', 2, r'RD$', 'Peso dominicano');
  static const usd = Currency._('USD', 2, r'US$', 'Dólar estadounidense');
  static const eur = Currency._('EUR', 2, '€', 'Euro');
  static const gbp = Currency._('GBP', 2, '£', 'Libra esterlina');
  static const cad = Currency._('CAD', 2, r'CA$', 'Dólar canadiense');
  static const mxn = Currency._('MXN', 2, r'MX$', 'Peso mexicano');
  static const cop = Currency._('COP', 2, r'COL$', 'Peso colombiano');
  static const ars = Currency._('ARS', 2, r'AR$', 'Peso argentino');
  static const brl = Currency._('BRL', 2, r'R$', 'Real brasileño');
  static const pen = Currency._('PEN', 2, 'S/', 'Sol peruano');
  static const clp = Currency._('CLP', 0, r'CLP$', 'Peso chileno');
  static const chf = Currency._('CHF', 2, 'CHF', 'Franco suizo');
  static const jpy = Currency._('JPY', 0, '¥', 'Yen japonés');
  static const htg = Currency._('HTG', 2, 'G', 'Gourde haitiano');
  static const kwd = Currency._('KWD', 3, 'KD', 'Dinar kuwaití');

  static const List<Currency> all = [
    dop, usd, eur, gbp, cad, mxn, cop, ars, brl, pen, clp, chf, jpy, htg, kwd, //
  ];

  static final Map<String, Currency> _byCode = {for (final c in all) c.code: c};

  /// Returns the currency for [code], or null when unsupported.
  static Currency? tryParse(String code) => _byCode[code.toUpperCase()];

  /// Returns the currency for [code]. Throws [ArgumentError] when unsupported;
  /// only use with codes that were already validated (e.g. read from the DB).
  static Currency of(String code) {
    final currency = tryParse(code);
    if (currency == null) {
      throw ArgumentError.value(code, 'code', 'Unsupported currency');
    }
    return currency;
  }

  static bool isSupported(String code) => _byCode.containsKey(code);

  @override
  bool operator ==(Object other) => other is Currency && other.code == code;

  @override
  int get hashCode => code.hashCode;

  @override
  String toString() => code;
}
