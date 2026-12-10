# Fase 3 · Parte 2 — Préstamos: plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Préstamos que debo y que me deben (sin interés, interés fijo, francés), calendario exacto al centavo, pagos confirmados con reparto capital/interés/cargo (también entre monedas), abonos extra con "reducir plazo"/"bajar cuota", y cuotas visibles en Próximos, proyección, alertas de Inicio y notificaciones del sistema.

**Architecture:** Feature nueva `lib/features/loans/{domain,data,presentation}`. El dominio puro calcula calendario, recálculo tras abono y reparto de pagos; `data` escribe préstamo + cuotas + pagos + transacciones en una sola transacción Drift reutilizando `DriftTransactionRepository.writeInCurrentTransaction`. Una fuente común de "movimientos programados" alimenta la proyección y Próximos, y un sincronizador común de avisos reúne recurrencias, préstamos y tarjetas.

**Tech Stack:** Flutter 3.50, Drift (+ `drift_dev make-migrations`), Riverpod 3 + generator, freezed, go_router, gen-l10n, `flutter_local_notifications` (ya instalado).

**Spec:** `docs/superpowers/specs/2026-12-10-phase3-loans-design.md`

## Global Constraints

- Dinero solo `int` minor + ISO-4217; tasas de cambio `fxRateE8`; tasa de interés en bp (0–100 000, nominal anual); multiplicar/dividir con `BigInt` y half-even (`divRoundHalfEven`, `Money.scaled`, `Money.allocate`). Nada de `double`/`num`, tampoco en potencias del método francés.
- Transferencias (desembolso, abono a capital, cobro de capital) nunca son ingreso ni gasto. `writeOff` es `adjustment`.
- Importar `package:material_ui/material_ui.dart`. Textos nuevos en `lib/l10n/app_es.arb` (`context.l10n`). Colores de `lib/core/theme/` (`loan`/`warning` ámbar); espaciado con `Insets`. Montos con `AmountText`.
- Dominio sin Flutter/Drift; errores como `Result`/`Failure`. IDs `IdGenerator`, fechas `LocalDates`, tiempo `Clock`. Sumar días con `DateTime(y, m, d + n)`.
- Logs con `AppLogger`, sin montos ni nombres.
- Sin paquetes nuevos.
- Antes de cada commit: `dart run build_runner build` (restaurar ruido de solo fin de línea), `flutter analyze` 0 issues, `flutter test` verde.
- Notificaciones: **nunca** montos. Web sin notificaciones.

## Review Focus

1. **Pagar tarde dos cuotas** → "Registrar pago" siempre actúa sobre la cuota abierta más antigua; la segunda no se puede pagar antes que la primera. Test en Task 6.
2. **Método francés con tasa 0 %** → se comporta como `none` (sin división por cero). Test en Task 3.
3. **Primera cuota el día 31** → 31-ene, 28/29-feb, 31-mar. Test en Task 3.
4. **Pago entre monedas con redondeo** → Σ de transacciones en la cuenta de pago = monto indicado exacto; Σ en moneda del préstamo = total de la cuota exacto. Test en Task 4.
5. **Abono extra mayor que el capital restante** → se limita al restante y el préstamo queda `paid`; borrar un pago que no es el último → `ValidationFailure` (solo se borra el último). Test en Task 6.

---

### Task 1: Esquema v3, migración y `loanId` en transacciones

**Files:**
- Modify: `lib/core/db/tables.dart`, `lib/core/db/app_database.dart`, `docs/ARCHITECTURE.md` (§4.2 columnas nuevas, antes del código)
- Modify: `lib/features/transactions/domain/transaction_entry.dart` (`TransactionDraft.loanId`, `TransactionEntry.loanId`), `lib/features/transactions/data/drift_transaction_repository.dart` (escribir/leer `loanId`; en UPDATE conservar `loanId` con `Value.absent()` igual que `recurringRuleId`)
- Generated: `drift_schemas/default/drift_schema_v3.json`, `lib/core/db/app_database.steps.dart`, `test/drift/default/...`
- Test: `test/core/db/migration_test.dart`, `test/features/transactions/loan_fields_test.dart`

