import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/result/result.dart';
import '../../appearance/domain/appearance.dart';
import 'customs_settings.dart';

part 'app_settings.freezed.dart';

enum AppThemeMode {
  system('Según el sistema'),
  light('Claro'),
  dark('Oscuro');

  const AppThemeMode(this.label);
  final String label;
}

@freezed
abstract class AppSettings with _$AppSettings {
  const factory AppSettings({
    required String id,
    required String baseCurrency,
    @Default(<String>[]) List<String> secondaryCurrencies,
    @Default(AppThemeMode.system) AppThemeMode themeMode,

    /// Null while the account has not chosen one.
    Appearance? appearance,
  }) = _AppSettings;

  const AppSettings._();

  /// Base currency first, then secondaries, without duplicates.
  List<String> get enabledCurrencies =>
      {baseCurrency, ...secondaryCurrencies}.toList(growable: false);
}

abstract interface class SettingsRepository {
  Stream<AppSettings> watch();

  Future<AppSettings> get();

  Future<Result<void>> setThemeMode(AppThemeMode mode);

  Future<Result<void>> setAppearance(Appearance look);

  Future<Result<void>> setSecondaryCurrencies(List<String> codes);

  /// Only allowed while there are no transactions (recalculation of history
  /// in another base currency is a later-phase feature).
  Future<Result<void>> setBaseCurrency(String code);

  Stream<CustomsSettings> watchCustoms();

  Future<CustomsSettings> getCustoms();

  /// Validates (threshold >= 0, rates 0..10000 bp) and stores the values.
  Future<Result<void>> saveCustoms(CustomsSettings settings);
}
