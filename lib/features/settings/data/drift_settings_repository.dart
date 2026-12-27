import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/repository_guard.dart';
import '../../../core/money/currency.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../appearance/domain/appearance.dart';
import '../domain/app_settings.dart';
import '../domain/customs_settings.dart';

class DriftSettingsRepository implements SettingsRepository {
  DriftSettingsRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  @override
  Stream<AppSettings> watch() => (_db.select(_db.userSettings)..limit(1)).watchSingle().map(_map);

  @override
  Future<AppSettings> get() async =>
      _map(await (_db.select(_db.userSettings)..limit(1)).getSingle());

  static AppSettings _map(UserSettingsRow r) {
    final decoded = jsonDecode(r.secondaryCurrencies);
    final secondary = decoded is List
        ? decoded.whereType<String>().where(Currency.isSupported).toList()
        : <String>[];
    return AppSettings(
      id: r.id,
      baseCurrency: r.baseCurrency,
      secondaryCurrencies: secondary,
      themeMode: AppThemeMode.values.asNameMap()[r.themeMode] ?? AppThemeMode.system,
      appearance: Appearance.tryDecode(r.appearance),
    );
  }

  Future<Result<void>> _update(String op, UserSettingsCompanion companion) =>
      guardStorage(op, () async {
        await _db
            .update(_db.userSettings)
            .write(
              companion.copyWith(updatedAt: Value(_clock.nowUtcMs()), syncState: const Value(1)),
            );
        return const Ok(null);
      });

  @override
  Future<Result<void>> setThemeMode(AppThemeMode mode) =>
      _update('settings.theme', UserSettingsCompanion(themeMode: Value(mode.name)));

  @override
  Future<Result<void>> setAppearance(Appearance look) =>
      _update('settings.appearance', UserSettingsCompanion(appearance: Value(look.encode())));

  @override
  Future<Result<void>> setSecondaryCurrencies(List<String> codes) async {
    final settings = await get();
    final clean = {
      for (final c in codes)
        if (Currency.isSupported(c) && c != settings.baseCurrency) c,
    }.toList();
    return _update(
      'settings.currencies',
      UserSettingsCompanion(secondaryCurrencies: Value(jsonEncode(clean))),
    );
  }

  /// Whether [table] has a row that is not deleted.
  Future<bool> _hasLive(TableInfo<Table, dynamic> table, Column<int> deletedAt) async {
    final query = _db.selectOnly(table)
      ..addColumns([deletedAt])
      ..where(deletedAt.isNull())
      ..limit(1);
    return (await query.get()).isNotEmpty;
  }

  @override
  Future<Result<void>> setBaseCurrency(String code) => guardStorage('settings.base', () async {
    if (!Currency.isSupported(code)) {
      return const Err(ValidationFailure({'baseCurrency': 'Moneda no soportada'}));
    }
    final inUse = [
      if (await _hasLive(_db.transactions, _db.transactions.deletedAt)) 'movimientos',
      if (await _hasLive(_db.loans, _db.loans.deletedAt)) 'préstamos',
      if (await _hasLive(_db.onlinePurchases, _db.onlinePurchases.deletedAt)) 'compras en línea',
      if (await _hasLive(_db.recurringRules, _db.recurringRules.deletedAt)) 'recurrencias',
    ];
    if (inUse.isNotEmpty) {
      return Err(
        ValidationFailure({
          'baseCurrency':
              'Ya tienes datos registrados: ${inUse.join(', ')}. '
              'Cambiar la moneda base estará disponible en una versión futura',
        }),
      );
    }
    final settings = await get();
    final secondary = [
      ...settings.secondaryCurrencies.where((c) => c != code),
      if (settings.baseCurrency != code) settings.baseCurrency,
    ];
    final result = await _update(
      'settings.base',
      UserSettingsCompanion(
        baseCurrency: Value(code),
        secondaryCurrencies: Value(jsonEncode(secondary)),
      ),
    );
    return result;
  });

  static CustomsSettings _mapCustoms(UserSettingsRow r) => CustomsSettings(
    thresholdUsdMinor: r.customsThresholdMinor,
    itbisBp: r.customsItbisBp,
    dutyBp: r.customsDutyBp,
  );

  @override
  Stream<CustomsSettings> watchCustoms() =>
      (_db.select(_db.userSettings)..limit(1)).watchSingle().map(_mapCustoms);

  @override
  Future<CustomsSettings> getCustoms() async =>
      _mapCustoms(await (_db.select(_db.userSettings)..limit(1)).getSingle());

  @override
  Future<Result<void>> saveCustoms(CustomsSettings settings) async {
    final errors = CustomsSettingsValidator.validate(settings);
    if (errors.isNotEmpty) return Err(ValidationFailure(errors));
    return _update(
      'settings.customs',
      UserSettingsCompanion(
        customsThresholdMinor: Value(settings.thresholdUsdMinor),
        customsItbisBp: Value(settings.itbisBp),
        customsDutyBp: Value(settings.dutyBp),
      ),
    );
  }
}
