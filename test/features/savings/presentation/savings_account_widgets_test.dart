import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:finan_app/app/app.dart';
import 'package:finan_app/app/router.dart';
import 'package:finan_app/core/db/app_database.dart';
import 'package:finan_app/core/db/database_provider.dart';
import 'package:finan_app/core/privacy/privacy_mode.dart';
import 'package:finan_app/core/utils/clock.dart';
import 'package:finan_app/core/utils/id_generator.dart';
import 'package:finan_app/core/widgets/amount_text.dart';
import 'package:finan_app/core/widgets/form_fields.dart';
import 'package:finan_app/features/accounts/data/drift_account_repository.dart';
import 'package:finan_app/features/accounts/domain/account.dart';
import 'package:finan_app/features/counterparties/data/drift_counterparty_repository.dart';
import 'package:finan_app/features/savings/data/drift_savings_repository.dart';
import 'package:finan_app/features/savings/domain/savings_profile.dart';
import 'package:finan_app/features/savings/presentation/certificate_card.dart';
import 'package:finan_app/features/savings/presentation/savings_projection_card.dart';
import 'package:finan_app/features/savings/presentation/savings_yield_card.dart';
import 'package:finan_app/features/transactions/data/drift_transaction_repository.dart';
import 'package:finan_app/features/transactions/domain/transaction_entry.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../loans/data/loan_fixture.dart' show FakeClock, ok;

/// Real in-memory DB, fake clock on 2026-12-10.
class _Harness {
  _Harness(this.tester) {
    db = AppDatabase(NativeDatabase.memory());
    final ids = IdGenerator();
    accounts = DriftAccountRepository(db, clock, ids);
    savings = DriftSavingsRepository(db, clock, ids);
    txs = DriftTransactionRepository(db, clock, ids, DriftCounterpartyRepository(db, clock, ids));
  }

