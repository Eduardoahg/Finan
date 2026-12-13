import 'package:freezed_annotation/freezed_annotation.dart';

import '../../purchases/domain/customs_estimate.dart';

part 'customs_settings.freezed.dart';

/// Customs parameters for online purchases. Rates are basis points
/// (1 % = 100 bp); the threshold is in USD minor units.
@freezed
abstract class CustomsSettings with _$CustomsSettings {
  const factory CustomsSettings({
    @Default(kDefaultCustomsThresholdUsdMinor) int thresholdUsdMinor,
    @Default(kDefaultItbisBp) int itbisBp,
    @Default(kDefaultDutyBp) int dutyBp,
  }) = _CustomsSettings;
}

abstract final class CustomsSettingsValidator {
  static const maxBp = 10000;

  static Map<String, String> validate(CustomsSettings s) {
    final errors = <String, String>{};
    if (s.thresholdUsdMinor < 0) errors['thresholdUsdMinor'] = 'No puede ser negativo';
    if (s.itbisBp < 0 || s.itbisBp > maxBp) errors['itbisBp'] = 'Debe estar entre 0 % y 100 %';
    if (s.dutyBp < 0 || s.dutyBp > maxBp) errors['dutyBp'] = 'Debe estar entre 0 % y 100 %';
    return errors;
  }
}
