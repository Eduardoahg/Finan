import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import '../counterparties/providers.dart';
import 'data/drift_income_source_repository.dart';
import 'domain/income_source.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
IncomeSourceRepository incomeSourceRepository(Ref ref) => DriftIncomeSourceRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
  ref.watch(idGeneratorProvider),
  ref.watch(counterpartyRepositoryProvider),
);

@riverpod
Stream<List<IncomeSource>> incomeSources(Ref ref, {bool includeArchived = false}) =>
    ref.watch(incomeSourceRepositoryProvider).watchAll(includeArchived: includeArchived);

@riverpod
Map<String, IncomeSource> incomeSourcesById(Ref ref) {
  final list = ref.watch(incomeSourcesProvider(includeArchived: true)).value ?? const [];
  return {for (final s in list) s.id: s};
}