**Interfaces:**
- Produces: tablas `Loans` (`LoanRow`), `LoanInstallments` (`LoanInstallmentRow`), `LoanPayments` (`LoanPaymentRow`) con las columnas del spec §Datos + `SyncColumns`; índice único `idx_installment_seq (loan_id, seq)`; índice `idx_installment_due (status, due_on)`; índice `idx_tx_loan (loan_id)`; `schemaVersion => 3`; `TransactionDraft.loanId` / `TransactionEntry.loanId`.

- [ ] **Step 1:** Actualizar ARCHITECTURE §4.2 con `name`, `payment_account_id`, `interval_days`, `first_due_on`, `paid_on`, `kind` y la regla de monedas distintas.
- [ ] **Step 2:** Tablas y `CHECK`: `direction IN ('payable','receivable')`; `principal_minor > 0`; `interest_rate_bp BETWEEN 0 AND 100000`; `interest_method IN ('none','flat','french')`; `term_count IS NULL OR term_count BETWEEN 1 AND 600`; `term_count IS NOT NULL OR interest_method = 'none'`; `frequency IN ('weekly','biweekly','monthly','custom')`; `(frequency = 'custom') = (interval_days IS NOT NULL)`; `interval_days IS NULL OR interval_days BETWEEN 1 AND 366`; `status IN ('active','paid','writtenOff')`; cuotas: `seq >= 1`, montos `>= 0`, `status IN ('due','partial','paid','skipped')`; pagos: `kind IN ('installment','extra','disbursement','writeOff')`. FKs a `accounts`, `counterparties`, `loans`, `loan_installments`, `transactions`.
- [ ] **Step 3:** `from2To3`: crear las tres tablas e índices. `dart run build_runner build` y `dart run drift_dev make-migrations`.
- [ ] **Step 4:** Tests: `v2 → v3 conserva reglas y transacciones` (inserta en v2 una regla y una transacción con `recurring_due_on`, migra, verifica intactas); `cuota con seq repetido en el mismo préstamo falla`; `editar una transacción con loanId lo conserva` (en `loan_fields_test.dart`, mismo patrón que `recurring_fields_test.dart`).
- [ ] **Step 5:** `flutter test test/core/db test/features/transactions` → PASS; analyze 0.
- [ ] **Step 6:** Commit `feat(db): add loans schema v3`.

### Task 2: Entidades y validador de préstamos

**Files:**
- Create: `lib/features/loans/domain/loan.dart` (freezed), `lib/features/loans/domain/loan_validator.dart`
- Test: `test/features/loans/domain/loan_validator_test.dart`

**Interfaces:**
- Produces: enums `LoanDirection {payable, receivable}`, `InterestMethod {none, flat, french}`, `LoanFrequency {weekly, biweekly, monthly, custom}`, `LoanStatus {active, paid, writtenOff}`, `InstallmentStatus {due, partial, paid, skipped}`, `LoanPaymentKind {installment, extra, disbursement, writeOff}`, `ExtraPaymentMode {reduceTerm, lowerInstallment}`; `Loan` (todas las columnas + `remainingPrincipalMinor`, `counterpartyName?`); `LoanInstallment {id, loanId, seq, dueOn, principalMinor, interestMinor, feeMinor, paidMinor, status}` (`totalMinor` getter, `paidMinor` = suma de pagos aplicados); `LoanPayment`; `LoanDraft {id?, name, direction, counterpartyName?, currencyCode, principalMinor, interestRateBp, interestMethod, termCount?, frequency, intervalDays?, startOn, firstDueOn?, paymentAccountId?, notes?, recordDisbursement (bool), disbursementAccountAmountMinor?, alreadyPaidCount (int, default 0)}`; `LoanValidator.validate(LoanDraft d, {required Map<String, AccountFacts> accounts}) -> Map<String, String>`.