  final WidgetTester tester;
  final FakeClock clock = FakeClock(DateTime(2026, 12, 10, 8));
  late final AppDatabase db;
  late final DriftAccountRepository accounts;
  late final DriftSavingsRepository savings;
  late final DriftTransactionRepository txs;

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
    String currency = 'DOP',
  }) async => ok(
    await query(
      () => accounts.save(
        Account(
          id: '',
          name: name,
          type: type,
          currencyCode: currency,
          openingBalanceMinor: 10000000,
          openingDate: DateTime(2026, 1, 1),
        ),
      ),
    ),
  );

  Future<void> profile(
    String accountId, {
    SavingsInstitution institution = SavingsInstitution.bank,
    SavingsKind kind = SavingsKind.demand,
    Compounding compounding = Compounding.monthly,
    String? startOn,
    int? termMonths,
    CertificatePayout? payout,
    String? payoutAccountId,
    String? lockedUntil,
  }) async {
    ok(
      await query(
        () => savings.saveProfile(
          SavingsProfileDraft(
            accountId: accountId,
            institution: institution,
            kind: kind,
            compounding: compounding,
            startOn: startOn,
            termMonths: termMonths,
            payout: payout,
            payoutAccountId: payoutAccountId,
            lockedUntil: lockedUntil,
            earlyPenaltyBp: kind == SavingsKind.certificate ? 5000 : null,
            initialRateBp: 600,
            initialRateFrom: '2026-01-01',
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

  Future<void> pick(String fieldLabel, String option) async {
    await tap(find.widgetWithText(InputDecorator, fieldLabel).first);
    await tester.tap(find.text(option).last);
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

String _textOf(WidgetTester tester, Finder finder) => tester
    .widgetList<Text>(find.descendant(of: finder, matching: find.byType(Text)))
    .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
    .join('|');

final _rateRows = find.byWidgetPredicate(
  (w) =>
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('savings-rate-row'),
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  const coopNotice = 'Las cooperativas no están cubiertas por el Fondo de Contingencia';

  testWidgets('crear cuenta de ahorro con rendimiento de cooperativa al 6,50 %', (tester) async {
    final h = _Harness(tester);
    await h.mount();
    await h.go(Routes.newAccount);

    await tester.enterText(find.widgetWithText(TextField, 'Nombre'), 'Coop');
    await h.pick('Tipo', 'Cuenta de ahorro');
    await h.tap(find.text('Esta cuenta genera intereses'));
    expect(find.text(coopNotice), findsNothing);
    await h.pick('Tipo de entidad', 'Cooperativa');
    expect(find.text(coopNotice), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Tasa anual (%)'), '6,50');
    await h.tap(find.text('Crear cuenta'));

    final profiles = await h.query(() => h.db.select(h.db.savingsProfiles).get());
    expect(profiles, hasLength(1));
    expect(profiles.single.institution, 'cooperative');
    expect(profiles.single.withholdingBp, 1000);
    expect(profiles.single.compounding, 'monthly');
    final rates = await h.query(() => h.db.select(h.db.savingsRates).get());
    expect(rates.single.rateBp, 650);
    // "Vigente desde" defaults to the account's opening date.
    final account = await h.query(() => h.db.select(h.db.accounts).getSingle());
    expect(rates.single.effectiveOn, account.openingDate);
    await h.dispose();
  });

  testWidgets('una tasa no válida muestra error y no crea la cuenta', (tester) async {
    final h = _Harness(tester);
    await h.mount();
    await h.go(Routes.newAccount);
    await tester.enterText(find.widgetWithText(TextField, 'Nombre'), 'Coop');
    await h.pick('Tipo', 'Cuenta de ahorro');
    await h.tap(find.text('Esta cuenta genera intereses'));
    await tester.enterText(find.widgetWithText(TextField, 'Tasa anual (%)'), '6,505');
    await h.tap(find.text('Crear cuenta'));
    expect(find.text('Escribe una tasa entre 0 y 1000 %, con hasta dos decimales'), findsOneWidget);
    expect(await h.query(() => h.db.select(h.db.accounts).get()), isEmpty);
    await h.dispose();
  });

  testWidgets('detalle: tabla de 6 meses, línea de cooperativa solo en cooperativas', (
    tester,
  ) async {
    final h = _Harness(tester);
    final bank = await h.account('Banco');
    await h.profile(bank.id);
    final coop = await h.account('Coop');
    await h.profile(coop.id, institution: SavingsInstitution.cooperative);
    await h.mount();

    await h.go(Routes.account(bank.id));
    expect(find.byType(SavingsYieldCard), findsOneWidget);
    for (final m in [
      'Julio 2026',
      'Agosto 2026',
      'Septiembre 2026',
      'Octubre 2026',
      'Noviembre 2026',
      'Diciembre 2026',
    ]) {
      expect(find.text(m), findsOneWidget, reason: m);
    }
    expect(find.text('Junio 2026'), findsNothing);
    expect(find.text(coopNotice), findsNothing);
    expect(find.text('6,00 % anual'), findsOneWidget);

    await h.go(Routes.account(coop.id));
    expect(find.text(coopNotice), findsOneWidget);
    await h.dispose();
  });

  testWidgets('proyección: 3/6/12/24 meses, aporte mensual y otro plazo', (tester) async {
    final h = _Harness(tester);
    final acc = await h.account('Banco');
    await h.profile(acc.id);
    await h.mount();
    await h.go(Routes.account(acc.id));

    final card = find.byType(SavingsProjectionCard);
    for (final m in [3, 6, 12, 24]) {
      expect(find.byKey(ValueKey('savings-projection-$m')), findsOneWidget);
    }
    expect(find.descendant(of: card, matching: find.text('3 meses')), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text('24 meses')), findsOneWidget);

    final row3 = find.byKey(const ValueKey('savings-projection-3'));
    final before = _textOf(tester, row3);
    await tester.enterText(find.widgetWithText(TextField, 'Aporte mensual (opcional)'), '1000');
    await tester.pumpAndSettle();
    expect(_textOf(tester, row3), isNot(before));

    final custom = find.widgetWithText(TextField, 'Otro plazo (meses)');
    await tester.enterText(custom, '36');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('savings-projection-36')), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text('36 meses')), findsOneWidget);

    for (final bad in ['0', '601']) {
      await tester.enterText(custom, bad);
      await tester.pumpAndSettle();
      expect(find.text('Escribe un plazo de 1 a 600 meses'), findsOneWidget, reason: bad);
      expect(find.byKey(const ValueKey('savings-projection-36')), findsNothing);
      expect(find.byKey(const ValueKey('savings-projection-0')), findsNothing);
      expect(find.byKey(const ValueKey('savings-projection-601')), findsNothing);
      expect(
        find.descendant(of: card, matching: find.byKey(const ValueKey('savings-projection-24'))),
        findsOneWidget,
      );
    }
    await h.dispose();
  });

  testWidgets('proyección fuera de rango muestra "fuera de rango" en vez del monto', (tester) async {
    final h = _Harness(tester);
    final acc = await h.account('Banco');
    await h.profile(acc.id);
    await h.mount();
    await h.go(Routes.account(acc.id));

    final row3 = find.byKey(const ValueKey('savings-projection-3'));
    expect(find.descendant(of: row3, matching: find.text('fuera de rango')), findsNothing);
    await tester.enterText(
      find.widgetWithText(TextField, 'Aporte mensual (opcional)'),
      '9000000000000',
    );
    await tester.pumpAndSettle();
    expect(find.descendant(of: row3, matching: find.text('fuera de rango')), findsNWidgets(2));
    expect(find.descendant(of: row3, matching: find.byType(AmountText)), findsNothing);
    await h.dispose();
  });

  testWidgets('"Nueva tasa desde…" agrega una fila al historial', (tester) async {
    final h = _Harness(tester);
    final acc = await h.account('Banco');
    await h.profile(acc.id);
    await h.mount();
    await h.go(Routes.account(acc.id));

    expect(_rateRows, findsOneWidget);
    await h.tap(find.text('Nueva tasa desde…'));
    await tester.enterText(find.widgetWithText(TextField, 'Tasa anual (%)'), '7,25');
    await h.tap(find.text('Guardar tasa'));

    expect(_rateRows, findsNWidgets(2));
    expect(find.text('7,25 % anual'), findsOneWidget);
    final rates = await h.query(() => h.db.select(h.db.savingsRates).get());
    expect(rates.map((r) => (r.rateBp, r.effectiveOn)), contains((725, '2026-12-10')));
    await h.dispose();
  });

  testWidgets('gasto desde una cuenta de aportaciones pide confirmación; Cancelar no guarda', (
    tester,
  ) async {
    final h = _Harness(tester);
    final acc = await h.account('Aportes');
    await h.profile(
      acc.id,
      institution: SavingsInstitution.cooperative,
      kind: SavingsKind.contributions,
    );
    await h.mount();
    await h.go(Routes.newTransaction(accountId: acc.id));

    await tester.enterText(find.widgetWithText(TextField, 'Monto'), '500');
    await h.tap(find.text('Guardar'));
    expect(find.text('Esta cuenta es de aportaciones. ¿Registrar igual?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(await h.query(() => h.db.select(h.db.transactions).get()), isEmpty);

    await h.tap(find.text('Guardar'));
    await tester.tap(find.text('Registrar igual'));
    await tester.pumpAndSettle();
    expect(await h.query(() => h.db.select(h.db.transactions).get()), hasLength(1));
    await h.dispose();
  });

  testWidgets('ingreso a una cuenta de aportaciones no pide confirmación', (tester) async {
    final h = _Harness(tester);
    final acc = await h.account('Aportes');
    await h.profile(acc.id, kind: SavingsKind.contributions);
    await h.mount();
    await h.go(Routes.newTransaction(accountId: acc.id));
    await tester.tap(find.text('Ingreso'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Monto'), '500');
    await h.tap(find.text('Guardar'));
    expect(find.text('Registrar igual'), findsNothing);
    expect(await h.query(() => h.db.select(h.db.transactions).get()), hasLength(1));
    await h.dispose();
  });

  testWidgets('"Registrar interés real" abre un ingreso prellenado con la categoría de intereses', (
    tester,
  ) async {
    final h = _Harness(tester);
    final acc = await h.account('Banco');
    await h.profile(acc.id);
    await h.mount();
    await h.go(Routes.account(acc.id));

    await h.tap(find.text('Registrar interés real'));
    expect(find.text('Nuevo movimiento'), findsOneWidget);
    expect(find.text('Intereses y comisiones'), findsOneWidget);
    await h.tap(find.text('Guardar'));
    final tx = await h.query(() => h.db.select(h.db.transactions).getSingle());
    expect(tx.kind, 'income');
    expect(tx.accountId, acc.id);
    expect(tx.occurredOn, '2026-12-10');
    expect(tx.amountMinor, greaterThan(0));
    await h.dispose();
  });

  testWidgets('certificado: vencimiento, neto, cancelar hoy y pago a otra cuenta', (tester) async {
    final h = _Harness(tester);
    final payTo = await h.account('Nómina', type: AccountType.checking);
    final cert = await h.account('Certificado');
    await h.profile(
      cert.id,
      kind: SavingsKind.certificate,
      compounding: Compounding.atMaturity,
      startOn: '2026-06-10',
      termMonths: 12,
      payout: CertificatePayout.account,
      payoutAccountId: payTo.id,
    );
    await h.mount();
    await h.go(Routes.account(cert.id));

    final card = find.byType(CertificateCard);
    expect(card, findsOneWidget);
    expect(find.descendant(of: card, matching: find.text('10 jun 2027')), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text('Faltan 182 días')), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text('Si cancelas hoy')), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text('a pagar en Nómina')), findsOneWidget);
    await h.dispose();
  });

  testWidgets('el certificado solo paga a cuentas de su misma moneda', (tester) async {
    final h = _Harness(tester);
    await h.account('Nómina', type: AccountType.checking);
    await h.account('Dólares', type: AccountType.checking, currency: 'USD');
    await h.mount();
    await h.go(Routes.newAccount);

    await tester.enterText(find.widgetWithText(TextField, 'Nombre'), 'CD');
    await h.pick('Tipo', 'Cuenta de ahorro');
    await h.tap(find.text('Esta cuenta genera intereses'));
    await h.pick('Tipo de ahorro', 'Certificado financiero');
    await h.tap(find.text('Pagar a una cuenta'));
    await h.tap(find.widgetWithText(InputDecorator, 'Cuenta de pago del interés').first);

    expect(find.text('Nómina · DOP'), findsWidgets);
    expect(find.text('Dólares · USD'), findsNothing);
    await tester.tap(find.text('Nómina · DOP').last);
    await tester.pumpAndSettle();
    await h.dispose();
  });

  testWidgets('modo privacidad oculta los montos de las tarjetas', (tester) async {
    final h = _Harness(tester);
    final acc = await h.account('Banco');
    await h.profile(acc.id);
    final cert = await h.account('Certificado');
    await h.profile(
      cert.id,
      kind: SavingsKind.certificate,
      compounding: Compounding.atMaturity,
      startOn: '2026-06-10',
      termMonths: 12,
    );
    await h.mount();
    final money = RegExp(r'\d\.\d\d');

    await h.go(Routes.account(acc.id));
    expect(
      find.descendant(of: find.byType(SavingsYieldCard), matching: find.textContaining(money)),
      findsWidgets,
    );
    h.container.read(privacyModeProvider.notifier).toggle();
    await tester.pumpAndSettle();
    for (final type in [SavingsYieldCard, SavingsProjectionCard]) {
      expect(
        find.descendant(of: find.byType(type), matching: find.textContaining(money)),
        findsNothing,
        reason: '$type',
      );
    }

    await h.go(Routes.account(cert.id));
    for (final type in [CertificateCard, SavingsYieldCard, SavingsProjectionCard]) {
      expect(find.byType(type), findsOneWidget);
      expect(
        find.descendant(of: find.byType(type), matching: find.textContaining(money)),
        findsNothing,
        reason: '$type',
      );
    }
    await h.dispose();
  });

  testWidgets('editar la fecha de un gasto dentro del bloqueo pide confirmación', (tester) async {
    final h = _Harness(tester);
    final acc = await h.account('Programado');
    await h.profile(acc.id, kind: SavingsKind.programmed, lockedUntil: '2027-03-01');
    final tx = ok(
      await h.query(
        () => h.txs.save(
          TransactionDraft(
            kind: TransactionKind.expense,
            accountId: acc.id,
            amountMinor: 5000,
            occurredAt: DateTime(2026, 12, 1, 9),
          ),
        ),
      ),
    );
    await h.mount();

    // Same account, kind and date: not asked again.
    await h.go(Routes.editTransaction(tx.id));
    await h.tap(find.text('Guardar cambios'));
    expect(find.text('Registrar igual'), findsNothing);

    await h.go(Routes.editTransaction(tx.id));
    // Set the date through the field's own callback: tapping picker cells
    // and buttons depends on the calendar layout and the locale.
    expect(find.byType(DateField), findsOneWidget);
    tester.widget<DateField>(find.byType(DateField)).onChanged(DateTime(2026, 12, 5));
    await tester.pumpAndSettle();
    expect(find.text('5 dic 2026'), findsOneWidget);
    await h.tap(find.text('Guardar cambios'));
    expect(
      find.text('Esta cuenta está bloqueada hasta el 1 mar 2027. ¿Registrar igual?'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    final row = await h.query(() => h.db.select(h.db.transactions).getSingle());
    expect(row.occurredOn, '2026-12-01');
    await h.dispose();
  });

  testWidgets('"Registrar interés real" de un certificado que paga a otra cuenta usa esa cuenta', (
    tester,
  ) async {
    final h = _Harness(tester);
    final payTo = await h.account('Nómina', type: AccountType.checking);
    final cert = await h.account('Certificado');
    await h.profile(
      cert.id,
      kind: SavingsKind.certificate,
      compounding: Compounding.atMaturity,
      startOn: '2026-06-10',
      termMonths: 12,
      payout: CertificatePayout.account,
      payoutAccountId: payTo.id,
    );
    await h.mount();
    await h.go(Routes.account(cert.id));
    await h.tap(find.text('Registrar interés real'));
    expect(find.text('Nómina · DOP'), findsOneWidget);
    expect(find.text('Certificado · DOP'), findsNothing);
    await h.tap(find.text('Guardar'));
    final tx = await h.query(() => h.db.select(h.db.transactions).getSingle());
    expect(tx.accountId, payTo.id);
    expect(tx.kind, 'income');
    await h.dispose();
  });

  testWidgets('nota de mes de cierre solo en perfiles que no acreditan cada mes; navideño', (
    tester,
  ) async {
    const note =
        'Tu entidad acredita el interés solo en el mes de cierre: los demás meses el real sale '
        'en 0. El estimado se calcula mes a mes.';
    final h = _Harness(tester);
    final monthly = await h.account('Mensual');
    await h.profile(monthly.id);
    final quarterly = await h.account('Trimestral');
    await h.profile(quarterly.id, compounding: Compounding.quarterly);
    final xmas = await h.account('Navidad');
    await h.profile(
      xmas.id,
      institution: SavingsInstitution.cooperative,
      kind: SavingsKind.christmas,
      compounding: Compounding.none,
    );
    await h.mount();

    await h.go(Routes.account(monthly.id));
    expect(find.text(note), findsNothing);
    expect(find.text('a entregar el 15 de diciembre'), findsNothing);

    await h.go(Routes.account(quarterly.id));
    expect(find.text(note), findsOneWidget);

    await h.go(Routes.account(xmas.id));
    final card = find.byType(SavingsYieldCard);
    expect(
      find.descendant(of: card, matching: find.text('Acumulado del ciclo navideño')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('a entregar el 15 de diciembre')),
      findsOneWidget,
    );
    await h.dispose();
  });
}
