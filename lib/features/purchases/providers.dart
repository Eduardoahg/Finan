import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import 'data/drift_courier_repository.dart';
import 'domain/courier.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
CourierRepository courierRepository(Ref ref) => DriftCourierRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
  ref.watch(idGeneratorProvider),
);

@riverpod
Stream<List<Courier>> couriers(Ref ref) => ref.watch(courierRepositoryProvider).watchAll();