- [ ] **Step 1:** Tests (claves de error): nombre vacío/>80 → `name`; capital ≤ 0 o > `kMaxAbsMinor` → `principal`; tasa < 0 o > 100 000 → `rate`; plazo 0 o 601 → `term`; sin plazo con método ≠ `none` → `method`; `custom` sin `intervalDays` o con 0/367 → `intervalDays`; `intervalDays` sin `custom` → `intervalDays`; `firstDueOn < startOn` → `firstDueOn`; `alreadyPaidCount < 0` o `>= termCount` → `alreadyPaid`; cuenta de pago archivada/inexistente → `paymentAccount`; desembolso sin cuenta de pago → `paymentAccount`; desembolso entre monedas sin `disbursementAccountAmountMinor` → `disbursementAmount`; borrador válido → vacío.
- [ ] **Step 2:** Correr → FAIL. **Step 3:** Implementar. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(loans): add loan entities and validator`.

### Task 3: Calendario y amortización

**Files:**
- Create: `lib/features/loans/domain/amortization.dart`
- Test: `test/features/loans/domain/amortization_test.dart`

**Interfaces:**
- Produces: `typedef PlannedInstallment = ({int seq, String dueOn, int principalMinor, int interestMinor});`
  - `Amortization.dueDates({required LoanFrequency frequency, int? intervalDays, required String firstDueOn, required int count, int startSeq = 1}) -> List<String>`
  - `Amortization.firstDueOnDefault(LoanFrequency f, int? intervalDays, String startOn) -> String`
  - `Amortization.plan({required int principalMinor, required int rateBp, required InterestMethod method, required LoanFrequency frequency, int? intervalDays, required int termCount, required String firstDueOn}) -> List<PlannedInstallment>`
  - `Amortization.remainingAfter(List<PlannedInstallment> plan, int k) -> int`
  - `Amortization.replan({required List<PlannedInstallment> open, required int remainingPrincipalMinor, required int rateBp, required InterestMethod method, required LoanFrequency frequency, int? intervalDays, required ExtraPaymentMode mode}) -> List<PlannedInstallment>` (solo cuotas abiertas; conserva `seq` y fechas de las que quedan)
  - `Amortization.interestSaving(List<PlannedInstallment> before, List<PlannedInstallment> after) -> int`

- [ ] **Step 1:** Tests:
  - `none 100000 / 3 → 33334, 33333, 33333; interés 0`.
  - `flat`: capital 120 000, 1 200 bp, mensual, 12 → interés total `divRoundHalfEven(120000 × 1200 × 12, 10000 × 12)` = 14 400, repartido 1 200 × 12; Σ = 134 400.
  - `french` DOP: 100 000.00 (10 000 000 minor), 1 800 bp, mensual, 12 → cuota `916 800` minor en cuotas 1–11 (valor exacto 916 799.929…, half-even), interés de la cuota 1 = `150 000`, Σ capital = 10 000 000 exacto, última cuota absorbe residuo.
  - Σ exacto con JPY (exp 0) y KWD (exp 3) para los tres métodos.
  - `french` con tasa 0 = `none`; `termCount 1` → una cuota = capital + interés de un período.
  - Fechas: mensual desde `2027-01-31` → `2027-02-28`, `2027-03-31`; quincenal = +14 días; semanal = +7; `custom 10` = +10; mensual por defecto = `startOn` + 1 mes.
  - `remainingAfter(plan, 0) == principal`, `remainingAfter(plan, n) == 0`.
  - `replan reduceTerm` (french): misma cuota, menos cuotas, la última absorbe residuo, ahorro > 0; `lowerInstallment`: mismo número de cuotas, cuota menor; `flat`: ahorro 0 en ambos modos (reduceTerm quita cuotas del final, lowerInstallment reparte el capital restante).
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. Francés con fracciones `BigInt`:

```dart
// r = bp / (10000 * p), p = 12 | 26 | 52, custom: r = bp * N / (10000 * 365)
// cuota = P * num * (den+num)^n / (den * ((den+num)^n - den^n)),   con r = num/den
// redondeo half-even a minor; interés_k = halfEven(saldo * num / den); capital_k = cuota - interés_k;
// última: capital = saldo restante, interés = halfEven(saldo * num / den).
```

  Mensual reutiliza el ajuste a fin de mes de `Schedule` (extraer `_monthDate` a `lib/core/utils/dates.dart` como `LocalDates.monthDate(year, month, day)` si hace falta, sin cambiar el comportamiento de recurrencias).
- [ ] **Step 4:** PASS (incluye tests de recurrencias si se tocó `Schedule`).
- [ ] **Step 5:** Commit `feat(loans): add amortization schedule`.

### Task 4: Reparto de pagos y conversión entre monedas

**Files:**
- Create: `lib/features/loans/domain/payment_split.dart`
- Test: `test/features/loans/domain/payment_split_test.dart`

**Interfaces:**
- Produces: `typedef SplitParts = ({int feeMinor, int interestMinor, int principalMinor});`
  - `PaymentSplit.propose({required LoanInstallment installment, required int amountMinor}) -> ({SplitParts parts, int excessMinor})` (orden cargo → interés → capital sobre lo que falta de la cuota; excedente aparte)
  - `PaymentSplit.toAccountCurrency({required SplitParts parts, required int accountAmountMinor}) -> SplitParts` (tasa implícita = `accountAmountMinor / Σparts`; convierte cargo e interés half-even; capital = `accountAmountMinor − cargo − interés`)

- [ ] **Step 1:** Tests: pago exacto de la cuota; pago menor (cubre cargo, luego interés, capital parcial); pago mayor (excedente = diferencia); cuota `partial` con `paidMinor` previo (propone solo lo que falta); conversión USD→DOP con montos que dejan residuo: Σ partes convertidas == `accountAmountMinor`; partes en cero se mantienen en cero.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(loans): add payment split`.

