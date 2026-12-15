import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../transactions/providers.dart';
import 'data/csv_service.dart';
import 'data/json_backup_service.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
JsonBackupService jsonBackupService(Ref ref) =>
    JsonBackupService(
      ref.watch(appDatabaseProvider),
      ref.watch(clockProvider),
      currentUserId: ref.watch(sessionUserIdProvider),
    );

@Riverpod(keepAlive: true)
CsvService csvService(Ref ref) =>
    CsvService(ref.watch(appDatabaseProvider), ref.watch(transactionRepositoryProvider));
