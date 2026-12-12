import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/recurring/upcoming_providers.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../loans/data/loan_fixture.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('a loan without payment account is listed but moves no account', () async {
    final f = LoanFixture(DateTime(2026, 12, 10, 9));
    final pay = await f.newAccount('DOP');
    final withAccount = ok(await f.repo.create(f.draft(paymentAccountId: pay.id, name: 'Banco')));
    final withoutAccount = ok(await f.repo.create(f.draft(name: 'Tío')));

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(f.db),
        clockProvider.overrideWithValue(f.clock),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await f.close();
    });
    container
      ..listen(upcomingOccurrencesProvider, (_, _) {})
      ..listen(upcomingProjectionProvider, (_, _) {});
    // Inputs load in any order: wait until the paying loan has movements.
    for (var i = 0; i < 200; i++) {
      final schedule = container.read(upcomingLoanScheduleProvider);
      if (container.read(upcomingProjectionProvider) != null &&
          (schedule?.movements.isNotEmpty ?? false)) {
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }

    final items = container.read(upcomingOccurrencesProvider).whereType<UpcomingInstallmentItem>();
    expect(items.map((e) => e.loan.id).toSet(), {withAccount.id, withoutAccount.id});
    final schedule = container.read(upcomingLoanScheduleProvider)!;
    expect(schedule.movements, isNotEmpty);
    expect(
      schedule.movements.where(
        (m) => m.accountId == withoutAccount.accountId || m.toAccountId == withoutAccount.accountId,
      ),
      isEmpty,
    );
    expect(schedule.withoutRate, isEmpty);
    final projection = container.read(upcomingProjectionProvider)!;
    expect(projection.containsKey(withoutAccount.accountId), isFalse);
  });

  test('an interest-only loan appears in Próximos with its interest', () async {
    final f = LoanFixture(DateTime(2026, 12, 10, 9));
    final pay = await f.newAccount('DOP');
    final loan = ok(
      await f.repo.create(
        f.draft(
          paymentAccountId: pay.id,
          principal: 1000000,
          rateBp: 24000,
          method: InterestMethod.interestOnly,
          termCount: null,
          name: 'Rédito',
        ),
      ),
    );
    expect(loan.termCount, isNull);

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(f.db),
        clockProvider.overrideWithValue(f.clock),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await f.close();
    });
    container
      ..listen(upcomingOccurrencesProvider, (_, _) {})
      ..listen(upcomingProjectionProvider, (_, _) {});
    for (var i = 0; i < 200; i++) {
      final schedule = container.read(upcomingLoanScheduleProvider);
      if (container.read(upcomingProjectionProvider) != null &&
          (schedule?.movements.isNotEmpty ?? false)) {
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }

    final items = container.read(upcomingOccurrencesProvider).whereType<UpcomingInstallmentItem>();
    expect(items.map((e) => e.loan.id), contains(loan.id));
    final schedule = container.read(upcomingLoanScheduleProvider)!;
    final mine = schedule.movements.where((m) => m.loanId == loan.id).toList();
    expect(mine, isNotEmpty);
    expect(mine.map((m) => m.kind).toSet(), {TransactionKind.expense});
    expect(mine.first.amountMinor, 200000);
  });
}
