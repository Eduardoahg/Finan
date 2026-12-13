import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import '../counterparties/providers.dart';
import '../transactions/data/drift_transaction_repository.dart';
import 'data/drift_courier_repository.dart';
import 'data/drift_online_purchase_repository.dart';
import 'domain/courier.dart';
import 'domain/online_purchase.dart';
import 'domain/online_purchase_repository.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
CourierRepository courierRepository(Ref ref) => DriftCourierRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
  ref.watch(idGeneratorProvider),
);

@riverpod
Stream<List<Courier>> couriers(Ref ref) => ref.watch(courierRepositoryProvider).watchAll();

@Riverpod(keepAlive: true)
OnlinePurchaseRepository onlinePurchaseRepository(Ref ref) {
  final db = ref.watch(appDatabaseProvider);
  final clock = ref.watch(clockProvider);
  final ids = ref.watch(idGeneratorProvider);
  return DriftOnlinePurchaseRepository(
    db,
    clock,
    ids,
    DriftTransactionRepository(db, clock, ids, ref.watch(counterpartyRepositoryProvider)),
  );
}

@riverpod
Stream<List<OnlinePurchase>> onlinePurchases(Ref ref) =>
    ref.watch(onlinePurchaseRepositoryProvider).watchAll();

@riverpod
Stream<OnlinePurchase?> onlinePurchase(Ref ref, String id) =>
    ref.watch(onlinePurchaseRepositoryProvider).watch(id);
