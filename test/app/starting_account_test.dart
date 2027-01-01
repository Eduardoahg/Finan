import 'package:finan_app/app/router.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/goals/data/drift_goal_repository.dart';
import 'package:finan_app/features/goals/domain/goal.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'wide_harness.dart';

/// Forms start on the account used last, not on the first of the list.
void main() {
  Future<void> open(WideHarness h, String location) async {
    GoRouter.of(h.tester.element(find.byType(Scaffold).first)).push<void>(location).ignore();
    await h.tester.pumpAndSettle();
  }

  Future<Goal> goal(WideHarness h, Account a) async => (await h.query(
    () =>
        DriftGoalRepository(
          h.db,
          WideHarness.clock,
          h.ids,
          DriftTransactionRepository(
            h.db,
            WideHarness.clock,
            h.ids,
            DriftCounterpartyRepository(h.db, WideHarness.clock, h.ids),
          ),
        ).save(
          GoalDraft(
            name: 'Viaje',
            targetMinor: 100000,
            currencyCode: 'DOP',
            accountId: a.id,
            startOn: '2026-01-01',
          ),
        ),
  )).valueOrNull!;

  /// What the dropdown labelled [label] shows.
  Finder shown(String label, String account) => find.descendant(
    of: find.ancestor(of: find.text(label), matching: find.byType(InputDecorator)).first,
    matching: find.textContaining(account),
  );

  for (final (form, label, location) in [
    ('movement', 'Cuenta', Routes.newTransaction()),
    ('goal', 'Cuenta donde ahorras', Routes.newGoal),
  ]) {
    testWidgets('a new $form starts on the account used last', (tester) async {
      final h = WideHarness(tester);
      await h.account('Cartera', type: AccountType.cash);
      final bank = await h.account('Popular');
      await h.movement(TransactionKind.expense, bank, 500, 'Cena');
      await h.mount(1440);
      await open(h, location);
      expect(shown(label, 'Popular'), findsOneWidget);
      expect(shown(label, 'Cartera'), findsNothing);
      await h.dispose();
    });
  }

  testWidgets('a deposit offers every account, the one of the goal too', (tester) async {
    final h = WideHarness(tester);
    final wallet = await h.account('Cartera', type: AccountType.cash);
    final bank = await h.account('Popular');
    await h.account('Reservas');
    await h.movement(TransactionKind.expense, bank, 500, 'Cena');
    final g = await goal(h, wallet);
    await h.mount(1440);
    await open(h, Routes.goal(g.id));
    await h.tap(find.widgetWithText(FilledButton, 'Aportar'));
    expect(shown('Desde la cuenta', 'Popular'), findsOneWidget);

    await h.tap(find.byType(DropdownButtonFormField<String>));
    for (final name in ['Cartera', 'Popular', 'Reservas']) {
      expect(find.text('$name · DOP'), findsWidgets, reason: name);
    }
    await h.tap(find.text('Cartera · DOP').last);
    expect(find.text('Aparta dinero que ya está en Cartera. No crea movimientos.'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('goal-money-amount')), '300');
    await h.tap(find.text('Guardar'));
    final saved = await h.query(() => h.db.select(h.db.goalContributions).get());
    expect(saved.single.kind, 'assign');
    expect(saved.single.amountMinor, 30000);
    expect(saved.single.transactionId, isNull);
    // Only the expense: money that stays in its account is not a movement.
    expect(await h.query(() => h.db.select(h.db.transactions).get()), hasLength(1));
    await h.dispose();
  });

  testWidgets('with one account a deposit sets aside what it has, up to its balance', (
    tester,
  ) async {
    final h = WideHarness(tester);
    final wallet = await h.account('Cartera', type: AccountType.cash);
    final g = await goal(h, wallet);
    await h.mount(500);
    await open(h, Routes.goal(g.id));
    await h.tap(find.widgetWithText(FilledButton, 'Aportar'));
    expect(shown('Desde la cuenta', 'Cartera · DOP'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('goal-money-amount')), '5000');
    await h.tap(find.text('Guardar'));
    expect(find.text('No puedes asignar más de lo no asignado de la cuenta'), findsOneWidget);
    expect(await h.query(() => h.db.select(h.db.goalContributions).get()), isEmpty);
    await h.dispose();
  });
}