### Task 5: Repositorio — alta, edición, borrado y cuentas ocultas

**Files:**
- Create: `lib/features/loans/domain/loan_repository.dart`, `lib/features/loans/data/drift_loan_repository.dart`, `lib/features/loans/providers.dart`
- Modify: `lib/features/accounts/data/drift_account_repository.dart` + `lib/features/accounts/providers.dart` (listados y selectores excluyen `loanPayable`/`loanReceivable` salvo `includeLoanAccounts: true`; el patrimonio de Inicio sí las cuenta)
- Test: `test/features/loans/data/loan_repository_test.dart` (fixture `loan_fixture.dart` al estilo de `recurring_fixture.dart`)

**Interfaces:**
- Consumes: `Amortization` (T3), `LoanValidator` (T2), `DriftTransactionRepository.writeInCurrentTransaction`, `CounterpartyRepository.findOrCreate`.
- Produces: `abstract interface class LoanRepository { Stream<List<Loan>> watchLoans(); Stream<Loan?> watchLoan(String id); Stream<List<LoanInstallment>> watchInstallments(String loanId); Stream<List<LoanPayment>> watchPayments(String loanId); Stream<List<(Loan, LoanInstallment)>> watchOpenInstallments(); Future<Result<Loan>> create(LoanDraft d); Future<Result<Loan>> update(LoanDraft d); Future<Result<void>> delete(String id); }` y `loanRepositoryProvider`, `loansProvider`, `openInstallmentsProvider`.

