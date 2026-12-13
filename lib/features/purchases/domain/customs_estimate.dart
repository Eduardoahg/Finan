import 'package:finan_app/core/money/currency.dart';
import 'package:finan_app/core/money/fx_converter.dart';
import 'package:finan_app/core/money/rounding.dart';

/// Default customs parameters (editable by the user in settings).
const int kDefaultCustomsThresholdUsdMinor = 20000; // 200.00 USD
const int kDefaultItbisBp = 1800; // 18 %
const int kDefaultDutyBp = 2000; // 20 %

/// Inputs of a customs + courier estimate for an online purchase.
final class CustomsInput {
  const CustomsInput({
    required this.priceUsdMinor,
    required this.shippingUsdMinor,
    required this.weightTenthsLb,
    required this.courierPerLbMinor,
    required this.courierFixedMinor,
    required this.courierCurrency,
    required this.dutyBp,
    required this.itbisBp,
    required this.thresholdUsdMinor,
    required this.baseCurrency,
    required this.fxRateE8,
    this.courierOverrideMinor,
  });

  final int priceUsdMinor;
  final int shippingUsdMinor;
  final int weightTenthsLb;
  final int courierPerLbMinor;
  final int courierFixedMinor;

  /// ISO code of the courier tariff: USD or [baseCurrency].
  final String courierCurrency;
  final int dutyBp;
  final int itbisBp;
  final int thresholdUsdMinor;
  final String baseCurrency;

  /// USD → base rate, scaled 1e8.
  final int fxRateE8;

  /// Replaces the per-pound courier calculation; in [courierCurrency].
  final int? courierOverrideMinor;
}

/// Result of [estimateCustoms]. Fields ending in `Minor` (except `UsdMinor`)
/// are in the base currency.
final class CustomsEstimate {
  const CustomsEstimate({
    required this.cifUsdMinor,
    required this.taxable,
    required this.dutyUsdMinor,
    required this.itbisUsdMinor,
    required this.chargedLb,
    required this.productMinor,
    required this.courierMinor,
    required this.taxesMinor,
    required this.totalMinor,
  });

  final int cifUsdMinor;
  final bool taxable;
  final int dutyUsdMinor;
  final int itbisUsdMinor;
  final int chargedLb;
  final int productMinor;
  final int courierMinor;
  final int taxesMinor;
  final int totalMinor;
}

int _bpOf(int amount, int bp) =>
    divRoundHalfEven(BigInt.from(amount) * BigInt.from(bp), BigInt.from(10000)).toInt();

CustomsEstimate estimateCustoms(CustomsInput i) {
  final base = Currency.of(i.baseCurrency);
  int convert(int usdMinor) =>
      FxConverter.convert(amountMinor: usdMinor, from: Currency.usd, to: base, rateE8: i.fxRateE8);

  final cif = i.priceUsdMinor + i.shippingUsdMinor;
  final taxable = cif > i.thresholdUsdMinor;
  final duty = taxable ? _bpOf(cif, i.dutyBp) : 0;
  final itbis = taxable ? _bpOf(cif + duty, i.itbisBp) : 0;

  final chargedLb = (i.weightTenthsLb + 9) ~/ 10;
  final courierNative =
      i.courierOverrideMinor ?? chargedLb * i.courierPerLbMinor + i.courierFixedMinor;

  final product = convert(cif);
  final courier = i.courierCurrency == i.baseCurrency ? courierNative : convert(courierNative);
  final taxes = convert(duty) + convert(itbis);

  return CustomsEstimate(
    cifUsdMinor: cif,
    taxable: taxable,
    dutyUsdMinor: duty,
    itbisUsdMinor: itbis,
    chargedLb: chargedLb,
    productMinor: product,
    courierMinor: courier,
    taxesMinor: taxes,
    totalMinor: product + courier + taxes,
  );
}

final _weightPattern = RegExp(r'^(\d{1,6})(?:\.(\d))?$');

/// Parses a weight in pounds ("3", "3.5", "0.1") into tenths of a pound.
/// Returns null for negatives, more than one decimal or non-numeric input.
int? parseWeightTenths(String input) {
  final m = _weightPattern.firstMatch(input.trim());
  if (m == null) return null;
  return int.parse(m.group(1)!) * 10 + int.parse(m.group(2) ?? '0');
}
