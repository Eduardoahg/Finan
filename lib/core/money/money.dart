import 'currency.dart';
import 'rounding.dart';

/// Largest absolute amount (in minor units) the app accepts.
///
/// Kept far below 2^53 so that `int` stays exact when compiled to JavaScript.
const int kMaxAbsMinor = 1000000000000000; // 10^15

/// Immutable monetary amount: an integer count of minor units plus currency.
///
/// Never construct money from a `double`.
final class Money implements Comparable<Money> {
  Money(this.minor, this.currency) {
    if (minor.abs() > kMaxAbsMinor) {
      throw ArgumentError.value(minor, 'minor', 'Amount out of range');
    }
  }

  Money.zero(this.currency) : minor = 0;

  final int minor;
  final Currency currency;

  bool get isZero => minor == 0;
  bool get isNegative => minor < 0;
  bool get isPositive => minor > 0;

  Money operator +(Money other) {
    _assertSameCurrency(other);
    return Money(minor + other.minor, currency);
  }

  Money operator -(Money other) {
    _assertSameCurrency(other);
    return Money(minor - other.minor, currency);
  }

  Money operator -() => Money(-minor, currency);

  Money abs() => Money(minor.abs(), currency);

  /// Multiplies by [numerator]/[denominator] using half-even rounding.
  Money scaled(int numerator, int denominator) => Money(
    divRoundHalfEven(BigInt.from(minor) * BigInt.from(numerator), BigInt.from(denominator)).toInt(),
    currency,
  );

  /// Splits this amount into [parts] amounts that add up exactly to it.
  ///
  /// The remainder minor units are given to the first parts, so no cent is
  /// ever lost (e.g. 100 / 3 = 34, 33, 33).
  List<Money> allocate(int parts) {
    if (parts <= 0) throw ArgumentError.value(parts, 'parts');
    final base = minor ~/ parts;
    var remainder = minor - base * parts;
    final step = remainder.isNegative ? -1 : 1;
    return List<Money>.generate(parts, (_) {
      var value = base;
      if (remainder != 0) {
        value += step;
        remainder -= step;
      }
      return Money(value, currency);
    });
  }

  void _assertSameCurrency(Money other) {
    if (other.currency != currency) {
      throw ArgumentError('Currency mismatch: ${currency.code} vs ${other.currency.code}');
    }
  }

  @override
  int compareTo(Money other) {
    _assertSameCurrency(other);
    return minor.compareTo(other.minor);
  }

  @override
  bool operator ==(Object other) =>
      other is Money && other.minor == minor && other.currency == currency;

  @override
  int get hashCode => Object.hash(minor, currency);

  @override
  String toString() => 'Money($minor ${currency.code})';
}
