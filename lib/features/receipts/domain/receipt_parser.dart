import '../../../core/money/currency.dart';
import '../../inbox/domain/alert_amount.dart';
import 'receipt_data.dart';

/// Finds the total, the date and the merchant in the rows of a receipt.
///
/// The text comes from a photo, so it is untrusted and often wrong: whatever
/// is not certain is left out instead of guessed.
abstract final class ReceiptParser {
  static const int _maxRows = 400;
  static const int _maxRowChars = 200;
  static const int _maxMerchantChars = 80;

  /// How many rows from the top may hold the name of the merchant.
  static const int _headerRows = 6;

  /// [rows] from top to bottom. A total without a currency, or with a bare
  /// `$`, is in [baseCurrency]. Dates after [today] are ignored.
  static ReceiptData parse(
    List<String> rows, {
    required Currency accountCurrency,
    required String baseCurrency,
    required DateTime today,
  }) {
    final read = [
      for (final row in rows.take(_maxRows))
        _clean(row.length > _maxRowChars ? row.substring(0, _maxRowChars) : row),
    ];
    final folded = [for (final row in read) _fold(row)];
    final total = _totalOf(folded, accountCurrency, baseCurrency);
    return ReceiptData(
      amountMinor: total?.currencyCode == accountCurrency.code ? total?.minor : null,
      otherCurrencyCode: total?.currencyCode == accountCurrency.code ? null : total?.currencyCode,
      occurredOn: _dateOf(folded, today),
      merchant: _merchantOf(read, folded),
    );
  }

  static String _clean(String row) => row.replaceAll(RegExp(r'[\x00-\x1f\s]+'), ' ').trim();

  /// Lower case without accents; every character keeps its place.
  static String _fold(String row) {
    const from = 'áàäéèëíìïóòöúùüñ';
    const to = 'aaaeeeiiiooouuun';
    final out = StringBuffer();
    for (final c in row.toLowerCase().split('')) {
      final i = from.indexOf(c);
      out.write(i < 0 ? c : to[i]);
    }
    return out.toString();
  }

  // --- Total -------------------------------------------------------------

  static final _taxIncluded = RegExp(
    r'(?:con )?(?:itbis|impuestos?) incl\w*|incl\w* (?:el )?(?:itbis|impuestos?)|con itbis',
  );
  static final _notTotal = RegExp(
    // With the usual reading mistakes: a subtotal or a tax taken for the total
    // is worse than no total.
    r'\b[s5]u[b8] ?[-.:]? ?t[o0]ta[l1i|]|[i1l|]t[b8][i1l|][s5]|\bdc?to\b|impuesto|\btax|\biva\b|descuento|\bdesc\b|ahorr|exent|gravad|'
    r'propina|\bley\b|servicio|efectivo|cambio|devuelt|recibid|pagad|articul|\bitems?\b|'
    r'cantidad|\bcant\b|precio|unidades|puntos|descripcion|anterior',
  );
  static final _total = RegExp(r'\bt[o0]ta[l1i|](?!\w)');
  static final _finalTotal = RegExp(
    r'\btotal (?:general|final|neto|a pagar)\b|\bgran total\b|'
    r'\b(?:monto|importe|valor|neto|balance)(?: total)? a pagar\b|'
    r'\b(?:importe|monto) total\b|\b(?:amount|balance|total) due\b',
  );

  /// Currency marks, with the code of the account ([accountCode]) among them.
  static RegExp _marks(String accountCode) => RegExp(
    r'\brd ?\$|\brds(?![a-z])|\bus ?\$|€|\$|'
    '\\b(?:dop|usd|eur|${accountCode.toLowerCase()})(?![a-z])',
  );

