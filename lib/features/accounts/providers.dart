import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import 'data/drift_account_repository.dart';
import 'domain/account.dart';
import 'domain/account_repository.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
AccountRepository accountRepository(Ref ref) => DriftAccountRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
  ref.watch(idGeneratorProvider),
);

@riverpod
Stream<List<AccountWithBalance>> accounts(Ref ref, {bool includeArchived = false}) =>
    ref.watch(accountRepositoryProvider).watchAccounts(includeArchived: includeArchived);

@riverpod
Stream<AccountWithBalance?> account(Ref ref, String id) =>
    ref.watch(accountRepositoryProvider).watchAccount(id);

/// All accounts (archived included) by id, for labels in lists.
@riverpod
Map<String, Account> accountsById(Ref ref) {
  final list = ref.watch(accountsProvider(includeArchived: true)).value ?? const [];
  return {for (final a in list) a.account.id: a.account};
}
