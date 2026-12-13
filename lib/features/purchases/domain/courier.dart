import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/result/result.dart';

part 'courier.freezed.dart';

/// Courier (casillero) with its tariff: price per pound plus a fixed fee per
/// package, both in [currencyCode] (USD or the base currency).
@freezed
abstract class Courier with _$Courier {
  const factory Courier({
    required String id,
    required String name,
    required String currencyCode,
    required int perLbMinor,
    required int fixedFeeMinor,
  }) = _Courier;
}

abstract final class CourierValidator {
  static const maxNameLength = 60;

  /// Field errors keyed by field name; empty when valid.
  static Map<String, String> validate(Courier c, {required String baseCurrency}) {
    final errors = <String, String>{};
    final name = c.name.trim();
    if (name.isEmpty) errors['name'] = 'Escribe un nombre';
    if (name.length > maxNameLength) errors['name'] = 'Máximo $maxNameLength caracteres';
    if (c.currencyCode != 'USD' && c.currencyCode != baseCurrency) {
      errors['currencyCode'] = 'Usa USD o tu moneda base ($baseCurrency)';
    }
    if (c.perLbMinor < 0) errors['perLbMinor'] = 'No puede ser negativo';
    if (c.fixedFeeMinor < 0) errors['fixedFeeMinor'] = 'No puede ser negativo';
    return errors;
  }
}

abstract interface class CourierRepository {
  Stream<List<Courier>> watchAll();

  /// Ignores [courier.id] and assigns a new one.
  Future<Result<Courier>> create(Courier courier);

  Future<Result<Courier>> update(Courier courier);

  /// Logical delete.
  Future<Result<void>> delete(String id);
}
