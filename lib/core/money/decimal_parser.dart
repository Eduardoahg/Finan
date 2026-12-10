import 'currency.dart';
import 'money.dart';

/// Why a decimal text could not be parsed.
enum DecimalParseError { empty, invalidCharacters, tooManyDecimals, outOfRange, negativeNotAllowed }

/// Result of parsing a decimal text into a scaled integer.
final class DecimalParseResult {
  const DecimalParseResult.ok(int this.value) : error = null;
  const DecimalParseResult.error(DecimalParseError this.error) : value = null;

  final int? value;
  final DecimalParseError? error;

  bool get isOk => error == null;

  String? get message => switch (error) {
    null => null,
    DecimalParseError.empty => 'Ingresa un monto',
    DecimalParseError.invalidCharacters => 'Formato de número no válido',
    DecimalParseError.tooManyDecimals => 'Demasiados decimales',
    DecimalParseError.outOfRange => 'Monto fuera de rango',
    DecimalParseError.negativeNotAllowed => 'No se permiten montos negativos',
  };
}

/// Parses human-typed decimal text into an integer scaled by 10^[scale],
/// without ever going through `double`.
///
/// Accepted: optional leading `-`, digits, group separators and one decimal
/// separator. When both `.` and `,` appear, the last one is the decimal
/// separator. When only one kind appears more than once, it is a group
/// separator. A single separator followed by exactly three digits is
/// ambiguous and resolved with [decimalSeparator].
abstract final class DecimalParser {
  static DecimalParseResult parseScaled(
    String input,
    int scale, {
    String decimalSeparator = '.',
    bool allowNegative = false,
    int maxAbs = kMaxAbsMinor,
  }) {
    var text = input.trim().replaceAll(RegExp(r'[\s  ]'), '');
    if (text.isEmpty) return const DecimalParseResult.error(DecimalParseError.empty);

    var negative = false;
    if (text.startsWith('-') || text.startsWith('−')) {
      negative = true;
      text = text.substring(1);
    }
    if (text.isEmpty) return const DecimalParseResult.error(DecimalParseError.empty);
    if (!RegExp(r'^[0-9.,]+$').hasMatch(text)) {
      return const DecimalParseResult.error(DecimalParseError.invalidCharacters);
    }
    if (negative && !allowNegative) {
      return const DecimalParseResult.error(DecimalParseError.negativeNotAllowed);
    }

    final lastDot = text.lastIndexOf('.');
    final lastComma = text.lastIndexOf(',');
    String? decimalSep;
    if (lastDot >= 0 && lastComma >= 0) {
      decimalSep = lastDot > lastComma ? '.' : ',';
    } else if (lastDot >= 0 || lastComma >= 0) {
      final sep = lastDot >= 0 ? '.' : ',';
      final count = sep.allMatches(text).length;
      if (count == 1) {
        final digitsAfter = text.length - text.indexOf(sep) - 1;
        if (digitsAfter == 3) {
          // Ambiguous ("1.234"): it can only be a decimal separator when the
          // scale allows three decimals and it matches the locale separator.
          decimalSep = (sep == decimalSeparator && scale >= 3) ? sep : null;
        } else {
          decimalSep = sep;
        }
      }
    }

    String integerPart;
    String fractionPart;
    if (decimalSep != null) {
      final index = text.lastIndexOf(decimalSep);
      integerPart = text.substring(0, index);
      fractionPart = text.substring(index + 1);
      if (fractionPart.contains(RegExp('[.,]'))) {
        return const DecimalParseResult.error(DecimalParseError.invalidCharacters);
      }
    } else {
      integerPart = text;
      fractionPart = '';
    }

    final groupSep = decimalSep == null ? null : (decimalSep == '.' ? ',' : '.');
    if (decimalSep != null && integerPart.contains(decimalSep)) {
      return const DecimalParseResult.error(DecimalParseError.invalidCharacters);
    }
    if (!_validGrouping(integerPart, groupSep)) {
      return const DecimalParseResult.error(DecimalParseError.invalidCharacters);
    }
    integerPart = integerPart.replaceAll(RegExp('[.,]'), '');
    if (integerPart.isEmpty) integerPart = '0';
    if (fractionPart.length > scale) {
      return const DecimalParseResult.error(DecimalParseError.tooManyDecimals);
    }
    if (integerPart.length > 18) {
      return const DecimalParseResult.error(DecimalParseError.outOfRange);
    }

    final fractionDigits = fractionPart.padRight(scale, '0');
    final fractionValue = fractionDigits.isEmpty ? BigInt.zero : BigInt.parse(fractionDigits);
    final scaled = BigInt.parse(integerPart) * BigInt.from(10).pow(scale) + fractionValue;
    if (scaled > BigInt.from(maxAbs)) {
      return const DecimalParseResult.error(DecimalParseError.outOfRange);
    }
    final value = scaled.toInt();
    return DecimalParseResult.ok(negative ? -value : value);
  }

  /// Validates that group separators, if any, split the integer part into
  /// groups of exactly three digits (first group 1–3 digits).
  static bool _validGrouping(String integerPart, String? groupSep) {
    final separators = RegExp('[.,]').allMatches(integerPart).toList();
    if (separators.isEmpty) return true;
    final used = separators.map((m) => m.group(0)).toSet();
    if (used.length > 1) return false;
    if (groupSep != null && used.first != groupSep) return false;
    final groups = integerPart.split(used.first!);
    if (groups.first.isEmpty || groups.first.length > 3) return false;
    return groups.skip(1).every((g) => g.length == 3);
  }
}

/// Parses a typed amount into minor units of [currency].
abstract final class MoneyParser {
  static DecimalParseResult parse(
    String input,
    Currency currency, {
    String decimalSeparator = '.',
    bool allowNegative = false,
  }) => DecimalParser.parseScaled(
    input,
    currency.exponent,
    decimalSeparator: decimalSeparator,
    allowNegative: allowNegative,
  );
}
