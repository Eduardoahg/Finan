import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/app/app.dart';
import 'package:finan_app/app/router.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/privacy/privacy_mode.dart';
import 'package:finan_app/core/theme/app_theme.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/core/widgets/form_fields.dart';
import 'package:finan_app/core/widgets/icon_picker.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/goals/data/drift_goal_repository.dart';
import 'package:finan_app/features/goals/domain/goal.dart';
import 'package:finan_app/features/loans/data/drift_loan_repository.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/domain/loan_terms_extra.dart';
import 'package:finan_app/features/savings/data/drift_savings_repository.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:finan_app/features/transactions/presentation/transaction_detail_panel.dart';
import 'package:finan_app/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../loans/data/loan_fixture.dart' show FakeClock, ok;

const _goalOwned = 'Este movimiento pertenece a una meta. Se modifica desde la meta.';

/// Real in-memory DB, fake clock on 2026-12-10.
class _Harness {
  _Harness(this.tester) {
    db = AppDatabase(NativeDatabase.memory());
    final ids = IdGenerator();
    accounts = DriftAccountRepository(db, clock, ids);
    savings = DriftSavingsRepository(db, clock, ids);
    txs = DriftTransactionRepository(db, clock, ids, DriftCounterpartyRepository(db, clock, ids));
    goals = DriftGoalRepository(db, clock, ids, txs);
  }

  final WidgetTester tester;
  final FakeClock clock = FakeClock(DateTime(2026, 12, 10, 8));
  late final AppDatabase db;
  late final DriftAccountRepository accounts;
  late final DriftSavingsRepository savings;
  late final DriftTransactionRepository txs;
  late final DriftGoalRepository goals;

  /// Runs a DB call while pumping the fake clock until it completes.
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

  Future<Account> account(
    String name, {
    AccountType type = AccountType.savings,
    int opening = 0,
    String currency = 'DOP',
  }) async => ok(
    await query(
      () => accounts.save(
        Account(
          id: '',
          name: name,
          type: type,
          currencyCode: currency,
          openingBalanceMinor: opening,
          openingDate: DateTime(2026, 1, 1),
        ),
      ),
    ),
  );

  Future<Goal> goal(
    Account a, {
    String name = 'Viaje',
    int target = 100000,
    String startOn = '2026-12-01',
    String? deadline = '2027-06-30',
  }) async => ok(
    await query(
      () => goals.save(
        GoalDraft(
          name: name,
          targetMinor: target,
          currencyCode: a.currencyCode,
          accountId: a.id,
          startOn: startOn,
          deadline: deadline,
        ),
      ),
    ),
  );

