import 'currency.dart';
import 'money.dart';

/// How the sign of an amount is rendered.
enum SignDisplay {
  /// `-` only for negative amounts.
  auto,

  /// `+` for positive, `−` for negative.
  always,

  /// Never show a sign (the caller conveys direction by other means).
  never,
}

/// Formats integer minor units for display. Never uses `double`.
final class MoneyFormatter {
  const MoneyFormatter({this.groupSeparator = ',', this.decimalSeparator = '.'});

  final String groupSeparator;
  final String decimalSeparator;

  static const String minusSign = '−';

  String format(Money money, {bool showSymbol = true, SignDisplay sign = SignDisplay.auto}) =>
      formatMinor(money.minor, money.currency, showSymbol: showSymbol, sign: sign);

  String formatMinor(
    int minor,
    Currency currency, {
    bool showSymbol = true,
    SignDisplay sign = SignDisplay.auto,
  }) {
    final number = formatNumber(minor.abs(), currency.exponent);
    final body = showSymbol ? '${currency.symbol} $number' : number;
    final prefix = switch (sign) {
      SignDisplay.never => '',
      SignDisplay.auto => minor < 0 ? minusSign : '',
      SignDisplay.always => minor < 0 ? minusSign : (minor > 0 ? '+' : ''),
    };
    return '$prefix$body';
  }

  /// Formats a non-negative scaled integer with [scale] decimals, e.g.
  /// `formatNumber(123456, 2)` → `1,234.56`.
  String formatNumber(int value, int scale) {
    if (value < 0) throw ArgumentError.value(value, 'value', 'Must be >= 0');
    final digits = value.toString().padLeft(scale + 1, '0');
    final integerDigits = digits.substring(0, digits.length - scale);
    final fraction = digits.substring(digits.length - scale);
    final grouped = _group(integerDigits);
    return scale == 0 ? grouped : '$grouped$decimalSeparator$fraction';
  }

  /// Plain editable text for a form field (no symbol, no grouping).
  String toEditableText(int minor, Currency currency) {
    final digits = minor.abs().toString().padLeft(currency.exponent + 1, '0');
    final integerDigits = digits.substring(0, digits.length - currency.exponent);
    final fraction = digits.substring(digits.length - currency.exponent);
    final sign = minor < 0 ? '-' : '';
    return currency.exponent == 0
        ? '$sign$integerDigits'
        : '$sign$integerDigits$decimalSeparator$fraction';
  }

  String _group(String digits) {
    final buffer = StringBuffer();
    final firstGroup = digits.length % 3 == 0 ? 3 : digits.length % 3;
    buffer.write(digits.substring(0, firstGroup));
    for (var i = firstGroup; i < digits.length; i += 3) {
      buffer
        ..write(groupSeparator)
        ..write(digits.substring(i, i + 3));
    }
    return buffer.toString();
  }
}

/// Short axis labels from minor units without `double`: 1,250,000.00 → "1.3M",
/// 35,400.00 → "35k", 950.00 → "950". Rounds half up on the shown digit.
String compactAmount(int minor, int exponent) {
  var factor = 1;
  for (var i = 0; i < exponent; i++) {
    factor *= 10;
  }
  final negative = minor < 0;
  final major = (minor.abs() + factor ~/ 2) ~/ factor;
  String scaled(int value, int unit, String suffix) {
    final tenths = (value * 10 + unit ~/ 2) ~/ unit;
    final whole = tenths ~/ 10;
    final decimal = tenths % 10;
    return (whole >= 10 || decimal == 0)
        ? '${(value + unit ~/ 2) ~/ unit}$suffix'
        : '$whole.$decimal$suffix';
  }

  final text = major >= 1000000
      ? scaled(major, 1000000, 'M')
      : major >= 1000
      ? scaled(major, 1000, 'k')
      : '$major';
  return negative ? '${MoneyFormatter.minusSign}$text' : text;
}
