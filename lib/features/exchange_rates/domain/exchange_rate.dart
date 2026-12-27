import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/result/result.dart';

part 'exchange_rate.freezed.dart';

/// One unit of [fromCurrency] equals `rateE8 / 10^8` units of [toCurrency].
@freezed
abstract class ExchangeRate with _$ExchangeRate {
  const factory ExchangeRate({
    required String id,
    required String fromCurrency,
    required String toCurrency,
    required int rateE8,
    required DateTime effectiveOn,
    @Default('manual') String source,
  }) = _ExchangeRate;
}

abstract interface class ExchangeRateRepository {
  Stream<List<ExchangeRate>> watchHistory({String? currency});

  /// Rate in force of each currency into [baseCurrency]: code → rateE8. A
  /// currency with only future rates gets the nearest one.
  Stream<Map<String, int>> watchLatestToBase(String baseCurrency);

  Future<Result<ExchangeRate>> add({
    required String fromCurrency,
    required String toCurrency,
    required int rateE8,
    required DateTime effectiveOn,
  });

  Future<Result<void>> delete(String id);
}