  Future<void> mount({Size size = const Size(500, 3200)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(clock),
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

  Future<void> dispose() async {
    await tester.pumpWidget(const SizedBox());
    var closed = false;
    db.close().then((_) => closed = true).ignore();
    for (var i = 0; i < 50 && !closed; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(closed, isTrue);
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('la plantilla navideña prellena nombre y 15 de diciembre', (tester) async {
    final h = _Harness(tester);
    await h.account('Ahorro');
    await h.mount();
    await h.go(Routes.newGoal);

    await h.tap(find.widgetWithText(ActionChip, 'Ahorro navideño'));
    final name = tester.widget<TextField>(find.widgetWithText(TextField, 'Nombre'));
    expect(name.controller!.text, 'Ahorro navideño');
    // Today is 2026-12-10: fewer than 30 days to Dec 15, so next year.
    expect(find.text('15 dic 2027'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Objetivo'), '20000');
    await h.tap(find.text('Crear meta'));

    final rows = await h.query(() => h.db.select(h.db.savingsGoals).get());
    expect(rows, hasLength(1));
    expect(rows.single.name, 'Ahorro navideño');
    expect(rows.single.deadline, '2027-12-15');
    expect(rows.single.targetMinor, 2000000);
    expect(rows.single.icon, 'christmas');
    await h.dispose();
  });

  testWidgets('una meta toma el icono elegido, también desde la plantilla', (tester) async {
    final h = _Harness(tester);
    await h.account('Ahorro');
    await h.mount();
    await h.go(Routes.newGoal);
    await h.tap(find.widgetWithText(ActionChip, 'Ahorro navideño'));
    // The template's old key is shown as the party icon of the catalog.
    expect(find.descendant(of: find.byType(IconField), matching: find.text('Fiesta')), findsOne);

    await tester.enterText(find.widgetWithText(TextField, 'Objetivo'), '20000');
    await h.tap(find.byType(IconField));
    await h.tap(find.byTooltip('Viajes'));
    await h.tap(find.text('Crear meta'));

    final rows = await h.query(() => h.db.select(h.db.savingsGoals).get());
    expect(rows.single.icon, 'travel');
    await h.dispose();
  });

  testWidgets('aportar desde otra cuenta muestra progreso e historial', (tester) async {
    final h = _Harness(tester);
    final savings = await h.account('Ahorro');
    await h.account('Corriente', type: AccountType.checking, opening: 1000000);
    final g = await h.goal(savings);
    await h.mount();
    await h.go(Routes.goal(g.id));

    expect(find.text('0 % ahorrado'), findsOneWidget);
    await h.tap(find.widgetWithText(FilledButton, 'Aportar'));
    expect(find.text('Corriente · DOP'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('goal-money-amount')), '500');
    await h.tap(find.text('Guardar'));

    expect(find.text('50 % ahorrado'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsWidgets);
    expect(find.text('Aporte'), findsOneWidget);
    final contributions = await h.query(() => h.db.select(h.db.goalContributions).get());
    expect(contributions.single.amountMinor, 50000);
    expect(contributions.single.transactionId, isNotNull);
    await h.dispose();
  });

  testWidgets('aporte entre monedas guarda lo que llega a la cuenta de la meta', (tester) async {
    final h = _Harness(tester);
    final savings = await h.account('Ahorro');
    await h.account('Dólares', type: AccountType.checking, opening: 100000, currency: 'USD');
    final g = await h.goal(savings);
    await h.mount();
    await h.go(Routes.goal(g.id));

    await h.tap(find.widgetWithText(FilledButton, 'Aportar'));
    // Contributions cannot be dated before the goal's start.
    expect(tester.widget<DateField>(find.byType(DateField)).firstDate, DateTime(2026, 12, 1));
    await tester.enterText(find.byKey(const ValueKey('goal-money-amount')), '10');
    await tester.enterText(find.byKey(const ValueKey('goal-money-to-amount')), '600');
    await tester.enterText(find.byKey(const ValueKey('goal-money-rate')), '60');
    await h.tap(find.text('Guardar'));

    final c = await h.query(() => h.db.select(h.db.goalContributions).getSingle());
    expect(c.amountMinor, 60000);
    final tx = await h.query(
      () =>
          (h.db.select(h.db.transactions)..where((t) => t.id.equals(c.transactionId!))).getSingle(),
    );
    expect(tx.amountMinor, 1000);
    expect(tx.currencyCode, 'USD');
    expect(tx.toAmountMinor, 60000);
    expect(find.text('60 % ahorrado'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('a un ritmo muy bajo muestra "más de 50 años"', (tester) async {
    final h = _Harness(tester);
    final savings = await h.account('Ahorro', opening: 100);
    ok(
      await h.query(
        () => h.savings.saveProfile(
          SavingsProfileDraft(
            accountId: savings.id,
            institution: SavingsInstitution.bank,
            kind: SavingsKind.demand,
            compounding: Compounding.monthly,
            initialRateBp: 100,
            initialRateFrom: '2026-01-01',
          ),
        ),
      ),
    );
    final g = await h.goal(savings, target: 100000000, deadline: null);
    ok(await h.query(() => h.goals.assign(g.id, 100, '2026-12-05')));
    await h.mount();
    await h.go(Routes.goal(g.id));

    expect(find.text('A este ritmo tardarías más de 50 años'), findsOneWidget);
    expect(find.text('Con intereses estimados tardarías más de 50 años'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('meta archivada: sin aviso de respaldo ni borrado del historial', (tester) async {
    final h = _Harness(tester);
    final savings = await h.account('Ahorro', opening: 100000);
    final checking = await h.account('Corriente', type: AccountType.checking);
    final g = await h.goal(savings);
    ok(await h.query(() => h.goals.assign(g.id, 50000, '2026-12-05')));
    ok(
      await h.query(
        () => h.txs.save(
          TransactionDraft(
            kind: TransactionKind.transfer,
            accountId: savings.id,
            toAccountId: checking.id,
            amountMinor: 80000,
            occurredAt: DateTime(2026, 12, 6, 12),
          ),
        ),
      ),
    );
    ok(await h.query(() => h.goals.setArchived(g.id, archived: true)));
    await h.mount();
    await h.go(Routes.goal(g.id));

    expect(find.text('para respaldar tus metas'), findsNothing);
    final delete = tester.widget<IconButton>(find.widgetWithIcon(IconButton, Icons.delete_outline));
    expect(delete.onPressed, isNull);
    expect(find.text('Aportar'), findsNothing);
    await h.dispose();
  });

  testWidgets('en Movimientos un aporte no se borra deslizando', (tester) async {
    final h = _Harness(tester);
    final savings = await h.account('Ahorro');
    final checking = await h.account('Corriente', type: AccountType.checking, opening: 1000000);
    final g = await h.goal(savings);
    ok(
      await h.query(
        () => h.goals.deposit(
          g.id,
          fromAccountId: checking.id,
          amountMinor: 30000,
          occurredOn: '2026-12-05',
        ),
      ),
    );
    final plain = ok(
      await h.query(
        () => h.txs.save(
          TransactionDraft(
            kind: TransactionKind.transfer,
            accountId: checking.id,
            toAccountId: savings.id,
            amountMinor: 1000,
            occurredAt: DateTime(2026, 12, 6, 12),
          ),
        ),
      ),
    );
    final txId = (await h.query(() => h.db.select(h.db.goalContributions).getSingle()))
        .transactionId!;
    await h.mount();
    await h.tap(find.text('Movimientos').last);

    expect(tester.widget<Dismissible>(find.byKey(ValueKey(txId))).direction, DismissDirection.none);
    expect(
      tester.widget<Dismissible>(find.byKey(ValueKey(plain.id))).direction,
      DismissDirection.endToStart,
    );
    await h.dispose();
  });

  testWidgets('la meta atrasada muestra chip con icono y el ritmo sugerido', (tester) async {
    final h = _Harness(tester);
    final savings = await h.account('Ahorro');
    await h.goal(savings, startOn: '2026-01-01', deadline: '2027-06-30');
    await h.mount();
    await h.go(Routes.goals);

    final chip = find.ancestor(of: find.text('Atrasada'), matching: find.byType(Chip));
    expect(chip, findsOneWidget);
    expect(find.descendant(of: chip, matching: find.byType(Icon)), findsOneWidget);
    expect(find.text('Ritmo sugerido'), findsOneWidget);
    expect(find.text('Fecha límite: 30 jun 2027'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('con fecha pasada muestra "Fecha pasada", no "Atrasada"', (tester) async {
    final h = _Harness(tester);
    final savings = await h.account('Ahorro');
    await h.goal(savings, startOn: '2026-01-01', deadline: '2026-11-30');
    await h.mount();
    await h.go(Routes.goals);

    expect(find.text('Fecha pasada'), findsOneWidget);
    expect(find.text('Atrasada'), findsNothing);
    await h.dispose();
  });

  testWidgets('con cuenta con tasa aparece "con intereses estimados llegas el"', (tester) async {
    final h = _Harness(tester);
    final savings = await h.account('Ahorro');
    ok(
      await h.query(
        () => h.savings.saveProfile(
          SavingsProfileDraft(
            accountId: savings.id,
            institution: SavingsInstitution.bank,
            kind: SavingsKind.demand,
            compounding: Compounding.monthly,
            initialRateBp: 600,
            initialRateFrom: '2026-01-01',
          ),
        ),
      ),
    );
    final g = await h.goal(savings);
    await h.mount();
    await h.go(Routes.goal(g.id));

    expect(find.text('Ritmo sugerido'), findsOneWidget);
    expect(find.textContaining('Con intereses estimados llegas el'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('retirar más que el progreso muestra el error del campo', (tester) async {
    final h = _Harness(tester);
    final savings = await h.account('Ahorro');
    final checking = await h.account('Corriente', type: AccountType.checking, opening: 1000000);
    final g = await h.goal(savings);
    ok(
      await h.query(
        () => h.goals.deposit(
          g.id,
          fromAccountId: checking.id,
          amountMinor: 30000,
          occurredOn: '2026-12-05',
        ),
      ),
    );
    await h.mount();
    await h.go(Routes.goal(g.id));

    await h.tap(find.widgetWithText(OutlinedButton, 'Retirar'));
    await tester.enterText(find.byKey(const ValueKey('goal-money-amount')), '500');
    await h.tap(find.text('Guardar'));

    expect(find.text('No puedes retirar más de lo ahorrado en la meta'), findsOneWidget);
    final contributions = await h.query(() => h.db.select(h.db.goalContributions).get());
    expect(contributions, hasLength(1));
    await h.dispose();
  });

  testWidgets('retirar de una cuenta bloqueada avisa; Cancelar no guarda nada', (tester) async {
    final h = _Harness(tester);
    final savings = await h.account('Aportaciones');
    final checking = await h.account('Corriente', type: AccountType.checking, opening: 1000000);
    ok(
      await h.query(
        () => h.savings.saveProfile(
          SavingsProfileDraft(
            accountId: savings.id,
            institution: SavingsInstitution.cooperative,
            kind: SavingsKind.contributions,
            compounding: Compounding.monthly,
            initialRateBp: 600,
            initialRateFrom: '2026-01-01',
          ),
        ),
      ),
    );
    final g = await h.goal(savings);
    ok(
      await h.query(
        () => h.goals.deposit(
          g.id,
          fromAccountId: checking.id,
          amountMinor: 30000,
          occurredOn: '2026-12-05',
        ),
      ),
    );
    await h.mount();
    await h.go(Routes.goal(g.id));

    await h.tap(find.widgetWithText(OutlinedButton, 'Retirar'));
    await tester.enterText(find.byKey(const ValueKey('goal-money-amount')), '100');
    await h.tap(find.text('Guardar'));
    expect(find.text('¿Sacar dinero de una cuenta bloqueada?'), findsOneWidget);
    await h.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Cancelar')));
    expect(find.text('¿Sacar dinero de una cuenta bloqueada?'), findsNothing);
    expect(await h.query(() => h.db.select(h.db.goalContributions).get()), hasLength(1));

    await h.tap(find.text('Guardar'));
    await h.tap(find.text('Registrar igual'));
    expect(await h.query(() => h.db.select(h.db.goalContributions).get()), hasLength(2));
    await h.dispose();
  });

  testWidgets('aportar desde una cuenta bloqueada avisa; Cancelar no guarda nada', (tester) async {
    final h = _Harness(tester);
    final trip = await h.account('Ahorro viaje');
    final locked = await h.account('Aportaciones', opening: 1000000);
    ok(
      await h.query(
        () => h.savings.saveProfile(
          SavingsProfileDraft(
            accountId: locked.id,
            institution: SavingsInstitution.cooperative,
            kind: SavingsKind.contributions,
            compounding: Compounding.monthly,
            initialRateBp: 600,
            initialRateFrom: '2026-01-01',
          ),
        ),
      ),
    );
    final g = await h.goal(trip);
    await h.mount();
    await h.go(Routes.goal(g.id));

    await h.tap(find.widgetWithText(FilledButton, 'Aportar'));
    expect(find.text('Aportaciones · DOP'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('goal-money-amount')), '100');
    await h.tap(find.text('Guardar'));
    expect(find.text('¿Sacar dinero de una cuenta bloqueada?'), findsOneWidget);
    await h.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Cancelar')));
    expect(await h.query(() => h.db.select(h.db.goalContributions).get()), isEmpty);

    await h.tap(find.text('Guardar'));
    await h.tap(find.text('Registrar igual'));
    expect(await h.query(() => h.db.select(h.db.goalContributions).get()), hasLength(1));
    await h.dispose();
  });

  testWidgets('retirar de una cuenta en garantía avisa; Cancelar no guarda, Registrar igual sí', (
    tester,
  ) async {
    final h = _Harness(tester);
    final savings = await h.account('Ahorro');
    final checking = await h.account('Corriente', type: AccountType.checking, opening: 1000000);
    final g = await h.goal(savings);
    ok(
      await h.query(
        () => h.goals.deposit(
          g.id,
          fromAccountId: checking.id,
          amountMinor: 30000,
          occurredOn: '2026-12-05',
        ),
      ),
    );
    final ids = IdGenerator();
    final loans = DriftLoanRepository(
      h.db,
      h.clock,
      ids,
      h.txs,
      DriftCounterpartyRepository(h.db, h.clock, ids),
    );
    ok(
      await h.query(
        () => loans.create(
          LoanDraft(
            name: 'Préstamo casa',
            direction: LoanDirection.payable,
            currencyCode: 'DOP',
            principalMinor: 120000,
            interestRateBp: 1200,
            interestMethod: InterestMethod.french,
            termCount: 12,
            frequency: LoanFrequency.monthly,
            startOn: '2026-12-01',
            guarantees: [LoanGuaranteeDraft(accountId: savings.id, amountMinor: 25000)],
          ),
        ),
      ),
    );
    await h.mount();
    await h.go(Routes.goal(g.id));

    await h.tap(find.widgetWithText(OutlinedButton, 'Retirar'));
    await tester.enterText(find.byKey(const ValueKey('goal-money-amount')), '100');
    await h.tap(find.text('Guardar'));
    expect(find.text('¿Sacar dinero que respalda un préstamo?'), findsOneWidget);
    await h.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Cancelar')));
    expect(find.text('¿Sacar dinero que respalda un préstamo?'), findsNothing);
    expect(await h.query(() => h.db.select(h.db.goalContributions).get()), hasLength(1));

    await h.tap(find.text('Guardar'));
    await h.tap(find.text('Registrar igual'));
    expect(await h.query(() => h.db.select(h.db.goalContributions).get()), hasLength(2));
    await h.dispose();
  });

  testWidgets('borrar una cuenta con metas explica por qué no se puede', (tester) async {
    final h = _Harness(tester);
    final savings = await h.account('Ahorro');
    await h.goal(savings);
    await h.mount();
    await h.go(Routes.account(savings.id));

    await h.tap(find.byTooltip('Opciones'));
    await h.tap(find.text('Eliminar').last);
    await h.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Eliminar')));
    final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold).first));
    expect(find.text(l10n.accountDeleteHasGoals), findsOneWidget);
    final row = await h.query(
      () => (h.db.select(h.db.accounts)..where((a) => a.id.equals(savings.id))).getSingle(),
    );
    expect(row.deletedAt, isNull);
    await h.dispose();
  });

  testWidgets('la transferencia de un aporte se abre en solo lectura desde Movimientos', (
    tester,
  ) async {
    final h = _Harness(tester);
    final savings = await h.account('Ahorro');
    final checking = await h.account('Corriente', type: AccountType.checking, opening: 1000000);
    final g = await h.goal(savings);
    ok(
      await h.query(
        () => h.goals.deposit(
          g.id,
          fromAccountId: checking.id,
          amountMinor: 30000,
          occurredOn: '2026-12-05',
        ),
      ),
    );
    final txId = (await h.query(() => h.db.select(h.db.goalContributions).getSingle()))
        .transactionId!;
    await h.mount();
    await h.go(Routes.editTransaction(txId));

    expect(find.text(_goalOwned), findsOneWidget);
    expect(find.text('Corriente → Ahorro'), findsOneWidget);
    expect(find.text('Guardar'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    await h.dispose();
  });

  testWidgets('panel de detalle: aporte sin Editar, Eliminar ni Hacer recurrente', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('es'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(
            body: SingleChildScrollView(
              child: TransactionDetailPanel(
                entry: TransactionEntry(
                  id: 'tx1',
                  kind: TransactionKind.transfer,
                  status: TransactionStatus.cleared,
                  occurredAt: DateTime(2026, 12, 1, 12),
                  accountId: 'a',
                  amountMinor: 120000,
                  currencyCode: 'DOP',
                  fxRateE8: 100000000,
                  baseAmountMinor: 120000,
                  origin: TransactionOrigin.manual,
                  toAccountId: 'b',
                  toAmountMinor: 120000,
                  toCurrencyCode: 'DOP',
                  description: 'Viaje',
                  goalId: 'goal1',
                ),
                onDelete: () {},
                onClose: () {},
              ),
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Editar'), findsNothing);
    expect(find.text('Eliminar'), findsNothing);
    expect(find.text('Hacer recurrente'), findsNothing);
    expect(find.text(_goalOwned), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
    await db.close();
  });

  testWidgets('si se gastó dinero de la cuenta avisa cuánto falta para respaldar las metas', (
    tester,
  ) async {
    final h = _Harness(tester);
    final savings = await h.account('Ahorro', opening: 100000);
    final checking = await h.account('Corriente', type: AccountType.checking);
    final g = await h.goal(savings);
    ok(await h.query(() => h.goals.assign(g.id, 50000, '2026-12-05')));
    ok(
      await h.query(
        () => h.txs.save(
          TransactionDraft(
            kind: TransactionKind.transfer,
            accountId: savings.id,
            toAccountId: checking.id,
            amountMinor: 80000,
            occurredAt: DateTime(2026, 12, 6, 12),
          ),
        ),
      ),
    );
    await h.mount();
    await h.go(Routes.account(savings.id));
    expect(find.text('Faltan'), findsOneWidget);
    expect(find.text('para respaldar tus metas'), findsOneWidget);
    // The account holds RD$ 200 and its goal RD$ 500: RD$ 300 are missing.
    expect(find.textContaining('300.00'), findsOneWidget);

    h.container.read(routerProvider).go(Routes.goal(g.id));
    await tester.pumpAndSettle();
    expect(find.text('para respaldar tus metas'), findsOneWidget);
    expect(find.textContaining('300.00'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('el modo privacidad oculta los montos de las metas', (tester) async {
    final h = _Harness(tester);
    final savings = await h.account('Ahorro', opening: 100000);
    final g = await h.goal(savings);
    ok(await h.query(() => h.goals.assign(g.id, 50000, '2026-12-05')));
    await h.mount();
    h.container.read(privacyModeProvider.notifier).toggle();
    await h.go(Routes.goals);

    final amounts = tester
        .widgetList<Text>(find.textContaining('RD\$'))
        .map((t) => t.data ?? '')
        .toList();
    expect(amounts, isNotEmpty);
    for (final a in amounts) {
      expect(a, contains('••••'));
    }
    expect(find.text('50 % ahorrado'), findsOneWidget);

    await h.tap(find.text('Viaje'));
    final detailAmounts = tester
        .widgetList<Text>(find.textContaining('RD\$'))
        .map((t) => t.data ?? '')
        .toList();
    expect(detailAmounts, isNotEmpty);
    for (final a in detailAmounts) {
      expect(a, contains('••••'));
    }
    await h.dispose();
  });

  testWidgets('en pantalla ancha la meta se abre en el panel junto a la lista', (tester) async {
    final h = _Harness(tester);
    final savings = await h.account('Ahorro');
    await h.goal(savings);
    await h.mount(size: const Size(1280, 1600));
    await h.go(Routes.goals);
    final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold).first));

    expect(find.text(l10n.goalsSelectOne), findsOneWidget);
    await h.tap(find.text('Viaje'));
    expect(find.text(l10n.goalsSelectOne), findsNothing);
    expect(find.byType(VerticalDivider), findsOneWidget);
    // The list stays on screen next to the detail pane.
    expect(find.text('Viaje'), findsWidgets);
    expect(find.text('0 % ahorrado'), findsWidgets);
    expect(find.widgetWithText(FilledButton, 'Aportar'), findsOneWidget);
    expect(h.container.read(routerProvider).state.uri.path, Routes.goals);
    await h.dispose();
  });

  testWidgets('asignar más de lo no asignado muestra el error del campo', (tester) async {
    final h = _Harness(tester);
    final savings = await h.account('Ahorro', opening: 100000);
    final g = await h.goal(savings);
    await h.mount();
    await h.go(Routes.goal(g.id));
    final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold).first));

    await h.tap(find.widgetWithText(OutlinedButton, l10n.goalActionAssign));
    await tester.enterText(find.byKey(const ValueKey('goal-money-amount')), '1500');
    await h.tap(find.text('Guardar'));

    expect(find.text(l10n.goalErrorAssignTooMuch), findsOneWidget);
    expect(await h.query(() => h.db.select(h.db.goalContributions).get()), isEmpty);
    await h.dispose();
  });
}
