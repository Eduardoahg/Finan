import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/db/database_provider.dart';
import '../../core/utils/clock.dart';
import '../../core/utils/id_generator.dart';
import 'data/drift_account_repository.dart';
import 'data/drift_main_wallet_repository.dart';
import 'domain/account.dart';
import 'domain/account_repository.dart';
import 'domain/main_wallet_repository.dart';

part 'providers.g.dart';

@Riverpod(keepAlive: true)
AccountRepository accountRepository(Ref ref) => DriftAccountRepository(
  ref.watch(appDatabaseProvider),
  ref.watch(clockProvider),
  ref.watch(idGeneratorProvider),
);

@riverpod
Stream<List<AccountWithBalance>> accounts(
  Ref ref, {
  bool includeArchived = false,
  bool includeLoanAccounts = false,
}) => ref
    .watch(accountRepositoryProvider)
    .watchAccounts(includeArchived: includeArchived, includeLoanAccounts: includeLoanAccounts);

@riverpod
Stream<AccountWithBalance?> account(Ref ref, String id) =>
    ref.watch(accountRepositoryProvider).watchAccount(id);

/// All accounts (archived and loan accounts included) by id, for labels.
@riverpod
Map<String, Account> accountsById(Ref ref) {
  final list =
      ref.watch(accountsProvider(includeArchived: true, includeLoanAccounts: true)).value ??
      const [];
  return {for (final a in list) a.account.id: a.account};
}

@Riverpod(keepAlive: true)
MainWalletRepository mainWalletRepository(Ref ref) =>
    DriftMainWalletRepository(ref.watch(appDatabaseProvider));

/// Id of the main cash account by currency (see [MainWalletRepository]).
@riverpod
Stream<Map<String, String>> mainWallets(Ref ref) => ref.watch(mainWalletRepositoryProvider).watch();
