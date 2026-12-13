import 'package:finan_app/features/purchases/domain/customs_estimate.dart';
import 'package:flutter_test/flutter_test.dart';

const _fx = 5875000000; // 58.75

CustomsInput _input({
  int price = 10000,
  int shipping = 0,
  int weight = 10,
  int perLb = 0,
  int fixed = 0,
  String courierCurrency = 'USD',
  int? override,
}) => CustomsInput(
  priceUsdMinor: price,
  shippingUsdMinor: shipping,
  weightTenthsLb: weight,
  courierPerLbMinor: perLb,
  courierFixedMinor: fixed,
  courierCurrency: courierCurrency,
  dutyBp: kDefaultDutyBp,
  itbisBp: kDefaultItbisBp,
  thresholdUsdMinor: kDefaultCustomsThresholdUsdMinor,
  baseCurrency: 'DOP',
  fxRateE8: _fx,
  courierOverrideMinor: override,
);

void main() {
  test('CIF of exactly 200.00 USD pays no taxes', () {
    final e = estimateCustoms(_input(price: 15000, shipping: 5000));
    expect(e.cifUsdMinor, 20000);
    expect(e.taxable, isFalse);
    expect(e.dutyUsdMinor, 0);
    expect(e.itbisUsdMinor, 0);
    expect(e.taxesMinor, 0);
  });

  test('CIF of 200.01 USD pays duty then ITBIS on CIF + rounded duty', () {
    final e = estimateCustoms(_input(price: 20001));
    expect(e.taxable, isTrue);
    expect(e.dutyUsdMinor, 4000); // 4000.2
    expect(e.itbisUsdMinor, 4320); // 24001 * 0.18 = 4320.18
    expect(e.productMinor, 1175059); // 1175058.75
    expect(e.taxesMinor, 235000 + 253800);
    expect(e.totalMinor, 1175059 + 0 + 488800);
  });

  test('weight 0.1 lb charges 1 lb', () {
    final e = estimateCustoms(_input(weight: 1, perLb: 300));
    expect(e.chargedLb, 1);
    expect(e.courierMinor, 300 * 5875 ~/ 100); // 3.00 USD * 58.75 = 176.25 -> 17625
  });

  test('courier in base currency is not converted', () {
    final e = estimateCustoms(_input(weight: 25, perLb: 5000, fixed: 1000, courierCurrency: 'DOP'));
    expect(e.chargedLb, 3);
    expect(e.courierMinor, 3 * 5000 + 1000);
  });

  test('courier override replaces per-pound', () {
    final e = estimateCustoms(
      _input(weight: 50, perLb: 999, fixed: 999, courierCurrency: 'DOP', override: 7777),
    );
    expect(e.courierMinor, 7777);
  });

  test('total always equals the sum of parts', () {
    final cases = [
      _input(),
      _input(price: 20001, shipping: 1, weight: 33, perLb: 250, fixed: 100),
      _input(price: 99999, shipping: 1234, weight: 1, perLb: 1, fixed: 0),
      _input(price: 5, weight: 0),
      _input(price: 50000, weight: 100, perLb: 400, courierCurrency: 'DOP', override: 100),
      _input(price: 20000, shipping: 1, weight: 7, fixed: 555, courierCurrency: 'DOP'),
    ];
    for (final c in cases) {
      final e = estimateCustoms(c);
      expect(e.totalMinor, e.productMinor + e.courierMinor + e.taxesMinor);
    }
  });

  group('parseWeightTenths', () {
    test('accepts valid values', () {
      expect(parseWeightTenths('3'), 30);
      expect(parseWeightTenths('3.5'), 35);
      expect(parseWeightTenths('0.1'), 1);
    });
    test('rejects "1.25" and "-1"', () {
      expect(parseWeightTenths('1.25'), isNull);
      expect(parseWeightTenths('-1'), isNull);
      expect(parseWeightTenths(''), isNull);
      expect(parseWeightTenths('abc'), isNull);
    });
  });
}
