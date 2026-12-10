import 'currency.dart';
import 'decimal_parser.dart';
import 'money.dart';
import 'money_formatter.dart';
import 'rounding.dart';

/// Scale of every stored exchange rate: rates are integers × 10^8.
const int kFxScale = 8;

/// 1.0 expressed with [kFxScale].
const int kFxOne = 100000000;

/// Converts amounts between currencies with integer rates.
///
/// A rate `rateE8` means: one major unit of the source currency equals
/// `rateE8 / 10^8` major units of the target currency.
/// Example: 1 USD = 58.75 DOP → `rateE8 = 5875000000`.
abstract final class FxConverter {
  static int convert({
    required int amountMinor,
    required Currency from,
    required Currency to,
    required int rateE8,
  }) {
    if (rateE8 <= 0) throw ArgumentError.value(rateE8, 'rateE8', 'Must be > 0');
    if (from == to) return amountMinor;
    // amount_to_minor = amount_from_minor × rate / 10^8 × 10^(expTo − expFrom)
    final numerator = BigInt.from(amountMinor) * BigInt.from(rateE8) * pow10(to.exponent);
    final denominator = pow10(kFxScale) * pow10(from.exponent);
    final result = divRoundHalfEven(numerator, denominator);
    if (result.abs() > BigInt.from(kMaxAbsMinor)) {
      throw ArgumentError.value(amountMinor, 'amountMinor', 'Converted amount out of range');
    }
    return result.toInt();
  }

  /// Parses a typed rate (e.g. "58.75") into a rate × 10^8.
  static DecimalParseResult parseRate(String input, {String decimalSeparator = '.'}) {
    final result = DecimalParser.parseScaled(
      input,
      kFxScale,
      decimalSeparator: decimalSeparator,
      maxAbs: 1000000 * kFxOne,
    );
    if (result.isOk && result.value == 0) {
      return const DecimalParseResult.error(DecimalParseError.outOfRange);
    }
    return result;
  }

  /// Human text for a stored rate, trimming trailing zeros ("58.75").
  static String formatRate(int rateE8, {String decimalSeparator = '.'}) {
    final text = MoneyFormatter(
      groupSeparator: '',
      decimalSeparator: decimalSeparator,
    ).formatNumber(rateE8, kFxScale);
    final trimmed = text.replaceFirst(RegExp(r'0+$'), '');
    return trimmed.endsWith(decimalSeparator) ? trimmed.substring(0, trimmed.length - 1) : trimmed;
  }
}
