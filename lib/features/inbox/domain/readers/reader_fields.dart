import '../read_alert.dart';

/// Field finders shared by the alert readers.
abstract final class ReaderFields {
  static final _dmy = RegExp(r'\b(\d{1,2})/(\d{1,2})/(\d{4}|\d{2})\b');
  static final _iso = RegExp(r'\b(\d{4})-(\d{2})-(\d{2})\b');
  static final _dayMonth = RegExp(
    r'\b(\d{1,2})(?:\s{1,3}de\s{1,3}|[\s/-]{1,3})([a-z]{3,10})\.?'
    r'(?:[/-](\d{4}|\d{2})|,?\s{1,3}(?:(?:de|del)\s{1,3})?(\d{4}))\b(?![.,]\d)',
    caseSensitive: false,
  );
  static final _monthDay = RegExp(
    r'\b([a-z]{3,10})\.?\s{1,3}(\d{1,2}),?\s{1,3}(\d{4})\b(?![.,]\d)',
    caseSensitive: false,
  );
  static const _months = {
    'ene': 1, 'enero': 1, 'jan': 1, 'january': 1, //
    'feb': 2, 'febrero': 2, 'february': 2,
    'mar': 3, 'marzo': 3, 'march': 3,
    'abr': 4, 'abril': 4, 'apr': 4, 'april': 4,
    'may': 5, 'mayo': 5,
    'jun': 6, 'junio': 6, 'june': 6,
    'jul': 7, 'julio': 7, 'july': 7,
    'ago': 8, 'agosto': 8, 'aug': 8, 'august': 8,
    'sep': 9, 'sept': 9, 'septiembre': 9, 'setiembre': 9, 'september': 9,
    'oct': 10, 'octubre': 10, 'october': 10,
    'nov': 11, 'noviembre': 11, 'november': 11,
    'dic': 12, 'diciembre': 12, 'dec': 12, 'december': 12,
  };

  /// Each pattern captures the four digits of a card or account ending.
  static final _last4 = [
    RegExp(r'terminad[ao]\s{0,3}(?:en\s{0,3})?(\d{4})\b(?![.,/-]\d)', caseSensitive: false),
    RegExp(r'\bending\s{1,3}(?:in\s{1,3})?(\d{4})\b(?![.,/-]\d)', caseSensitive: false),
    // Masks: `**1234`, `...1234`, `…1234`, `x1234`. A space after an ellipsis
    // is just the next sentence.
    RegExp(r'(?:\*{2,8}\s?|\.{3}|…)(\d{4})\b(?![.,/-]\d)'),
    // One `*`: with another after the digits it is chat bold around an amount.
    RegExp(r'(?<!\*)\*\s?(\d{4})\b(?!\*|[.,/-]\d)'),
    RegExp(r'\b[xX](\d{4})\b(?![.,/-]\d)'),
    // Right after the word, unless it is a statement (`estado de cuenta`) or
    // the digits read as an amount or as the first group of a full number. A
    // currency sign or code followed by a number starts the next amount, so
    // it does not count; a currency word always belongs to the digits.
    RegExp(
      r'(?<!\bestados?\s{1,3}de\s{1,3})\b(?:cuenta|tarjeta)'
      r'(?:\s{1,3}(?:de\s{1,3}(?:ahorros?|cr[eé]dito|d[eé]bito|n[oó]mina)'
      r'|corriente))?'
      r'\s{1,3}(\d{4})(?!\d|[.,/-]\d|\s{1,3}\d{4})'
      // Digits followed by a mask are the start of a card number. A single
      // `·`, `•` or dash, or `--` before text, only separates them. A mask is
      // on the same line: a rule below the digits is not one.
      r'(?!(?:[^\S\r\n]|[/(–—-]){0,3}(?:\*{2}|[xX]{2}|#{2}|_{2}|[•·●]\s?[•·●]|…'
      r'|[–—-]{2,}\s?[–—\d-]|\.{2,4}\s?[.\d]|\d{1,3}[*xX#•●]))'
      r'(?!\s{0,3}(?:pesos?|d[oó]lar(?:es)?|euros?)\b)'
      r'(?!\s{0,3}(?:\$|RD\$|US\$|(?:DOP|USD|EUR)\b)(?!\s{0,3}\d))',
      caseSensitive: false,
    ),
  ];

  /// First real date of [text] as `YYYY-MM-DD` (ISO, `D/M/AAAA`, `D/M/AA` or
  /// a written Spanish or English month), or null.
  static String? dateOf(String text) {
    final iso = _iso.firstMatch(text);
    if (iso != null) {
      final d = _valid(
        int.parse(iso.group(1)!),
        int.parse(iso.group(2)!),
        int.parse(iso.group(3)!),
      );
      if (d != null) return d;
    }
    final m = _dmy.firstMatch(text);
    if (m != null) {
      final d = _valid(_year(m.group(3)!), int.parse(m.group(2)!), int.parse(m.group(1)!));
      if (d != null) return d;
    }
    return _writtenDateOf(text);
  }

  static String? _writtenDateOf(String text) {
    for (final m in _dayMonth.allMatches(text)) {
      final month = _months[m.group(2)!.toLowerCase()];
      if (month == null) continue;
      final year = _year(m.group(3) ?? m.group(4)!);
      final d = _valid(year, month, int.parse(m.group(1)!));
      if (d != null) return d;
    }
    for (final m in _monthDay.allMatches(text)) {
      final month = _months[m.group(1)!.toLowerCase()];
      if (month == null) continue;
      final d = _valid(_year(m.group(3)!), month, int.parse(m.group(2)!));
      if (d != null) return d;
    }
    return null;
  }