- [ ] **Step 1:** Tests: alta francés con desembolso → cuenta oculta `loanPayable` en moneda del préstamo con saldo −capital, transferencia en `startOn` con `loanId`, 12 cuotas `due`; alta "me deben" con desembolso → transferencia cuenta de pago → cuenta `loanReceivable`; desembolso entre monedas → `toAmountMinor` = monto indicado; sin desembolso → saldo de apertura ±capital y ninguna transacción; `alreadyPaidCount 3` → cuotas 1–3 `paid` sin pagos ni transacciones y saldo de apertura = `remainingAfter(plan, 3)`; sin plazo → 0 cuotas; borrador inválido → `ValidationFailure` y nada escrito; `update` cambia nombre/cuenta de pago siempre y rechaza cambiar capital/tasa/plazo si hay pagos (`terms`); `delete` borra lógicamente préstamo, cuotas, pagos, transacciones y cuenta en una transacción; las cuentas de préstamo no salen en `accountsProvider()` por defecto.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar (todo dentro de `_db.transaction`, `guardStorage`). **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(loans): add loan repository`.

### Task 6: Pagos, abonos extra y "dar por perdido"

**Files:**
- Modify: `lib/features/loans/domain/loan_repository.dart`, `lib/features/loans/data/drift_loan_repository.dart`
- Create: `lib/features/loans/data/interest_category.dart` (busca o crea la categoría de gasto "Intereses y comisiones")
- Test: `test/features/loans/data/loan_payments_test.dart`

**Interfaces:**
- Consumes: `PaymentSplit` (T4), `Amortization.replan` (T3).
- Produces (en `LoanRepository`): `Future<Result<String>> payInstallment(String loanId, {required SplitParts parts, required String paidOn, int? accountAmountMinor, int? fxRateE8})`; `Future<Result<String>> payExtra(String loanId, {required int principalMinor, required ExtraPaymentMode mode, required String paidOn, int? accountAmountMinor, int? fxRateE8})`; `Future<Result<String>> recordUnscheduled(String loanId, {required int principalMinor, int interestMinor = 0, required String paidOn, int? accountAmountMinor, int? fxRateE8})`; `Future<Result<void>> writeOff(String loanId)`; `Future<Result<void>> deleteLastPayment(String loanId)`.

- [ ] **Step 1:** Tests:
  - pago completo de la cuota 1 (debo, misma moneda): `transfer` capital cuenta de pago → cuenta préstamo, `expense` interés en "Intereses y comisiones", sin cargo si 0; cuota `paid`; capital restante baja exacto; todo con `loanId` y fecha `paidOn`.
  - "me deben": `transfer` cuenta préstamo → cuenta de pago e `income` de interés.
  - pago parcial → cuota `partial` con `paidMinor`; el siguiente pago completa primero esa cuota.
  - el pago actúa sobre la cuota abierta más antigua aunque haya dos vencidas (Review Focus 1).
  - entre monedas: préstamo USD, cuenta DOP, `accountAmountMinor` dado → transferencia con `amountMinor` DOP y `toAmountMinor` USD; interés en DOP; Σ DOP == `accountAmountMinor` (Review Focus 4).
  - falla de escritura a mitad (forzar `ValidationFailure` en el interés) → nada escrito (una transacción SQL).
  - `payExtra reduceTerm` y `lowerInstallment` reescriben solo cuotas abiertas; abono > restante → se limita y `status = paid` (Review Focus 5).
  - última cuota pagada → `status = paid`.
  - `recordUnscheduled` en préstamo sin plazo baja el saldo.
  - `writeOff` (solo `receivable`) → `adjustment` que deja la cuenta en 0 y `status = writtenOff`; en `payable` → `ValidationFailure`.
  - `deleteLastPayment` revierte transacciones y estado de cuota; no hay forma de borrar uno anterior (Review Focus 5).
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(loans): record payments and extra payments`.

### Task 7: Cuotas en Próximos, proyección y gráficas

**Files:**
- Create: `lib/features/recurring/domain/scheduled_movement.dart`, `lib/features/loans/domain/installment_movements.dart`
- Modify: `lib/features/recurring/domain/projection_calculator.dart` (parámetro `List<ScheduledMovement> extra = const []`), `lib/features/recurring/domain/upcoming_aggregator.dart`, `lib/features/recurring/upcoming_providers.dart`, `lib/features/recurring/presentation/upcoming_list.dart`
- Test: `test/features/loans/domain/installment_movements_test.dart`, `test/features/recurring/domain/calculators_test.dart`

