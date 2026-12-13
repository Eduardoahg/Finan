import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import 'data/drift_settings_repository.dart';
import 'domain/app_settings.dart';
import 'domain/customs_settings.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
SettingsRepository settingsRepository(Ref ref) =>
    DriftSettingsRepository(ref.watch(appDatabaseProvider), ref.watch(clockProvider));

@Riverpod(keepAlive: true)
Stream<AppSettings> appSettings(Ref ref) => ref.watch(settingsRepositoryProvider).watch();

@Riverpod(keepAlive: true)
Stream<CustomsSettings> customsSettings(Ref ref) =>
    ref.watch(settingsRepositoryProvider).watchCustoms();
