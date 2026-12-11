import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:finan_app/app/app.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/privacy/privacy_mode.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/dashboard/domain/net_worth.dart';
import 'package:finan_app/features/dashboard/providers.dart';
import 'package:finan_app/features/goals/domain/goal.dart';
import 'package:finan_app/features/goals/presentation/goal_detail_page.dart';
import 'package:finan_app/features/goals/providers.dart';
import 'package:finan_app/features/loans/domain/loan.dart';
import 'package:finan_app/features/loans/presentation/loan_detail_page.dart';
import 'package:finan_app/features/loans/presentation/loans_page.dart';
import 'package:finan_app/features/loans/providers.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:finan_app/features/savings/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../recurring/data/recurring_fixture.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  // Today is 2026-12-10 (fixture clock).
  Loan loan(
    String id,
    String name, {
    LoanStatus status = LoanStatus.active,
    LoanDirection direction = LoanDirection.payable,
  }) => Loan(
    id: id,
    name: name,
    direction: direction,
    accountId: 'a',
    principalMinor: 100000,
    currencyCode: 'DOP',
    interestRateBp: 0,
    interestMethod: InterestMethod.none,
    startOn: '2026-01-01',
    frequency: LoanFrequency.monthly,
    status: status,
    remainingPrincipalMinor: 100000,
  );

  LoanInstallment inst(String loanId, String dueOn, {int paid = 0, int total = 50000}) =>
      LoanInstallment(
        id: 'i-$loanId-$dueOn',
        loanId: loanId,
        seq: 1,
        dueOn: dueOn,
        principalMinor: total,
        interestMinor: 0,
        paidMinor: paid,
        status: paid > 0 ? InstallmentStatus.partial : InstallmentStatus.due,
      );

  Future<T> query<T>(WidgetTester tester, Future<T> Function() body) async {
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

  Future<RecurringFixture> mount(
    WidgetTester tester,
    List<(Loan, LoanInstallment)> open, {
    List<UpcomingPayment> cards = const [],
    List<Goal> goals = const [],
    List<SavingsProfile> profiles = const [],
  }) async {
    final f = RecurringFixture(DateTime(2026, 12, 10, 8));
    await query(tester, () => f.newAccount('DOP'));
    tester.view.physicalSize = const Size(500, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(f.db),
          clockProvider.overrideWithValue(f.clock),
          openInstallmentsProvider.overrideWith((ref) => Stream.value(open)),
          upcomingPaymentsProvider.overrideWithValue(cards),
          goalsProvider.overrideWith((ref) => Stream.value(goals)),
          savingsProfilesProvider.overrideWith((ref) => Stream.value(profiles)),
        ],
        child: const FinanApp(),
      ),
    );
    await tester.pumpAndSettle();
    return f;
  }

  Future<void> dispose(WidgetTester tester, RecurringFixture f) async {
    await tester.pumpWidget(const SizedBox());
    await query(tester, f.close);
  }

  testWidgets('cuota a 5 días alerta con icono y texto', (tester) async {
    final f = await mount(tester, [(loan('l1', 'Moto'), inst('l1', '2026-12-15'))]);
    expect(find.text('Moto'), findsOneWidget);
    expect(find.textContaining('Vence en 5 días'), findsOneWidget);
    expect(find.byIcon(Icons.event_busy_outlined), findsWidgets);
    await dispose(tester, f);
  });

  testWidgets('cuota vencida dice vencida; hoy dice vence hoy', (tester) async {
    final f = await mount(tester, [
      (loan('l1', 'Moto'), inst('l1', '2026-12-01')),
      (loan('l2', 'Casa'), inst('l2', '2026-12-10')),
    ]);
    expect(find.textContaining('Vencida'), findsOneWidget);
    expect(find.textContaining('Vence hoy'), findsOneWidget);
    await dispose(tester, f);
  });

  testWidgets('cuota a 6 días no alerta; préstamo pagado tampoco', (tester) async {
    final f = await mount(tester, [(loan('l1', 'Moto'), inst('l1', '2026-12-16'))]);
    expect(find.text('Moto'), findsNothing);
    await dispose(tester, f);

    final g = await mount(tester, [
      (loan('l2', 'Casa', status: LoanStatus.paid), inst('l2', '2026-12-11')),
    ]);
    expect(find.text('Casa'), findsNothing);
    await dispose(tester, g);
  });

  testWidgets('muestra el saldo pendiente y el modo privacidad lo oculta', (tester) async {
    final f = await mount(tester, [(loan('l1', 'Moto'), inst('l1', '2026-12-12', paid: 20000))]);
    expect(find.textContaining('300.00'), findsOneWidget);
    final container = ProviderScope.containerOf(tester.element(find.byType(FinanApp)));
    container.read(privacyModeProvider.notifier).toggle();
    await tester.pumpAndSettle();
    expect(find.textContaining('300.00'), findsNothing);
    await dispose(tester, f);
  });

  testWidgets('máximo 3 alertas, la más cercana primero', (tester) async {
    final f = await mount(tester, [
      (loan('l4', 'D'), inst('l4', '2026-12-14')),
      (loan('l1', 'A'), inst('l1', '2026-12-11')),
      (loan('l3', 'C'), inst('l3', '2026-12-13')),
      (loan('l2', 'B'), inst('l2', '2026-12-12')),
    ]);
    expect(find.text('D'), findsNothing);
    expect(tester.getTopLeft(find.text('A')).dy < tester.getTopLeft(find.text('B')).dy, isTrue);
    await dispose(tester, f);
  });

  testWidgets('tocar la alerta abre el detalle del préstamo', (tester) async {
    final f = await mount(tester, [(loan('l1', 'Moto'), inst('l1', '2026-12-12'))]);
    await tester.tap(find.text('Moto'));
    await tester.pumpAndSettle();
    expect(find.byType(LoanDetailPage), findsOneWidget);
    await dispose(tester, f);
  });

  testWidgets('"Ver todos" abre la lista de préstamos', (tester) async {
    final f = await mount(tester, [(loan('l1', 'Moto'), inst('l1', '2026-12-12'))]);
    await tester.tap(find.byKey(const ValueKey('loan-alerts-see-all')));
    await tester.pumpAndSettle();
    expect(find.byType(LoansPage), findsOneWidget);
    await dispose(tester, f);
  });

  testWidgets('distingue pago y cobro', (tester) async {
    final f = await mount(tester, [
      (loan('l1', 'Moto'), inst('l1', '2026-12-12')),
      (loan('l2', 'Amigo', direction: LoanDirection.receivable), inst('l2', '2026-12-13')),
    ]);
    expect(find.textContaining('Pago · '), findsOneWidget);
    expect(find.textContaining('Cobro · '), findsOneWidget);
    await dispose(tester, f);
  });

  testWidgets('sin alertas no hay tarjeta', (tester) async {
    final f = await mount(tester, const []);
    expect(find.text('Préstamos por vencer'), findsNothing);
    await dispose(tester, f);
  });

  testWidgets('tarjeta de crédito a 4 días en ámbar con icono', (tester) async {
    final card = AccountWithBalance(
      account: Account(
        id: 'c1',
        name: 'Visa',
        type: AccountType.creditCard,
        currencyCode: 'DOP',
        openingBalanceMinor: 0,
        openingDate: DateTime(2026, 1),
        paymentDueDay: 14,
      ),
      balanceMinor: -10000,
    );
    final f = await mount(
      tester,
      const [],
      cards: [(card: card, dueOn: DateTime(2026, 12, 14), daysLeft: 4)],
    );
    expect(find.byIcon(Icons.event_busy_outlined), findsOneWidget);
    final sub = tester.widget<Text>(find.textContaining('Vence en 4 días'));
    expect(sub.style?.color, isNotNull);
    await dispose(tester, f);
  });

  Goal goal(String id, String name, {String deadline = '2026-12-31'}) => Goal(
    id: id,
    name: name,
    targetMinor: 120000,
    currencyCode: 'DOP',
    accountId: 'a',
    startOn: '2026-01-01',
    deadline: deadline,
    status: GoalStatus.active,
    colorToken: 'slate',
    progressMinor: 0,
  );

  testWidgets('meta atrasada aparece con icono y texto y abre su detalle', (tester) async {
    final f = await mount(tester, const [], goals: [goal('g1', 'Viaje')]);
    expect(find.text('Alertas'), findsOneWidget);
    expect(find.text('Meta atrasada · Viaje'), findsOneWidget);
    final tile = find.ancestor(
      of: find.text('Meta atrasada · Viaje'),
      matching: find.byType(ListTile),
    );
    expect(find.descendant(of: tile, matching: find.byIcon(Icons.schedule)), findsOneWidget);
    await tester.tap(find.text('Meta atrasada · Viaje'));
    await tester.pumpAndSettle();
    expect(tester.widget<GoalDetailPage>(find.byType(GoalDetailPage)).goalId, 'g1');
    await dispose(tester, f);
  });

  testWidgets('meta con fecha pasada va debajo de las cuotas', (tester) async {
    final f = await mount(
      tester,
      [(loan('l1', 'Moto'), inst('l1', '2026-12-12'))],
      goals: [goal('g1', 'Navidad', deadline: '2026-12-01')],
    );
    final past = find.text('Meta con fecha pasada · Navidad');
    expect(past, findsOneWidget);
    expect(tester.getTopLeft(find.text('Moto')).dy < tester.getTopLeft(past).dy, isTrue);
    await dispose(tester, f);
  });

  testWidgets('certificado por vencer usa el nombre de la cuenta', (tester) async {
    final f = RecurringFixture(DateTime(2026, 12, 10, 8));
    final account = await query(tester, () => f.newAccount('DOP'));
    final profile = SavingsProfile(
      id: 'p1',
      accountId: account.id,
      institution: SavingsInstitution.bank,
      kind: SavingsKind.certificate,
      compounding: Compounding.atMaturity,
      startOn: '2026-06-13',
      termMonths: 6,
      maturityOn: '2026-12-13',
      autoRenew: false,
    );
    tester.view.physicalSize = const Size(500, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(f.db),
          clockProvider.overrideWithValue(f.clock),
          openInstallmentsProvider.overrideWith((ref) => Stream.value(const [])),
          upcomingPaymentsProvider.overrideWithValue(const []),
          goalsProvider.overrideWith((ref) => Stream.value(const [])),
          savingsProfilesProvider.overrideWith((ref) => Stream.value([profile])),
        ],
        child: const FinanApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Certificado vence en 3 días · Cuenta DOP'), findsOneWidget);
    await dispose(tester, f);
  });
}