**Interfaces:**
- Produces: `ScheduledMovement {String date; TransactionKind kind; String accountId; int amountMinor; String currencyCode; String? toAccountId; int? toAmountMinor; String? categoryId; String label; String? loanId}`; `InstallmentMovements.forLoans({required List<(Loan, LoanInstallment)> open, required String today, required Map<String, int?> rateE8ByPair /* 'USD>DOP' */, required Map<String, String> accountCurrency}) -> ({List<ScheduledMovement> movements, List<LoanInstallment> withoutRate})` (vencidas → `today`; total de la cuota en la cuenta de pago; capital en la cuenta del préstamo; interés+cargo con la categoría de intereses).

- [ ] **Step 1:** Tests: cuota de debo en DOP aparece en su fecha restando el total en la cuenta de pago y sumando capital en la cuenta préstamo; cuota vencida sin pagar se aplica hoy; préstamo USD con cuenta DOP usa la última tasa; sin tasa → en `withoutRate` y fuera de la proyección; préstamo sin cuenta de pago o sin plazo → ignorado; barras por categoría cuentan solo interés + cargo; mapa de calor cuenta la cuota completa.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar; `upcomingOccurrencesProvider` pasa a una lista de ítems con fuente (regla o cuota) y la lista muestra las cuotas con icono de préstamo y "sin tasa" cuando aplique. **Step 4:** PASS (incluye tests de recurrencias existentes).
- [ ] **Step 5:** Commit `feat(loans): show installments in upcoming and projection`.

### Task 8: Sincronizador común de avisos (recurrencias + préstamos + tarjetas)

**Files:**
- Create: `lib/core/notifications/notice_hub.dart`, `lib/features/loans/domain/loan_notice_builder.dart`
- Modify: `lib/features/recurring/data/notice_sync.dart` (entrega su lista al hub en vez de llamar al scheduler), `lib/features/recurring/providers.dart`, `lib/features/loans/providers.dart`, `lib/features/dashboard/domain/net_worth.dart` (reusar `upcomingPayments` para tarjetas)
- Test: `test/core/notifications/notice_hub_test.dart`, `test/features/loans/domain/loan_notice_builder_test.dart`

**Interfaces:**
- Produces: `NoticeHub(NotificationScheduler scheduler)` con `Future<void> update(String source, List<ScheduledNotice> notices)` (fuentes `'recurring'`, `'loans'`, `'cards'`; une todo, ordena por `at`, recorta a 64 y llama a `scheduler.sync`); `noticeHubProvider`; `LoanNoticeBuilder.build({required List<(Loan, LoanInstallment)> open, required List<UpcomingPayment> cards, required DateTime now, required LoanNoticeTexts texts}) -> ({List<ScheduledNotice> loans, List<ScheduledNotice> cards})` con `abstract interface class LoanNoticeTexts { String installmentSoonTitle(); String installmentTodayTitle(); String installmentBody(String loanName, String date); String cardSoonTitle(); String cardBody(String cardName, String date); }` implementada en presentación desde el ARB (09:00 local 5 días antes y el día del vencimiento; tarjetas 5 días antes del `paymentDueDay` con saldo pendiente; ids FNV-1a con prefijo `loan|`/`card|`; solo futuros).

- [ ] **Step 1:** Tests: actualizar una fuente no borra los avisos de otra; tope 64 con los más próximos; ningún `body`/`title` contiene el monto formateado; ids estables y distintos entre fuentes; aviso pasado no se programa; cuota pagada deja de tener avisos tras resincronizar.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar; los avisos de préstamos y tarjetas se resincronizan al arrancar/volver a primer plano (`RecurringRunner`) y tras cada pago o alta. **Step 4:** PASS (incluye tests de recurrencias de avisos).
- [ ] **Step 5:** Commit `feat(loans): schedule installment and card notices`.

### Task 9: Alertas ámbar en Inicio

**Files:**
- Create: `lib/features/loans/presentation/loan_alerts_card.dart`
- Modify: `lib/features/dashboard/presentation/dashboard_page.dart` (tarjeta de alertas; `_UpcomingPaymentsCard` marca en ámbar con icono las tarjetas a ≤ 5 días)
- Test: `test/features/loans/presentation/loan_alerts_card_test.dart`

