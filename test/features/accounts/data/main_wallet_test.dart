import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DriftAccountRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = DriftAccountRepository(db, const Clock(), IdGenerator());
  });
  tearDown(() => db.close());

  Future<String> add(
    String name, {
    AccountType type = AccountType.cash,
    String currency = 'DOP',
  }) async {
    final r = await repo.save(
      Account(
        id: '',
        name: name,
        type: type,
        currencyCode: currency,
        openingBalanceMinor: 0,
        openingDate: DateTime(2026, 1),
      ),
    );
    return (r as Ok<Account>).value.id;
  }

  /// Names of the main wallets.
  Future<Set<String>> mains() async => {
    for (final a in await repo.watchAccounts(includeArchived: true).first)
      if (a.account.isMainWallet) a.account.name,
  };

  test('there is one per currency, and the order of accounts stays', () async {
    await add('Banco', type: AccountType.checking);
    final box = await add('Caja');
    final wallet = await add('Cartera');
    final usd = await add('Dólares', currency: 'USD');
    await repo.setMainWallet(box, main: true);
    await repo.setMainWallet(usd, main: true);
    await repo.setMainWallet(wallet, main: true);
    expect(await mains(), {'Cartera', 'Dólares'});
    expect(
      [for (final a in await repo.watchAccounts().first) a.account.name],
      ['Banco', 'Caja', 'Cartera', 'Dólares'],
    );

    await repo.setMainWallet(wallet, main: false);
    expect(await mains(), {'Dólares'});
  });

  test('both the new and the old one are marked to upload', () async {
    final box = await add('Caja');
    final wallet = await add('Cartera');
    final other = await add('Otra');
    await repo.setMainWallet(box, main: true);
    await db.customStatement('UPDATE accounts SET sync_state = 0');
    await repo.setMainWallet(wallet, main: true);
    final state = {for (final r in await db.select(db.accounts).get()) r.id: r.syncState};
    expect(state, {box: 1, wallet: 1, other: 0});
  });

  test('two main ones from two devices are settled by choosing again', () async {
    final box = await add('Caja');
    await add('Cartera');
    await db.customStatement('UPDATE accounts SET sort_order = 1');
    await repo.setMainWallet(box, main: true);
    expect(await mains(), {'Caja'});
  });

  test('only a live, active cash account can be one', () async {
    final bank = await add('Banco', type: AccountType.checking);
    final old = await add('Vieja');
    await repo.setArchived(old, archived: true);
    for (final id in [bank, old, 'nope']) {
      expect(await repo.setMainWallet(id, main: true), isA<Err<void>>());
    }
    expect(await mains(), isEmpty);
  });
}