  static int _year(String digits) {
    final year = int.parse(digits);
    return digits.length == 2 ? year + 2000 : year;
  }

  static String? _valid(int y, int m, int d) {
    if (m < 1 || m > 12 || d < 1 || d > 31 || y < 2000 || y > 2100) return null;
    final date = DateTime.utc(y, m, d);
    if (date.month != m || date.day != d) return null;
    return '${y.toString().padLeft(4, '0')}-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
  }

  /// The only card or account ending named in [text], or null when there is
  /// none or there are two different ones: a wrong one picks a wrong account.
  static String? last4Of(String text) {
    final found = _endings(text);
    return found.length == 1 ? found.single : null;
  }

  /// Whether [text] names two or more different endings.
  static bool hasMixedLast4(String text) => _endings(text).length > 1;

  static Set<String> _endings(String text) => {
    for (final p in _last4)
      for (final m in p.allMatches(text)) m.group(1)!,
  };

  /// What someone receives or sends: a transfer or an amount.
  static const _sum =
      r'(?:una?\s{1,3}(?:nueva\s{1,3})?transferencia|(?:rd\s?\$|us\s?\$|\$|dop|usd|eur)\s{0,3}\d|\d)';

  /// A transfer that came in. Who receives has to be the reader of the alert:
  /// `Juan ha recibido…` and `Se le envió … a Juan` are money that went out.
  static final _received = [
    RegExp(
      r'transferencia(?:\s{1,3}(?:ach|lbtr|swift|digital|bancaria|interbancaria|internacional'
      r'|electr[oó]nica|inmediata|instant[aá]nea))?\s{1,3}recibida'
      r'(?!\s{1,3}(?:por|en)\s{1,3}(?:el|la|su|tu)\s{1,3}(?:beneficiari|destinatari|banco))',
    ),
    RegExp(
      r'(?:^|[.:;,!?\n]\s{0,3}|(?<!\p{L})(?:usted|ud|que)\s{1,3})(?:ha\s{1,3}recibido|recibi[oó])\s{1,3}'
      '$_sum',
      unicode: true,
    ),
    RegExp(
      r'(?<!\p{L})(?<!(?<!\p{L})(?:se|no)\s{1,3})te\s{1,3}'
      '$_gave$_sum',
      unicode: true,
    ),
    // `le` may also be a third person, so it needs a name before it and no
    // other receiver after it.
    RegExp(
      r'(?<=\p{L}\s{1,3})(?<!(?<!\p{L})(?:se|no|usted|ud|que)\s{1,3})le\s{1,3}'
      '$_gave$_sum'
      r'(?!.{0,60}\sa\s{1,3}(?!(?:su|tu)\s))',
      unicode: true,
    ),
    RegExp(r'transferencia(?:\s{1,3}[^\s]{1,30}){0,6}?\s{1,3}a\s{1,3}(?:su|tu)\s{1,3}favor'),
    RegExp(
      r'(?:acredit|abon|deposit)[oó]\s{1,3}una\s{1,3}transferencia.{0,60}?\s(?:a|en)\s{1,3}(?:su|tu)\s{1,3}cuenta',
    ),
    RegExp(
      r'transferencia.{0,60}?(?:acreditada|abonada|depositada)\s{1,3}(?:a|en)\s{1,3}(?:su|tu)\s{1,3}cuenta',
    ),
  ];
  static const _gave =
      r'(?:ha\s{1,3}(?:enviado|transferido|depositado)|envi[oó]|transfiri[oó]|deposit[oó])\s{1,3}';

  /// The alert says that its reader sent the money.
  static final _sent = RegExp(
    r'transferencia(?:\s{1,3}\p{L}{1,20})?\s{1,3}enviada|(?<!\p{L})(?:enviaste|transferiste)(?!\p{L})'
    r'|(?<!\p{L})has\s{1,3}(?:enviado|transferido)|(?<!\p{L})(?:usted|ud\.?)\s{1,3}(?:le\s{1,3})?'
    r'(?:ha\s{1,3})?(?:envi|transf)',
    unicode: true,
  );

  static bool _isReceived(String lower) =>
      !_sent.hasMatch(lower) && _received.any((p) => p.hasMatch(lower));

  /// Kind by keywords in lower-cased [lower]; null when none is found.
  static AlertKind? kindOf(String lower) {
    if (lower.contains('declinad') ||
        lower.contains('rechazad') ||
        lower.contains('denegad') ||
        lower.contains('no aprobad') ||
        lower.contains('no fue aprobad')) {
      return AlertKind.declined;
    }
    // «Compra … retiro en tienda» is a purchase to pick up, not cash.
    final pickup = lower.contains('compra') && lower.contains('retiro en tienda');
    if (lower.contains('retiro') && !pickup) return AlertKind.withdrawal;
    if (lower.contains('depósito') ||
        lower.contains('deposito') ||
        lower.contains('crédito a su') ||
        lower.contains('credito a su') ||
        lower.contains('crédito por') ||
        lower.contains('credito por') ||
        lower.contains('nómina') ||
        lower.contains('nomina') ||
        lower.contains('has recibido') ||
        lower.contains('recibiste') ||
        _isReceived(lower)) {
      return AlertKind.income;
    }
    if (lower.contains('consumo') ||
        lower.contains('compra') ||
        lower.contains('pago') ||
        lower.contains('cargo') ||
        lower.contains('débito') ||
        lower.contains('debito')) {
      return AlertKind.expense;
    }
    return null;
  }
}