**Interfaces:**
- Consumes: `openInstallmentsProvider` (T5).

- [ ] **Step 1:** Widget tests: cuota a 5 días → alerta "vence en 5 días" con icono; cuota vencida → "vencida"; a 6 días → sin alerta; modo privacidad oculta montos; tocar la alerta abre el detalle del préstamo; tarjeta con saldo a 4 días → ámbar con icono.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(loans): add due alerts on home`.

### Task 10: UI — lista, detalle y formulario de préstamo

**Files:**
- Create: `lib/features/loans/presentation/loans_page.dart` (pestañas Debo / Me deben), `loan_tile.dart`, `loan_detail_page.dart`, `loan_schedule_list.dart`, `loan_form_page.dart`, `loan_form.dart`, `loan_schedule_preview.dart`
- Modify: `lib/app/router.dart` (`/more/loans`, `/more/loans/new`, `/more/loans/:id`, `/more/loans/:id/edit`), página de Más (entrada "Préstamos"), `lib/l10n/app_es.arb`
- Test: `test/features/loans/presentation/loans_page_test.dart`, `loan_form_test.dart`

- [ ] **Step 1:** Widget tests: pestañas filtran por dirección; tile muestra capital restante, progreso con texto ("62 % pagado") y próxima cuota; formulario muestra vista previa del calendario que cambia con plazo/tasa; "sin plazo" oculta método y plazo; error inline por campo desde `ValidationFailure`; préstamo con pagos bloquea los campos financieros; ≥ 1024 dp lista + detalle lado a lado; borrar pide confirmación.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar (ningún archivo > ~300 líneas). **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(loans): add loans list, detail and form`.

### Task 11: UI — registrar pago, abono extra, dar por perdido

**Files:**
- Create: `lib/features/loans/presentation/pay_installment_sheet.dart`, `extra_payment_sheet.dart`, `unscheduled_payment_sheet.dart`
- Modify: `loan_detail_page.dart`, `lib/l10n/app_es.arb`
- Test: `test/features/loans/presentation/payment_sheets_test.dart`

- [ ] **Step 1:** Widget tests: "Registrar pago" propone el total pendiente de la cuota más antigua con reparto editable; monto menor muestra "quedará parcial"; monto mayor ofrece el excedente como abono extra; entre monedas pide "Monto en <cuenta>" y la tasa cuando la moneda no es la base; abono extra con "Reducir plazo" marcado muestra el ahorro de interés de cada opción; "Dar por perdido" solo en "Me deben" y con confirmación; "Deshacer último pago" con confirmación.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(loans): add payment sheets`.

### Task 12: Respaldo JSON

**Files:**
- Modify: `lib/features/backup/data/json_backup_service.dart` (tablas `loans`, `loanInstallments`, `loanPayments` en orden de dependencias; `_dateKeys`: `loans: [startOn, firstDueOn]`, `loanInstallments: [dueOn]`, `loanPayments: [paidOn]`; subir `kBackupSchemaVersion`)
- Test: `test/features/backup/loan_backup_test.dart`

- [ ] **Step 1:** Tests: ida y vuelta conserva préstamo, cuotas, pagos, `loanId` de transacciones y cuenta oculta; respaldo de versión anterior sin estas tablas importa; fecha mal formada o `interest_method` inválido → rechazo sin escribir.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(backup): include loans`.

### Task 13: Cierre de la parte 2

**Files:**
- Modify: `docs/ROADMAP.md` (estado de Fase 3: parte 2 implementada; enlace al diseño)

- [ ] **Step 1:** `dart run build_runner build`, `flutter analyze` (0 issues), `flutter test` (todo verde). Reportar salida real.
- [ ] **Step 2:** `flutter build apk --debug`, `flutter build windows --debug`, `flutter build web` → los tres OK.
- [ ] **Step 3:** Restaurar ruido de solo fin de línea; actualizar ROADMAP; commit `docs: mark phase 3 part 2 done`.
