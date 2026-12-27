import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/repository_guard.dart';
import '../../../core/result/result.dart';
import '../domain/account.dart';
import '../domain/main_wallet_repository.dart';

/// Keeps the main wallets in the local `app_meta` table
/// (`wallet.main.<currency>`).
class DriftMainWalletRepository implements MainWalletRepository {
  const DriftMainWalletRepository(this._db);

  static const _prefix = 'wallet.main.';

  final AppDatabase _db;

  SimpleSelectStatement<$AppMetaTable, AppMetaRow> _query() =>
      _db.select(_db.appMeta)..where((m) => m.key.like('$_prefix%'));

  static Map<String, String> _map(List<AppMetaRow> rows) => {
    for (final r in rows) r.key.substring(_prefix.length): r.value,
  };

  @override
  Stream<Map<String, String>> watch() => _query().watch().map(_map);

  Future<Map<String, String>> get() async => _map(await _query().get());

  @override
  Future<Result<void>> set(String currencyCode, String accountId) =>
      guardStorage('wallet.set', () async {
        final a = _db.accounts;
        final row =
            await (_db.select(a)..where(
                  (x) =>
                      x.id.equals(accountId) &
                      x.type.equals(AccountType.cash.name) &
                      x.currencyCode.equals(currencyCode) &
                      x.isArchived.equals(false) &
                      x.deletedAt.isNull(),
                ))
                .getSingleOrNull();
        if (row == null) return const Err(NotFoundFailure());
        await _db
            .into(_db.appMeta)
            .insertOnConflictUpdate(
              AppMetaCompanion.insert(key: '$_prefix$currencyCode', value: accountId),
            );
        return const Ok(null);
      });

  @override
  Future<Result<void>> clear(String currencyCode) => guardStorage('wallet.clear', () async {
    await (_db.delete(_db.appMeta)..where((m) => m.key.equals('$_prefix$currencyCode'))).go();
    return const Ok(null);
  });
}
