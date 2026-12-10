import 'package:finan_app/core/money/currency.dart';
import 'package:finan_app/core/money/decimal_parser.dart';
import 'package:finan_app/core/money/fx_converter.dart';
import 'package:finan_app/core/money/money.dart';
import 'package:finan_app/core/money/money_formatter.dart';
import 'package:finan_app/core/money/rounding.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('divRoundHalfEven', () {
    BigInt d(int n, int den) => divRoundHalfEven(BigInt.from(n), BigInt.from(den));

    test('rounds half to even', () {
      expect(d(5, 2), BigInt.from(2)); // 2.5 -> 2
      expect(d(7, 2), BigInt.from(4)); // 3.5 -> 4
      expect(d(-5, 2), BigInt.from(-2));
      expect(d(-7, 2), BigInt.from(-4));
    });

    test('rounds non-ties to nearest', () {
      expect(d(26, 10), BigInt.from(3));
      expect(d(24, 10), BigInt.from(2));
      expect(d(-26, 10), BigInt.from(-3));
    });
  });

  group('Currency', () {
    test('exponents follow ISO-4217', () {
      expect(Currency.dop.exponent, 2);
      expect(Currency.jpy.exponent, 0);
      expect(Currency.kwd.exponent, 3);
      expect(Currency.kwd.minorPerMajor, 1000);
    });

    test('tryParse is case-insensitive and rejects unknown codes', () {
      expect(Currency.tryParse('usd'), Currency.usd);
      expect(Currency.tryParse('XXX'), isNull);
    });
  });

  group('Money', () {
    test('adds and subtracts same currency', () {
      final a = Money(1050, Currency.dop);
      final b = Money(250, Currency.dop);
      expect((a + b).minor, 1300);
      expect((a - b).minor, 800);
    });

    test('rejects mixing currencies', () {
      expect(() => Money(1, Currency.dop) + Money(1, Currency.usd), throwsArgumentError);
    });

    test('rejects amounts beyond the safe range', () {
      expect(() => Money(kMaxAbsMinor + 1, Currency.usd), throwsArgumentError);
    });

    test('allocate never loses a cent', () {
      final parts = Money(100, Currency.usd).allocate(3);
      expect(parts.map((m) => m.minor), [34, 33, 33]);
      final negative = Money(-100, Currency.usd).allocate(3);
      expect(negative.map((m) => m.minor), [-34, -33, -33]);
      final total = Money(
        1000001,
        Currency.dop,
      ).allocate(7).fold<int>(0, (sum, m) => sum + m.minor);
      expect(total, 1000001);
    });
  });

  group('MoneyParser', () {
    int? p(String text, [Currency currency = Currency.dop]) =>
        MoneyParser.parse(text, currency).value;

    test('parses plain and decimal amounts', () {
      expect(p('1234'), 123400);
      expect(p('1234.5'), 123450);
      expect(p('1234.56'), 123456);
      expect(p('0.01'), 1);
      expect(p('.5'), 50);
      expect(p('  12  '), 1200);
    });

    test('parses grouping separators', () {
      expect(p('1,234.56'), 123456);
      expect(p('1.234,56'), 123456);
      expect(p('1,234,567'), 123456700);
      expect(p('1,234'), 123400);
      expect(p('1.234'), 123400); // ambiguous with 2 decimals -> grouping
    });

    test('respects currency exponent', () {
      expect(p('1500', Currency.jpy), 1500);
      expect(MoneyParser.parse('15.5', Currency.jpy).error, DecimalParseError.tooManyDecimals);
      expect(p('1.234', Currency.kwd), 1234);
    });

    test('rejects invalid input', () {
      expect(MoneyParser.parse('', Currency.dop).error, DecimalParseError.empty);
      expect(MoneyParser.parse('12a', Currency.dop).error, DecimalParseError.invalidCharacters);
      expect(MoneyParser.parse('1e5', Currency.dop).error, DecimalParseError.invalidCharacters);
      expect(MoneyParser.parse('1.234.5', Currency.dop).error, DecimalParseError.invalidCharacters);
      expect(
        MoneyParser.parse('12,34,56', Currency.dop).error,
        DecimalParseError.invalidCharacters,
      );
      expect(MoneyParser.parse('1.999', Currency.dop).value, 199900);
      expect(MoneyParser.parse('1.9999', Currency.dop).error, DecimalParseError.tooManyDecimals);
      expect(MoneyParser.parse('-5', Currency.dop).error, DecimalParseError.negativeNotAllowed);
      expect(
        MoneyParser.parse('99999999999999999', Currency.dop).error,
        DecimalParseError.outOfRange,
      );
    });

    test('accepts negatives only when allowed', () {
      expect(MoneyParser.parse('-12.50', Currency.dop, allowNegative: true).value, -1250);
    });
  });

  group('MoneyFormatter', () {
    const f = MoneyFormatter();

    test('formats with symbol and grouping', () {
      expect(f.format(Money(123456, Currency.dop)), 'RD\$ 1,234.56');
      expect(f.format(Money(5, Currency.usd)), 'US\$ 0.05');
      expect(f.format(Money(1500, Currency.jpy)), '¥ 1,500');
      expect(f.format(Money(1234, Currency.kwd)), 'KD 1.234');
    });

    test('formats signs', () {
      expect(f.format(Money(-100, Currency.usd)), '−US\$ 1.00');
      expect(f.format(Money(100, Currency.usd), sign: SignDisplay.always), '+US\$ 1.00');
      expect(f.format(Money(-100, Currency.usd), sign: SignDisplay.never), 'US\$ 1.00');
    });

    test('editable text round-trips through the parser', () {
      for (final minor in [0, 1, 99, 100, 123456, 100000000]) {
        final text = f.toEditableText(minor, Currency.dop);
        expect(MoneyParser.parse(text, Currency.dop).value, minor);
      }
    });
  });

  group('FxConverter', () {
    test('converts USD to DOP', () {
      // 10.00 USD at 58.75 = 587.50 DOP
      expect(
        FxConverter.convert(
          amountMinor: 1000,
          from: Currency.usd,
          to: Currency.dop,
          rateE8: 5875000000,
        ),
        58750,
      );
    });

    test('handles different exponents', () {
      // 1,000 JPY at 0.0067 USD = 6.70 USD
      expect(
        FxConverter.convert(
          amountMinor: 1000,
          from: Currency.jpy,
          to: Currency.usd,
          rateE8: 670000,
        ),
        670,
      );
      // 1.234 KWD at 3.25 USD = 4.0105 -> 4.01 (half-even)
      expect(
        FxConverter.convert(
          amountMinor: 1234,
          from: Currency.kwd,
          to: Currency.usd,
          rateE8: 325000000,
        ),
        401,
      );
    });

    test('same currency is identity', () {
      expect(
        FxConverter.convert(amountMinor: 777, from: Currency.dop, to: Currency.dop, rateE8: 123),
        777,
      );
    });

    test('large amounts stay exact via BigInt', () {
      // Intermediate product (~9.9e27) far exceeds 2^63.
      expect(
        FxConverter.convert(
          amountMinor: 16000000000000,
          from: Currency.usd,
          to: Currency.dop,
          rateE8: 6199999999,
        ),
        991999999840000,
      );
    });

    test('rejects results beyond the safe range', () {
      expect(
        () => FxConverter.convert(
          amountMinor: 900000000000000,
          from: Currency.usd,
          to: Currency.dop,
          rateE8: 5875000000,
        ),
        throwsArgumentError,
      );
    });

    test('parses and formats rates', () {
      expect(FxConverter.parseRate('58.75').value, 5875000000);
      expect(FxConverter.parseRate('0').isOk, isFalse);
      expect(FxConverter.formatRate(5875000000), '58.75');
      expect(FxConverter.formatRate(kFxOne), '1');
    });
  });
}
