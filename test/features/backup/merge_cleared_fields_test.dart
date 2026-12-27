import 'dart:convert';

import 'package:drift/native.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/result/result.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/backup/data/json_backup_service.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';

T ok<T>(Result<T> r) => switch (r) {
  Ok(:final value) => value,
  Err(:final failure) => throw StateError('$failure ${failure.message}'),
};

class _Clock extends Clock {
  _Clock(this.current);
  DateTime current;
  @override
  DateTime now() => current;
}

class _Device {
  _Device() : db = AppDatabase(NativeDatabase.memory()) {
    final ids = IdGenerator();
    accounts = DriftAccountRepository(db, clock, ids);
    txs = DriftTransactionRepository(db, clock, ids, DriftCounterpartyRepository(db, clock, ids));
    backup = JsonBackupService(db, clock);
  }

  final clock = _Clock(DateTime(2026, 3, 1, 9));
  final AppDatabase db;
  late final DriftAccountRepository accounts;
  late final DriftTransactionRepository txs;
  late final JsonBackupService backup;

  Future<Account> account(String name) async => ok(
    await accounts.save(
      Account(
        id: '',
        name: name,
        type: AccountType.checking,
        currencyCode: 'DOP',
        openingBalanceMinor: 0,
        openingDate: DateTime(2026, 1),
        institution: 'Banco',
        last4: '1234',
      ),
    ),
  );
}

/// Two devices share data through a backup file; the phone keeps editing and
/// the second backup is merged on the computer.
void main() {
  late _Device phone;
  late _Device pc;
  setUp(() {
    phone = _Device();
    pc = _Device();
  });
  tearDown(() async {
    await phone.db.close();
    await pc.db.close();
  });

  Future<void> share({String Function(String json)? change}) async {
    var json = await phone.backup.exportJson();
    if (change != null) json = change(json);
    final summary = ok(await pc.backup.import(json));
    expect(summary, isNotNull);
  }

  void later(int days) {
    phone.clock.current = phone.clock.current.add(Duration(days: days));
    pc.clock.current = pc.clock.current.add(Duration(days: days));
  }

  Future<TransactionEntry> expense(Account a) async => ok(
    await phone.txs.save(
      TransactionDraft(
        kind: TransactionKind.expense,
        accountId: a.id,
        amountMinor: 500,
        occurredAt: DateTime(2026, 3, 1, 9),
        note: 'nota',
        paymentMethod: PaymentMethod.cash,
        counterpartyName: 'Colmado',
      ),
    ),
  );

  test('fields emptied on the newer side are emptied by the merge', () async {
    final a = await phone.account('Uno');
    final tx = await expense(a);
    await share();
    later(1);
    ok(
      await phone.txs.save(
        TransactionDraft(
          id: tx.id,
          kind: TransactionKind.expense,
          accountId: a.id,
          amountMinor: 700,
          occurredAt: DateTime(2026, 3, 1, 9),
        ),
      ),
    );
    ok(await phone.accounts.save(a.copyWith(institution: null, last4: null)));
    await share();

    final merged = (await pc.txs.getById(tx.id))!;
    expect(merged.amountMinor, 700);
    expect(merged.note, isNull);
    expect(merged.paymentMethod, isNull);
    expect(merged.counterpartyName, isNull);
    final account = (await pc.accounts.watchAccount(a.id).first)!.account;
    expect(account.institution, isNull);
    expect(account.last4, isNull);
  });

  test('a movement undeleted on the newer side comes back', () async {
    final a = await phone.account('Uno');
    final tx = await expense(a);
    ok(await phone.txs.delete(tx.id));
    // The computer needs live data to merge, not restore.
    await expense(a);
    await share();
    expect(await pc.txs.getById(tx.id), isNull);
    later(1);
    ok(await phone.txs.restore(tx.id));
    await share();
    expect(await pc.txs.getById(tx.id), isNotNull);
  });

  test('a transfer turned into an expense merges', () async {
    final a = await phone.account('Uno');
    final b = await phone.account('Dos');
    final tx = ok(
      await phone.txs.save(
        TransactionDraft(
          kind: TransactionKind.transfer,
          accountId: a.id,
          toAccountId: b.id,
          amountMinor: 500,
          occurredAt: DateTime(2026, 3, 1, 9),
        ),
      ),
    );
    await share();
    later(1);
    ok(
      await phone.txs.save(
        TransactionDraft(
          id: tx.id,
          kind: TransactionKind.expense,
          accountId: a.id,
          amountMinor: 500,
          occurredAt: DateTime(2026, 3, 1, 9),
        ),
      ),
    );
    await share();
    expect((await pc.txs.getById(tx.id))!.kind, TransactionKind.expense);
  });

  test('a column the file does not carry keeps its local value', () async {
    final a = await phone.account('Uno');
    final tx = await expense(a);
    await share();
    later(1);
    ok(
      await phone.txs.save(
        TransactionDraft(
          id: tx.id,
          kind: TransactionKind.expense,
          accountId: a.id,
          amountMinor: 700,
          occurredAt: DateTime(2026, 3, 1, 9),
        ),
      ),
    );
    // As written by a version that did not know the column.
    await share(
      change: (json) {
        final file = jsonDecode(json) as Map<String, dynamic>;
        final rows = (file['tables'] as Map<String, dynamic>)['transactions'] as List<dynamic>;
        for (final r in rows) {
          (r as Map<String, dynamic>).remove('note');
        }
        return jsonEncode(file);
      },
    );
    final merged = (await pc.txs.getById(tx.id))!;
    expect(merged.amountMinor, 700);
    expect(merged.note, 'nota');
  });
}
