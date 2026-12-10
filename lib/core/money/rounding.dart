/// Integer division of [numerator] by [denominator] rounding half to even
/// (banker's rounding). [denominator] must be positive.
BigInt divRoundHalfEven(BigInt numerator, BigInt denominator) {
  if (denominator <= BigInt.zero) {
    throw ArgumentError.value(denominator, 'denominator', 'Must be > 0');
  }
  // `~/` truncates toward zero; the remainder keeps the numerator's sign.
  var quotient = numerator ~/ denominator;
  final remainder = numerator - quotient * denominator;
  if (remainder == BigInt.zero) return quotient;

  final twiceRemainder = remainder.abs() * BigInt.two;
  final step = numerator.isNegative ? -BigInt.one : BigInt.one;
  if (twiceRemainder > denominator) {
    quotient += step;
  } else if (twiceRemainder == denominator && quotient.isOdd) {
    quotient += step;
  }
  return quotient;
}

BigInt pow10(int exponent) {
  if (exponent < 0) throw ArgumentError.value(exponent, 'exponent');
  return BigInt.from(10).pow(exponent);
}