  static _Money? _totalOf(List<String> rows, Currency account, String baseCurrency) {
    final marks = _marks(account.code);
    final plain = <_Money>[];
    final last = <_Money?>[];
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i].replaceAll(_taxIncluded, ' ');
      final isFinal = _finalTotal.hasMatch(row);
      if (!isFinal && !_total.hasMatch(row) || _notTotal.hasMatch(row)) continue;
      var money = _moneyIn(row, marks, baseCurrency);
      // A label alone: its amount may be right below, alone too.
      if (money == null && !row.contains(RegExp(r'\d')) && i + 1 < rows.length) {
        final below = rows[i + 1];
        if (!below.replaceAll(marks, '').contains(RegExp('[a-z]'))) {
          money = _moneyIn(below, marks, _currencyIn(row, marks, baseCurrency) ?? baseCurrency);
        }
      }
      if (isFinal) {
        last.add(money);
      } else if (money != null) {
        plain.add(money);
      }
    }
    // An unreadable final total is a doubt: the plain one may lack the tip.
    if (last.contains(null)) return null;
    final found = last.isEmpty ? plain : last.nonNulls.toList();
    final mine = found.where((m) => m.currencyCode == account.code).toSet();
    final candidates = mine.isEmpty ? found.toSet() : mine;
    if (candidates.length == 1) return candidates.single;
    return null;
  }

  static String? _currencyIn(String row, RegExp marks, String baseCurrency) {
    final token = marks.firstMatch(row)?.group(0);
    if (token == null) return null;
    if (token == 'rds') return 'DOP';
    if (token == '€') return 'EUR';
    return AlertAmount.currencyOf(token, baseCurrency: baseCurrency);
  }

  /// `1 ,250.00`: readers often put a space before the separator.
  static final _straySpace = RegExp(r'(?<=\d) (?=[.,] ?(?:\d|oo))');

  /// `1,250.oo`: round cents read as letters. Only there; a letter anywhere
  /// else in an amount is a doubt.
  static final _roundCents = RegExp(r'(?<=\d[.,] ?)oo(?![a-z0-9])');

  /// The rightmost amount of [row], or null when it is missing or doubtful.
  static _Money? _moneyIn(String row, RegExp marks, String baseCurrency) {
    final explicit = _currencyIn(row, marks, baseCurrency);
    final currency = Currency.tryParse(explicit ?? baseCurrency);
    if (currency == null) return null;
    final text = row
        .replaceAll(marks, ' ')
        .replaceAll(RegExp(r'[._·]{2,}'), ' ')
        .replaceAll(RegExp(' +'), ' ')
        .replaceAll(_straySpace, '')
        .replaceAll(_roundCents, '00')
        .trimRight();
    // A round amount without cents needs its currency next to it: alone it
    // could be a count or a reference.
    final amounts = _amounts(currency.exponent, round: explicit != null).allMatches(text);
    if (amounts.isEmpty) return null;
    final match = amounts.last;
    final before = text.substring(0, match.start).trimRight();
    final after = text.substring(match.end);
    // Digits right before it must be another amount, not its own thousands.
    final previousEnd = amounts.length > 1 ? amounts.elementAt(amounts.length - 2).end : null;
    final isWhole = previousEnd == before.length || !before.contains(RegExp(r'\d$'));
    // A minus on either side is a refund or a discount.
    if (!isWhole || before.endsWith('-') || after.startsWith('-')) return null;
    if (after.contains(RegExp('[0-9%@]'))) return null;
    final minor = AlertAmount.parse(match.group(0)!, currency);
    return minor == null ? null : _Money(minor, currency.code);
  }

  /// Amounts with all their cents and nothing stuck to them.
  static RegExp _amounts(int exponent, {required bool round}) {
    final cents = exponent == 0 ? '' : '[.,] ?\\d{$exponent}';
    const grouped = r'\d{1,3}(?:[.,] ?\d{3}){1,5}';
    final forms = [
      '$grouped$cents',
      '\\d{1,15}$cents',
      if (round && exponent > 0) ...[grouped, r'\d{1,15}'],
    ].join('|');
    return RegExp('(?<![\\w.,@-])(?:$forms)(?![\\w.,@]| ?%)');
  }

  // --- Date --------------------------------------------------------------

  static final _notPurchaseDate = RegExp(r'venc|valid|expira|hasta|resol|autoriz');
  static final _numeric = RegExp(
    r'(?<![\d/.-])(\d{1,2})([/.-])(\d{1,2})\2(\d{4}|\d{2})(?![\d]|[/.-]\d)',
  );
  static final _iso = RegExp(r'(?<![\d/.-])(20\d{2})[-/.](\d{1,2})[-/.](\d{1,2})(?!\d)');
  static final _named = RegExp(
    r'(?<!\d)(\d{1,2})(?: de |[ /.-])(ene|jan|feb|mar|abr|apr|may|jun|jul|ago|aug|sep|set|oct|nov|dic|dec)'
    r'[a-z]{0,8}\.?(?: del? |[ /.,-]{1,2})(\d{4}|\d{2})(?!\d)',
  );
  static const _months = {
    'ene': 1, 'jan': 1, 'feb': 2, 'mar': 3, 'abr': 4, 'apr': 4, 'may': 5, 'jun': 6, //
    'jul': 7, 'ago': 8, 'aug': 8, 'sep': 9, 'set': 9, 'oct': 10, 'nov': 11, 'dic': 12, 'dec': 12,
  };

  static String? _dateOf(List<String> rows, DateTime today) {
    String? unlabelled;
    for (final row in rows) {
      final cut = row.indexOf(_notPurchaseDate);
      final text = cut < 0 ? row : row.substring(0, cut);
      final date = _dateIn(text, today);
      if (date == null) continue;
      if (text.contains('fecha') || text.contains(RegExp(r'\bdate\b'))) return date;
      unlabelled ??= date;
    }
    return unlabelled;
  }

  static String? _dateIn(String text, DateTime today) {
    for (final m in _iso.allMatches(text)) {
      final d = _valid(m.group(1)!, int.parse(m.group(2)!), int.parse(m.group(3)!), today);
      if (d != null) return d;
    }
    for (final m in _numeric.allMatches(text)) {
      // `1.12.26` looks more like a number than like a date.
      if (m.group(2) == '.' && m.group(4)!.length == 2) continue;
      final a = int.parse(m.group(1)!);
      final b = int.parse(m.group(3)!);
      // Day first, as in the country; month first only when it can't be.
      final d =
          _valid(m.group(4)!, b, a, today) ?? (b > 12 ? _valid(m.group(4)!, a, b, today) : null);
      if (d != null) return d;
    }
    for (final m in _named.allMatches(text)) {
      final d = _valid(m.group(3)!, _months[m.group(2)]!, int.parse(m.group(1)!), today);
      if (d != null) return d;
    }
    return null;
  }

  static String? _valid(String yearText, int month, int day, DateTime today) {
    var year = int.parse(yearText);
    if (year < 100) year += 2000;
    if (year < 2000 || month < 1 || month > 12 || day < 1) return null;
    final date = DateTime.utc(year, month, day);
    if (date.month != month || date.day != day) return null;
    if (date.isAfter(DateTime.utc(today.year, today.month, today.day))) return null;
    return '$year-${'$month'.padLeft(2, '0')}-${'$day'.padLeft(2, '0')}';
  }

  // --- Merchant ----------------------------------------------------------

  static final _notMerchant = RegExp(
    r'\brnc\b|\bncf\b|\be-?cf\b|\btel\b|telefono|\bfax\b|\bfecha\b|\bhora\b|factura|comprobante|'
    r'consumidor|credito fiscal|bienvenid|gracias|direccion|\bave?\b|avenida|\bcalle\b|\bc/|www|'
    r'http|@|\.com\b|\bcaja\b|cajer|sucursal|\bticket\b|\brecibo\b|\bcliente\b|descripcion|'
    r'\btotal\b|^(?:original|copia)$',
  );
  static final _price = RegExp(r'\d[.,]\d{2}(?!\d)');

  static String? _merchantOf(List<String> rows, List<String> folded) {
    for (var i = 0; i < rows.length && i < _headerRows; i++) {
      final row = folded[i];
      if (_numeric.hasMatch(row) || _iso.hasMatch(row) || _price.hasMatch(row)) return null;
      if (_notMerchant.hasMatch(row)) continue;
      final letters = RegExp('[a-z]').allMatches(row).length;
      if (letters < 3 || letters * 2 < row.replaceAll(' ', '').length) continue;
      final name = _readable(rows[i]);
      return name.length > _maxMerchantChars
          ? name.substring(0, _maxMerchantChars).trimRight()
          : name;
    }
    return null;
  }

  /// `LA SIRENA SRL` becomes `La Sirena SRL`; mixed case stays as it is.
  static String _readable(String name) {
    if (name != name.toUpperCase()) return name;
    const keep = {'SRL', 'SA', 'EIRL', 'SAS', 'S.R.L.', 'S.A.'};
    return name
        .split(' ')
        .map((w) => w.length < 2 || keep.contains(w) ? w : w[0] + w.substring(1).toLowerCase())
        .join(' ');
  }
}

/// An amount in minor units with its currency; equal by value.
class _Money {
  const _Money(this.minor, this.currencyCode);

  final int minor;
  final String currencyCode;

  @override
  bool operator ==(Object other) =>
      other is _Money && other.minor == minor && other.currencyCode == currencyCode;

  @override
  int get hashCode => Object.hash(minor, currencyCode);
}
