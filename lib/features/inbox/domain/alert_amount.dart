import '../../../core/money/currency.dart';
import '../../../core/money/decimal_parser.dart';

/// Reads the amount and currency of a bank alert without going through
/// `double`.
abstract final class AlertAmount {
  /// [numberText] in minor units of [currency], or null when it is not a
  /// positive amount in range.
  ///
  /// The last `.` or `,` is the decimal separator only when exactly
  /// `currency.exponent` digits follow it; otherwise every separator groups
  /// thousands (`1,234` in DOP is 1 234.00, `1.250` in KWD is 1.250).
  static int? parse(String numberText, Currency currency) {
    final text = numberText.replaceAll(RegExp(r'\s'), '');
    final lastSep = text.lastIndexOf(RegExp('[.,]'));
    final sep = lastSep < 0 ? null : text[lastSep];
    final digitsAfter = lastSep < 0 ? 0 : text.length - lastSep - 1;
    final decimalSep = (sep != null && currency.exponent > 0 && digitsAfter == currency.exponent)
        ? sep
        : (sep == ',' ? '.' : ',');
    final result = DecimalParser.parseScaled(text, currency.exponent, decimalSeparator: decimalSep);
    final value = result.value;
    return (result.isOk && value != null && value > 0) ? value : null;
  }

  /// ISO code for a currency token of an alert (`RD$`, `US$`, `DOP`,
  /// `Peso dominicano`…). A bare `$` is [baseCurrency]. Null when unknown.
  static String? currencyOf(String token, {required String baseCurrency}) {
    final t = token.toLowerCase().replaceAll(RegExp(r'\s'), '');
    switch (t) {
      case r'$':
        return baseCurrency;
      case r'rd$':
      case 'rd':
      case 'peso':
      case 'pesos':
      case 'pesodominicano':
      case 'pesosdominicanos':
        return 'DOP';
      case r'us$':
      case 'dólar':
      case 'dolar':
      case 'dólares':
      case 'dolares':
        return 'USD';
    }
    if (t.length != 3) return null;
    return Currency.tryParse(t)?.code;
  }
}
