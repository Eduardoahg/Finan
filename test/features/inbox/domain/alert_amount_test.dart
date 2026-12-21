import 'package:finan_app/core/money/currency.dart';
import 'package:finan_app/features/inbox/domain/alert_amount.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final dop = Currency.of('DOP');
  final jpy = Currency.of('JPY');
  final kwd = Currency.of('KWD');

  group('AlertAmount.parse', () {
    test('plain decimal', () => expect(AlertAmount.parse('649.98', dop), 64998));
    test('thousands with comma', () => expect(AlertAmount.parse('50,000.00', dop), 5000000));
    test('no thousands separator', () => expect(AlertAmount.parse('50000.00', dop), 5000000));
    test('european style', () => expect(AlertAmount.parse('1.234,56', dop), 123456));
    test('three digits after the only separator are thousands', () {
      expect(AlertAmount.parse('1,234', dop), 123400);
    });
    test('zero-exponent currency treats separators as thousands', () {
      expect(AlertAmount.parse('1,234', jpy), 1234);
    });
    test('three-exponent currency takes three digits as decimals', () {
      expect(AlertAmount.parse('1.250', kwd), 1250);
    });
    test('out of range is rejected', () {
      expect(AlertAmount.parse('1234567890123456', dop), isNull);
    });
    test('zero is rejected', () => expect(AlertAmount.parse('0.00', dop), isNull));
    test('garbage is rejected', () => expect(AlertAmount.parse('12a', dop), isNull));
  });

  group('AlertAmount.currencyOf', () {
    test('RD\$', () => expect(AlertAmount.currencyOf('RD\$', baseCurrency: 'DOP'), 'DOP'));
    test(
      'RD \$ with space',
      () => expect(AlertAmount.currencyOf('RD \$', baseCurrency: 'USD'), 'DOP'),
    );
    test('US\$', () => expect(AlertAmount.currencyOf('US\$', baseCurrency: 'DOP'), 'USD'));
    test('peso dominicano', () {
      expect(AlertAmount.currencyOf('Peso dominicano', baseCurrency: 'USD'), 'DOP');
    });
    test('dólar', () => expect(AlertAmount.currencyOf('Dólar', baseCurrency: 'DOP'), 'USD'));
    test('bare dollar sign is the base currency', () {
      expect(AlertAmount.currencyOf('\$', baseCurrency: 'DOP'), 'DOP');
    });
    test('ISO code', () => expect(AlertAmount.currencyOf('eur', baseCurrency: 'DOP'), 'EUR'));
    test('unknown token', () => expect(AlertAmount.currencyOf('XYZ', baseCurrency: 'DOP'), isNull));
  });
}
