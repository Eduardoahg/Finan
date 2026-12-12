import 'package:drift/drift.dart';

import '../../../core/db/app_database.dart';
import '../../../core/db/repository_guard.dart';
import '../../../core/result/result.dart';
import '../../../core/utils/clock.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/id_generator.dart';
import '../domain/account.dart';
import '../domain/account_repository.dart';
import '../domain/account_validator.dart';

class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository(this._db, this._clock, this._ids);

  final AppDatabase _db;
  final Clock _clock;
  final IdGenerator _ids;

  /// Balance = opening + income − expense − transfers out + transfers in
  /// + adjustments. Static SQL; values are bound as parameters.
  static const String _balanceSelect = '''
SELECT a.*,
  a.opening_balance_minor
  + COALESCE((
      SELECT SUM(CASE t.kind
        WHEN 'income' THEN t.amount_minor
        WHEN 'expense' THEN -t.amount_minor
        WHEN 'transfer' THEN -t.amount_minor
        ELSE t.amount_minor END)
      FROM transactions t
      WHERE t.account_id = a.id AND t.deleted_at IS NULL), 0)
  + COALESCE((
      SELECT SUM(t.to_amount_minor)
      FROM transactions t
      WHERE t.to_account_id = a.id AND t.kind = 'transfer'
        AND t.deleted_at IS NULL), 0)
  AS balance_minor
FROM accounts a
''';

  @override
  Stream<List<AccountWithBalance>> watchAccounts({
    bool includeArchived = false,
    bool includeLoanAccounts = false,
  }) {
    return _db
        .customSelect(
          '$_balanceSelect'
          'WHERE a.deleted_at IS NULL AND (?1 = 1 OR a.is_archived = 0) '
          "AND (?2 = 1 OR a.type NOT IN ('loanPayable', 'loanReceivable')) "
          'ORDER BY a.sort_order, a.name COLLATE NOCASE',
          variables: [Variable.withBool(includeArchived), Variable.withBool(includeLoanAccounts)],
          readsFrom: {_db.accounts, _db.transactions},
        )
        .watch()
        .map((rows) => rows.map(_mapBalanceRow).toList(growable: false));
  }

  @override
  Stream<AccountWithBalance?> watchAccount(String id) {
    return _db
        .customSelect(
          '${_balanceSelect}WHERE a.id = ?1 AND a.deleted_at IS NULL',
          variables: [Variable.withString(id)],
          readsFrom: {_db.accounts, _db.transactions},
        )
        .watchSingleOrNull()
        .map((row) => row == null ? null : _mapBalanceRow(row));
  }

  AccountWithBalance _mapBalanceRow(QueryRow row) => AccountWithBalance(
    account: mapAccountRow(_db.accounts.map(row.data)),
    balanceMinor: row.read<int>('balance_minor'),
  );

  static Account mapAccountRow(AccountRow r) => Account(
    id: r.id,
    name: r.name,
    type: AccountType.values.byName(r.type),
    currencyCode: r.currencyCode,
    openingBalanceMinor: r.openingBalanceMinor,
    openingDate: LocalDates.parse(r.openingDate),
    creditLimitMinor: r.creditLimitMinor,
    statementDay: r.statementDay,
    paymentDueDay: r.paymentDueDay,
    institution: r.institution,
    last4: r.last4,
    colorToken: r.colorToken,
    icon: r.icon,
    includeInNetWorth: r.includeInNetWorth,
    isArchived: r.isArchived,
    sortOrder: r.sortOrder,
  );

  @override
  Future<Result<Account>> save(Account input) => guardStorage('account.save', () async {
    final account = input.copyWith(
      name: input.name.trim(),
      institution: _blankToNull(input.institution),
      last4: _blankToNull(input.last4),
    );
    final errors = AccountValidator.validate(account);
    if (errors.isNotEmpty) return Err(ValidationFailure(errors));

    final now = _clock.nowUtcMs();
    return _db.transaction(() async {
      if (account.id.isEmpty) {
        final created = account.copyWith(id: _ids.next());
        await _db
            .into(_db.accounts)
            .insert(_toCompanion(created).copyWith(createdAt: Value(now), updatedAt: Value(now)));
        return Ok(created);
      }

      final existing = await (_db.select(
        _db.accounts,
      )..where((a) => a.id.equals(account.id) & a.deletedAt.isNull())).getSingleOrNull();
      if (existing == null) return const Err(NotFoundFailure());
      if (existing.currencyCode != account.currencyCode && await _hasTransactions(account.id)) {
        return const Err(
          ValidationFailure({
            'currency': 'No se puede cambiar la moneda de una cuenta con movimientos',
          }),
        );
      }
      await (_db.update(_db.accounts)..where((a) => a.id.equals(account.id))).write(
        _toCompanion(account).copyWith(updatedAt: Value(now), syncState: const Value(1)),
      );
      return Ok(account);
    });
  });

  @override
  Future<Result<void>> setArchived(String id, {required bool archived}) =>
      guardStorage('account.archive', () async {
        final count =
            await (_db.update(
              _db.accounts,
            )..where((a) => a.id.equals(id) & a.deletedAt.isNull())).write(
              AccountsCompanion(
                isArchived: Value(archived),
                updatedAt: Value(_clock.nowUtcMs()),
                syncState: const Value(1),
              ),
            );
        return count == 0 ? const Err(NotFoundFailure()) : const Ok(null);
      });

  @override
  Future<Result<void>> delete(String id) => guardStorage('account.delete', () async {
    return _db.transaction(() async {
      if (await _hasTransactions(id)) {
        return const Err(
          ValidationFailure({
            'account': 'La cuenta tiene movimientos. Puedes archivarla en su lugar',
          }),
        );
      }
      if (await _hasGoals(id)) {
        return const Err(
          ValidationFailure({
            'account': 'La cuenta tiene metas de ahorro. Bórralas o archiva la cuenta en su lugar',
          }),
        );
      }
      if (await _paysCertificateInterest(id)) {
        return const Err(
          ValidationFailure({
            'account':
                'La cuenta recibe el interés de un certificado. Cambia la cuenta de pago primero',
          }),
        );
      }
      final now = _clock.nowUtcMs();
      final count =
          await (_db.update(
            _db.accounts,
          )..where((a) => a.id.equals(id) & a.deletedAt.isNull())).write(
            AccountsCompanion(
              deletedAt: Value(now),
              updatedAt: Value(now),
              syncState: const Value(1),
            ),
          );
      if (count == 0) return const Err(NotFoundFailure());
      // The savings profile and its rates go with the account.
      await (_db.update(
        _db.savingsProfiles,
      )..where((p) => p.accountId.equals(id) & p.deletedAt.isNull())).write(
        SavingsProfilesCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          syncState: const Value(1),
        ),
      );
      await (_db.update(
        _db.savingsRates,
      )..where((r) => r.accountId.equals(id) & r.deletedAt.isNull())).write(
        SavingsRatesCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
          syncState: const Value(1),
        ),
      );
      return const Ok(null);
    });
  });

  /// A live certificate profile pays its interest to [accountId].
  Future<bool> _paysCertificateInterest(String accountId) async =>
      await (_db.select(_db.savingsProfiles)
            ..where(
              (p) =>
                  p.payoutAccountId.equals(accountId) &
                  p.payout.equals('account') &
                  p.deletedAt.isNull(),
            )
            ..limit(1))
          .getSingleOrNull() !=
      null;

  Future<bool> _hasGoals(String accountId) async =>
      await (_db.select(_db.savingsGoals)
            ..where((g) => g.accountId.equals(accountId) & g.deletedAt.isNull())
            ..limit(1))
          .getSingleOrNull() !=
      null;

  Future<bool> _hasTransactions(String accountId) async {
    final t = _db.transactions;
    final countExp = t.id.count();
    final query = _db.selectOnly(t)
      ..addColumns([countExp])
      ..where(
        t.deletedAt.isNull() & (t.accountId.equals(accountId) | t.toAccountId.equals(accountId)),
      );
    final count = await query.map((row) => row.read(countExp)).getSingle();
    return (count ?? 0) > 0;
  }

  AccountsCompanion _toCompanion(Account a) => AccountsCompanion(
    id: Value(a.id),
    name: Value(a.name),
    type: Value(a.type.name),
    currencyCode: Value(a.currencyCode),
    openingBalanceMinor: Value(a.openingBalanceMinor),
    openingDate: Value(LocalDates.format(a.openingDate)),
    creditLimitMinor: Value(a.creditLimitMinor),
    statementDay: Value(a.statementDay),
    paymentDueDay: Value(a.paymentDueDay),
    institution: Value(a.institution),
    last4: Value(a.last4),
    colorToken: Value(a.colorToken),
    icon: Value(a.icon),
    includeInNetWorth: Value(a.includeInNetWorth),
    isArchived: Value(a.isArchived),
    sortOrder: Value(a.sortOrder),
  );

  static String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
