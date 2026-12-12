import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:finan_app/app/app.dart';
import 'package:finan_app/app/router.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/privacy/privacy_mode.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/core/widgets/amount_text.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/loans/domain/loan_terms_extra.dart';
import 'package:finan_app/features/savings/data/drift_savings_repository.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../loans/data/loan_fixture.dart';

/// Real in-memory DB (through the loan fixture), fake clock on 2026-12-10.
class _Harness {
  _Harness(this.tester) : f = LoanFixture(DateTime(2026, 12, 10, 8)) {
    savings = DriftSavingsRepository(f.db, f.clock, IdGenerator());
  }

  final WidgetTester tester;
  final LoanFixture f;
  late final DriftSavingsRepository savings;

  Future<T> query<T>(Future<T> Function() body) async {
    T? value;
    var done = false;
    body().then((v) {
      value = v;
      done = true;
    }).ignore();
    for (var i = 0; i < 50 && !done; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(done, isTrue);
    return value as T;
  }

  /// Savings account holding [balance] (its opening balance).
  Future<Account> savingsAccount({int balance = 600000, SavingsKind? kind}) async {
    final acc = ok(
      await query(
        () => f.accounts.save(
          Account(
            id: '',
            name: 'Ahorro',
            type: AccountType.savings,
            currencyCode: 'DOP',
            openingBalanceMinor: balance,
            openingDate: DateTime(2026, 1),
          ),
        ),
      ),
    );
    if (kind != null) {
      ok(
        await query(
          () => savings.saveProfile(
            SavingsProfileDraft(
              accountId: acc.id,
              institution: SavingsInstitution.bank,
              kind: kind,
              compounding: Compounding.monthly,
              lockedUntil: kind == SavingsKind.programmed ? '2027-03-01' : null,
              initialRateBp: 600,
              initialRateFrom: '2026-01-01',
            ),
          ),
        ),
      );
    }
    return acc;
  }

  Future<void> pledge(String accountId, int amount, {String name = 'Préstamo casa'}) async {
    ok(
      await query(
        () => f.repo.create(
          f
              .draft(name: name)
              .copyWith(
                guarantees: [LoanGuaranteeDraft(accountId: accountId, amountMinor: amount)],
              ),
        ),
      ),
    );
  }

  Future<void> mount() async {
    tester.view.physicalSize = const Size(500, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(f.db),
          clockProvider.overrideWithValue(f.clock),
        ],
        child: const FinanApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(FinanApp)));

  Future<void> go(String location) async {
    unawaited(container.read(routerProvider).push(location));
    await tester.pumpAndSettle();
  }

  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<int> txCount() async => (await query(f.allTransactions)).length;

  Future<void> dispose() async {
    await tester.pumpWidget(const SizedBox());
    var closed = false;
    f.close().then((_) => closed = true).ignore();
    for (var i = 0; i < 50 && !closed; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(closed, isTrue);
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const guaranteeText = 'Esta cuenta respalda un préstamo';

  testWidgets('gasto bajo lo comprometido avisa; Cancelar no guarda, Registrar igual guarda', (
    tester,
  ) async {
    final h = _Harness(tester);
    final acc = await h.savingsAccount();
    await h.pledge(acc.id, 500000);
    await h.mount();
    await h.go(Routes.newTransaction(accountId: acc.id));

    await tester.enterText(find.widgetWithText(TextField, 'Monto'), '2000');
    await h.tap(find.text('Guardar'));
    expect(find.textContaining(guaranteeText), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(await h.txCount(), 0);

    await h.tap(find.text('Guardar'));
    await tester.tap(find.text('Registrar igual'));
    await tester.pumpAndSettle();
    expect(await h.txCount(), 1);
    await h.dispose();
  });

  testWidgets('gasto que deja el saldo sobre lo comprometido no avisa', (tester) async {
    final h = _Harness(tester);
    final acc = await h.savingsAccount();
    await h.pledge(acc.id, 500000);
    await h.mount();
    await h.go(Routes.newTransaction(accountId: acc.id));

    await tester.enterText(find.widgetWithText(TextField, 'Monto'), '500');
    await h.tap(find.text('Guardar'));
    expect(find.text('Registrar igual'), findsNothing);
    expect(await h.txCount(), 1);
    await h.dispose();
  });

  testWidgets('cuenta bloqueada y en garantía: un solo diálogo con ambos motivos', (tester) async {
    final h = _Harness(tester);
    final acc = await h.savingsAccount(kind: SavingsKind.contributions);
    await h.pledge(acc.id, 500000);
    await h.mount();
    await h.go(Routes.newTransaction(accountId: acc.id));

    await tester.enterText(find.widgetWithText(TextField, 'Monto'), '2000');
    await h.tap(find.text('Guardar'));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Esta cuenta es de aportaciones. ¿Registrar igual?'), findsOneWidget);
    expect(find.textContaining(guaranteeText), findsOneWidget);
    await tester.tap(find.text('Registrar igual'));
    await tester.pumpAndSettle();
    expect(await h.txCount(), 1);
    await h.dispose();
  });

  testWidgets('cuenta bloqueada y en garantía: Cancelar en el diálogo combinado no guarda', (
    tester,
  ) async {
    final h = _Harness(tester);
    final acc = await h.savingsAccount(kind: SavingsKind.contributions);
    await h.pledge(acc.id, 500000);
    await h.mount();
    await h.go(Routes.newTransaction(accountId: acc.id));

    await tester.enterText(find.widgetWithText(TextField, 'Monto'), '2000');
    await h.tap(find.text('Guardar'));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining(guaranteeText), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(await h.txCount(), 0);
    await h.dispose();
  });

  testWidgets('detalle: comprometido, disponible y nombre del préstamo; oculto en privacidad', (
    tester,
  ) async {
    final h = _Harness(tester);
    final acc = await h.savingsAccount();
    await h.pledge(acc.id, 500000);
    await h.mount();
    await h.go(Routes.account(acc.id));

    expect(find.text('Comprometido en garantía'), findsOneWidget);
    expect(find.text('Disponible'), findsOneWidget);
    expect(find.textContaining('Préstamo casa'), findsOneWidget);
    Finder amount(int minor) => find.byWidgetPredicate((w) => w is AmountText && w.minor == minor);
    expect(amount(500000), findsOneWidget);
    expect(amount(100000), findsOneWidget);

    h.container.read(privacyModeProvider.notifier).toggle();
    await tester.pumpAndSettle();
    final money = RegExp(r'\d\.\d\d');
    expect(
      find.descendant(
        of: find.byWidgetPredicate((w) => w is AmountText && w.minor == 100000),
        matching: find.textContaining(money),
      ),
      findsNothing,
    );
    await h.dispose();
  });

  testWidgets('sin garantía, el detalle no muestra comprometido', (tester) async {
    final h = _Harness(tester);
    final acc = await h.savingsAccount();
    await h.mount();
    await h.go(Routes.account(acc.id));
    expect(find.text('Comprometido en garantía'), findsNothing);
    await h.dispose();
  });
}
