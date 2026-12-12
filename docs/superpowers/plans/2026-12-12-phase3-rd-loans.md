# Fase 3 · Parte 4 — Préstamos estilo RD: plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ampliar el módulo de préstamos con tasa por período, solo rédito, tasa variable, seguros, gastos de cierre, mora, penalidad, garantía y ahorros en garantía.

**Architecture:** Enfoque A del spec: columnas nuevas en `loans`, `loan_installments`, `loan_payments` y tres tablas nuevas (`loan_rate_changes`, `loan_insurances`, `loan_guarantees`), esquema v5. Cálculo en Dart puro en `lib/features/loans/domain`; el repositorio Drift recalcula solo cuotas abiertas sin pago. Próximos, proyección, avisos y respaldo se amplían, no se reescriben.

**Tech Stack:** Flutter 3.50, Drift (+ `dart run drift_dev make-migrations`), Riverpod 3 + generator, freezed, go_router, gen-l10n.

**Spec:** `docs/superpowers/specs/2026-12-12-phase3-rd-loans-design.md` (aprobado 2026-12-12). Base: `docs/superpowers/specs/2026-12-10-phase3-loans-design.md`.

## Global Constraints

- `CLAUDE.md` manda: dinero `int` minor, tasas en bp, `BigInt` + `divRoundHalfEven`, nada de `double`/`num`; textos en `lib/l10n/app_es.arb`; tokens de `lib/core/theme/`; montos con `AmountText`; color ámbar = préstamos, nunca el único indicador.
- `schemaVersion` 4 → 5; no se edita `from1To2`..`from3To4`; test de migración obligatorio.
- `docs/ARCHITECTURE.md` §4.2 se actualiza antes de las columnas (Task 1).
- Sin paquetes nuevos.
- Tasa anual: `0..1000000` bp en `loans.interest_rate_bp` y `loan_rate_changes.rate_bp`.
- Mora y penalidad `0..10000` bp; `late_grace_days` `0..60`; `prepay_penalty_months` `1..600` o null; `collateral_note` ≤ 200; `label` de seguro ≤ 60.
- Nada se cobra sin confirmación: mora, penalidad y seguros siempre propuestos y editables.
- Cuotas `paid`/`partial` nunca cambian al cambiar tasa o seguro.
- Notificaciones del sistema sin montos.
- Cada tarea termina con `flutter analyze` en 0 y sus tests en verde; commits Conventional Commits en inglés con el trailer del proyecto.

## Review Focus

1. Préstamo `interestOnly` sin abrir la app en meses: al abrir, se generan de una vez todas las cuotas vencidas hasta hoy + 90 días, sin duplicar (`seq` único) → test en Task 9.
2. Pago atrasado en dos partes: la segunda propuesta de mora resta la ya registrada; nunca negativa → test en Task 5 y Task 8.
3. Cambio de tasa con fecha anterior a cuotas ya pagadas o con una cuota `partial`: esas no cambian y Σ capital del préstamo sigue = capital → test en Task 4 y Task 9.
4. Respaldo v4 importado en v5 y respaldo v5 con préstamo que gana en un lado: tasas, seguros y garantías viajan con el préstamo completo → test en Task 13.
5. Retiro de una cuenta de ahorro con bloqueo y con garantía a la vez: un solo diálogo con ambos motivos; "Cancelar" no guarda → test en Task 10.

---

### Task 1: Esquema v5 y ARCHITECTURE

**Files:**
- Modify: `docs/ARCHITECTURE.md` §4.2 (`loans`, `loan_installments`, `loan_payments`; tablas nuevas; corregir el párrafo de `loan_payments` que da la FK `transactions.loan_id` como pendiente: existe desde v4; añadir las 3 tablas a la lista de tablas con bloque de sync)
- Modify: `lib/core/db/tables.dart`, `lib/core/db/indexes.drift`, `lib/core/db/app_database.dart`
- Generate: `lib/core/db/app_database.steps.dart`, `drift_schemas/default/drift_schema_v5.json`, `test/generated_migrations/` (lo que produzca `make-migrations`)
- Test: `test/core/db/migration_test.dart`

**Interfaces:**
- Produces: tablas Drift `LoanRateChanges` (`LoanRateChangeRow`), `LoanInsurances` (`LoanInsuranceRow`), `LoanGuarantees` (`LoanGuaranteeRow`); columnas nuevas:
  - `loans`: `rate_entry` text `annual|perPeriod` def `annual`; `closing_cost_minor` int def 0 ≥ 0; `late_fee_kind` `none|percent|fixed` def `none`; `late_fee_bp` int def 0 (0..10000); `late_fee_minor` int def 0 ≥ 0; `late_grace_days` int def 0 (0..60); `prepay_penalty_bp` int def 0 (0..10000); `prepay_penalty_months` int null (1..600); `collateral_kind` `none|property|vehicle|savings|other` def `none`; `collateral_note` text null ≤ 200. `interest_method` admite `interestOnly`.
  - `loans` CHECK nuevos (reemplazan los de método/plazo/tasa): `interest_rate_bp BETWEEN 0 AND 1000000`; `term_count IS NOT NULL OR interest_method IN ('none','interestOnly')`; `term_count IS NULL OR interest_method <> 'interestOnly'`; `interest_method <> 'interestOnly' OR interest_rate_bp > 0`; `late_fee_kind <> 'percent' OR late_fee_bp > 0`; `late_fee_kind <> 'fixed' OR late_fee_minor > 0`. *(Corrección 2026-12-12: la equivalencia no se cumple; `none` admite plazo (cuotas sin interés, válido desde v4) y la migración falla si se exige. CHECK real: `term_count IS NOT NULL OR interest_method IN ('none','interestOnly')` y `term_count IS NULL OR interest_method <> 'interestOnly'`.)*
  - `loan_installments.insurance_minor` int def 0 ≥ 0.
  - `loan_payments`: `insurance_minor` int def 0 ≥ 0; `insurance_tx_id` text null → `transactions` (`@ReferenceName('insurancePayments')`); `kind` admite `closingCost`.
  - `loan_rate_changes(loan_id → loans, effective_on text, rate_bp int 0..1000000)`; índice único parcial `idx_loan_rate_change_day (loan_id, effective_on) WHERE deleted_at IS NULL` en `indexes.drift`.
  - `loan_insurances(loan_id → loans, kind life|fire|vehicle|other, label text null ≤60, amount_minor > 0, effective_on text, ends_on text null)`; CHECK `ends_on IS NULL OR ends_on > effective_on`; índice `idx_loan_insurances_loan (loan_id)`.
  - `loan_guarantees(loan_id → loans, account_id → accounts, amount_minor > 0)`; índice único parcial `idx_loan_guarantee_account (loan_id, account_id) WHERE deleted_at IS NULL`; índice `idx_loan_guarantees_account (account_id)`.

- [ ] **Step 1:** Actualizar `docs/ARCHITECTURE.md` §4.2 con todo lo de "Produces" (el párrafo FK corregido incluido).
- [ ] **Step 2: Write the failing tests** en `migration_test.dart`:
  - `v4 → v5 keeps loans, installments and payments intact`: sembrar en v4 un préstamo `french` con 2 cuotas, un pago con `principal_tx_id`, una transacción con `loan_id`; migrar; mismas filas y valores, defaults nuevos (`rate_entry = 'annual'`, `late_fee_kind = 'none'`, `insurance_minor = 0`), `PRAGMA foreign_key_check` vacío, índices `idx_loans_status`, `idx_installment_seq`, `idx_installment_due`, `idx_loan_payments_loan`, `idx_tx_loan` presentes.
  - `v5 loan CHECKs`: rechaza `interest_rate_bp = 1000001`; acepta `1000000`; rechaza `interestOnly` con `term_count = 12`; rechaza `interestOnly` con tasa 0; acepta `interestOnly` sin plazo con tasa > 0; rechaza `late_fee_kind='percent'` con `late_fee_bp=0`; rechaza `late_grace_days=61`; rechaza `prepay_penalty_months=0`.
  - `v5 new tables CHECKs`: seguro con `ends_on = effective_on` rechazado; `amount_minor = 0` rechazado en seguro y garantía; segunda garantía viva mismo `(loan_id, account_id)` rechazada, aceptada si la primera tiene `deleted_at`; segundo cambio de tasa vivo mismo día rechazado.
- [ ] **Step 3:** Run `flutter test test/core/db/migration_test.dart` → FAIL (v5 no existe).
- [ ] **Step 4:** Tablas y CHECKs en `tables.dart`/`indexes.drift`; `schemaVersion => 5`; `from4To5`: `m.alterTable(TableMigration(schema.loans, newColumns: [...]))` y `m.alterTable(TableMigration(schema.loanPayments, newColumns: [...]))` (FK desactivadas durante migraciones, como en `from3To4`), `m.addColumn(schema.loanInstallments, schema.loanInstallments.insuranceMinor)`, crear las 3 tablas y sus índices. `dart run build_runner build` y `dart run drift_dev make-migrations`.
- [ ] **Step 5:** Run `flutter test test/core/db` → PASS. `flutter analyze` → 0.
- [ ] **Step 6: Commit** `feat(db): add schema v5 for RD-style loans`.

### Task 2: Entidades, validador y lectura

**Files:**
- Modify: `lib/features/loans/domain/loan.dart`, `lib/features/loans/domain/loan_validator.dart`, `lib/features/loans/data/drift_loan_repository.dart` (solo mapeo fila → entidad)
- Create: `lib/features/loans/domain/loan_terms_extra.dart`
- Test: `test/features/loans/domain/loan_validator_test.dart`

**Interfaces:**
- Produces (en `loan.dart`):
  - `enum InterestMethod { none, flat, french, interestOnly }`; `enum RateEntry { annual, perPeriod }`; `enum LateFeeKind { none, percent, fixed }`; `enum CollateralKind { none, property, vehicle, savings, other }`; `enum InsuranceKind { life, fire, vehicle, other }`; `LoanPaymentKind` + `closingCost`.
  - `Loan` + `RateEntry rateEntry`, `int closingCostMinor`, `LateFeeKind lateFeeKind`, `int lateFeeBp`, `int lateFeeMinor`, `int lateGraceDays`, `int prepayPenaltyBp`, `int? prepayPenaltyMonths`, `CollateralKind collateralKind`, `String? collateralNote` (defaults como en DB).
  - `LoanInstallment` + `@Default(0) int insuranceMinor`; `totalMinor => principal + interest + insurance + fee`.
  - `LoanPayment` + `@Default(0) int insuranceMinor`, `String? insuranceTxId`.
  - `LoanDraft` + los mismos campos de `Loan` + `List<LoanInsuranceDraft> insurances` (def `[]`) + `List<LoanGuaranteeDraft> guarantees` (def `[]`).
- Produces (en `loan_terms_extra.dart`, freezed): `LoanRateChange{id, loanId, effectiveOn, rateBp}`, `LoanInsurance{id, loanId, kind, label?, amountMinor, effectiveOn, endsOn?}`, `LoanInsuranceDraft{kind, label?, amountMinor, effectiveOn}`, `LoanGuarantee{id, loanId, accountId, amountMinor}`, `LoanGuaranteeDraft{accountId, amountMinor}`.
- Validador: claves de error nuevas `closingCost`, `lateFee`, `lateGrace`, `prepayPenalty`, `prepayMonths`, `collateralNote`, `insurances`, `guarantees`.

- [ ] **Step 1: Write the failing tests** (`loan_validator_test.dart`): `interestOnly` sin plazo y tasa 2400 → ok; `interestOnly` con `termCount: 12` → error `term`; `interestOnly` tasa 0 → error `rate`; tasa 1000001 → error `rate`; `percent` con `lateFeeBp: 0` → `lateFee`; `lateGraceDays: 61` → `lateGrace`; `prepayPenaltyMonths: 0` → `prepayMonths`; `collateralNote` de 201 chars → `collateralNote`; seguro con `amountMinor: 0` → `insurances`; seguro en `receivable` → `insurances`; garantía en `receivable` → `guarantees`; garantía con monto 0 → `guarantees`; `closingCostMinor >= principalMinor` → `closingCost`; `closingCostMinor > 0` en `receivable` → `closingCost`; `closingCostMinor > 0` sin `paymentAccountId` → `closingCost`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Entidades, validador, mapeo de las columnas nuevas al leer en el repositorio. `build_runner`.
- [ ] **Step 4:** Run `flutter test test/features/loans` → PASS (todo lo existente sigue verde).
- [ ] **Step 5: Commit** `feat(loans): add RD loan terms to the domain`.

### Task 3: Tasa por período

**Files:**
- Create: `lib/features/loans/domain/loan_rate.dart`
- Test: `test/features/loans/domain/loan_rate_test.dart`

**Interfaces:**
- Produces: `abstract final class LoanRate { static int? toAnnualBp(int periodBp, LoanFrequency f, int? intervalDays); static int? toPeriodBp(int annualBp, LoanFrequency f, int? intervalDays); }`. Devuelve null si la conversión no es exacta en `int` (solo puede pasar con `custom`). p = 12/26/52 o 365/N como en `Amortization._rate`.

- [ ] **Step 1: Write the failing tests:** mensual `toAnnualBp(150) == 1800`, `toPeriodBp(1800) == 150`; quincenal `toAnnualBp(1000) == 26000`; semanal `toAnnualBp(2000) == 104000`; custom 10 días `toAnnualBp(100) == 3650`, `toAnnualBp(33) == null`, `toPeriodBp(3650) == 100`, `toPeriodBp(3651) == null`; custom 1 día `toAnnualBp(300) == 109500` (cabe en 1000000).
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar con `BigInt`. **Step 4:** Run → PASS.
- [ ] **Step 5: Commit** `feat(loans): convert per-period rates exactly`.

### Task 4: Calendario: rédito, cambio de tasa y seguros

**Files:**
- Modify: `lib/features/loans/domain/amortization.dart`
- Create: `lib/features/loans/domain/loan_schedule_changes.dart`
- Test: `test/features/loans/domain/amortization_test.dart`, `test/features/loans/domain/loan_schedule_changes_test.dart`

**Interfaces:**
- Produces:
  - `Amortization.interestOnlyRows({required int remainingPrincipalMinor, required int rateBp, required LoanFrequency frequency, int? intervalDays, required String firstDueOn, required int startSeq, required String throughOn, int minCount = 1}) -> List<PlannedInstallment>`: filas con `principalMinor: 0`, interés = restante × r half-even, fechas desde `firstDueOn` (la fecha de `startSeq`) hasta `throughOn` inclusive, al menos `minCount`.
  - `LoanScheduleChanges.afterRateChange({required List<LoanInstallment> installments, required String effectiveOn, required int newRateBp, required Loan loan, required int remainingPrincipalMinor}) -> List<PlannedInstallment>`: nuevas filas para las cuotas `due` con `paidMinor == 0` y `dueOn > effectiveOn` (mismos `seq`/`dueOn`); `french` vía `Amortization.rebuild`; `flat`: interés de cada una = `loan.principalMinor × r_new` half-even, capital igual; `interestOnly`: interés = restante × r_new; `none` → `ArgumentError`.
  - `LoanScheduleChanges.insuranceFor(String dueOn, List<LoanInsurance> insurances) -> int`: Σ `amountMinor` con `effectiveOn <= dueOn` y (`endsOn == null` o `dueOn < endsOn`).
  - `typedef PlannedInstallment` gana `int insuranceMinor` (def 0 en todos los constructores existentes).

- [ ] **Step 1: Write the failing tests:**
  - `interestOnlyRows`: capital 1000000, tasa 24000 (20 % mensual), mensual, `firstDueOn: '2026-02-01'`, `throughOn: '2026-04-30'` → 3 filas (`2026-02-01`, `03-01`, `04-01`), cada una interés 200000 y capital 0; con restante 600000 → interés 120000; `throughOn` antes de `firstDueOn` y `minCount: 1` → 1 fila.
  - `afterRateChange` french: préstamo 1200000, 1200 bp, 12 cuotas mensuales; cuotas 1–3 `paid`, cuota 4 `partial`; cambio a 2400 bp efectivo `2026-04-15` → solo cambian cuotas 5–12; con `remainingPrincipalMinor` = Σ capital original de las cuotas 5–12, Σ capital de las 8 filas nuevas == ese valor; 8 filas; cuota nueva > cuota vieja.
  - `afterRateChange` interestOnly: interés == restante × nueva r. `none` → throws.
  - `insuranceFor`: vida 150000 desde `2026-01-01` cerrado en `2026-07-01` + vida 165000 desde `2026-07-01` + incendio 50000 desde `2026-01-01` → `insuranceFor('2026-06-30') == 200000`, `('2026-07-01') == 215000`, `('2025-12-31') == 0`.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar. **Step 4:** Run `flutter test test/features/loans/domain` → PASS.
- [ ] **Step 5: Commit** `feat(loans): schedule interest-only, rate changes and insurance`.

### Task 5: Cargos: mora, penalidad y costo real

**Files:**
- Create: `lib/features/loans/domain/loan_charges.dart`
- Test: `test/features/loans/domain/loan_charges_test.dart`

**Interfaces:**
- Produces:
  - `LoanCharges.lateFee({required Loan loan, required LoanInstallment installment, required int pendingMinor, required String paidOn, int alreadyChargedMinor = 0}) -> ({int amountMinor, int daysLate})`: días = `paidOn − dueOn − lateGraceDays`; ≤ 0 → 0; periodos = ceil(días / 30); `percent`: `pendingMinor × lateFeeBp / 10000 × periodos` half-even sobre el producto completo; `fixed`: `lateFeeMinor × periodos`; resta `alreadyChargedMinor`, mínimo 0. `daysLate` = días de atraso sin gracia (para el texto "Mora por N días de atraso").
  - `LoanCharges.prepayPenalty({required Loan loan, required int principalMinor, required String paidOn}) -> int`: `principal × prepayPenaltyBp / 10000` half-even si `prepayPenaltyMonths == null` o `paidOn < startOn + N meses` (sumar meses con el helper de fechas existente, clamp fin de mes); si no, 0.
  - `LoanCharges.realCost({required Loan loan, required List<LoanInstallment> installments}) -> ({int receivedMinor, int totalToPayMinor})?`: null para `interestOnly` y préstamos sin plazo; received = `principal − closingCost`; total = Σ (capital + interés + seguro) de todas las cuotas + `closingCost`.
- [ ] **Step 1: Write the failing tests:** `percent` 500 bp, gracia 5, cuota due `2026-01-10`, pendiente 100000: pago `2026-01-14` → 0; `2026-01-20` → 5000 (daysLate 10); `2026-02-20` → 10000; mismo con `alreadyChargedMinor: 5000` → 5000; con `alreadyChargedMinor: 20000` → 0. `fixed` 50000 pago `2026-02-20` → 100000. `lateFeeKind: none` → 0. Penalidad 300 bp, 36 meses, start `2026-01-01`: abono 1000000 el `2027-06-01` → 30000; el `2029-01-01` → 0; `prepayPenaltyMonths: null` el `2035-01-01` → 30000. `realCost`: capital 1000000, cierre 35000, 2 cuotas (500000+10000+2000) y (500000+5000+2000) → received 965000, total 1054000.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar. **Step 4:** Run → PASS.
- [ ] **Step 5: Commit** `feat(loans): propose late fees, prepayment penalty and real cost`.

### Task 6: Reparto de pagos con seguro y cargos aparte

**Files:**
- Modify: `lib/features/loans/domain/payment_split.dart` y todos sus usos (`drift_loan_repository.dart`, `pay_installment_sheet.dart`, `loan_payment_inputs.dart`, `installment_movements.dart`, `upcoming_providers.dart` si los usan)
- Test: `test/features/loans/domain/payment_split_test.dart`

**Interfaces:**
- Produces: `typedef SplitParts = ({int feeMinor, int insuranceMinor, int interestMinor, int principalMinor});`. **`feeMinor` = cargo (mora/penalidad) fuera de la cuota**: `propose` no lo asigna (siempre 0), `recorded`/`paid`/`remaining`/`overRemaining` lo ignoran; el waterfall es seguro → interés → capital sobre `installment.feeMinor` (sigue 0) + `insuranceMinor` + `interestMinor` + `principalMinor`. `toAccountCurrency` convierte también `insuranceMinor` (residuo al capital, como hoy).
- [ ] **Step 1: Write the failing tests:** cuota capital 10000, interés 2000, seguro 1500: `propose(9000)` → seguro 1500, interés 2000, capital 5500, fee 0; `propose(20000)` → excess 6500; `recorded` con un pago `feeMinor: 700` no suma fee; `overRemaining` con fee 99999 no marca `'fee'`; `toAccountCurrency` con seguro: Σ convertido == monto en cuenta exacto.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar y ajustar usos (los literales `(feeMinor: 0, ...)` ganan `insuranceMinor: 0`). **Step 4:** Run `flutter test test/features/loans` → PASS.
- [ ] **Step 5: Commit** `refactor(loans): split payments into insurance and out-of-installment charges`.

### Task 7: Alta: rédito, seguros, cierre, garantías

**Files:**
- Modify: `lib/features/loans/data/drift_loan_repository.dart`, `lib/features/loans/domain/loan_repository.dart`
- Create: `lib/features/loans/data/insurance_category.dart` (como `InterestCategory`, nombre `'Seguros'`, tipo `expense`, raíz)
- Create si `drift_loan_repository.dart` pasa de ~1600 líneas: `lib/features/loans/data/loan_terms_writer.dart` (escritura de tasas/seguros/garantías, usado por el repositorio)
- Test: `test/features/loans/data/loan_create_rd_test.dart`

**Interfaces:**
- Consumes: Tasks 2–5.
- Produces: `LoanRepository.create/update` guardan los campos nuevos; `Stream<List<LoanRateChange>> watchRateChanges(String loanId)`, `Stream<List<LoanInsurance>> watchInsurances(String loanId)`, `Stream<List<LoanGuarantee>> watchGuarantees(String loanId)`, `Stream<Map<String, int>> watchCommittedByAccount()` (Σ garantías vivas de préstamos `active`, por `account_id`).
- [ ] **Step 1: Write the failing tests:** crear `french` 12 cuotas con seguro vida 150000 desde `startOn` → cada cuota `insuranceMinor == 150000`; crear con `closingCostMinor: 35000` y cuenta de pago → 1 `expense` de 35000 en categoría "Intereses y comisiones" fechado `startOn` + `loan_payment` `closingCost` con `fee_tx_id`; saldo de la cuenta de pago baja 35000; crear `interestOnly` 1000000 a 24000 bp con hoy `2026-12-10`, inicio `2026-12-01` → cuotas hasta `2027-03-10` (hoy + 90), interés 200000 cada una; garantía de 500000 sobre cuenta de ahorro → `watchCommittedByAccount()[acc] == 500000`; el préstamo pasa a `paid` → 0; `update` con pagos cambia mora/penalidad/garantía/notas, rechaza cambiar `closingCostMinor`; todo en una transacción SQL (fallo forzado a mitad no deja filas).
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar. **Step 4:** Run → PASS.
- [ ] **Step 5: Commit** `feat(loans): create loans with insurance, closing costs and guarantees`.

### Task 8: Pagos con seguro, mora, penalidad y abono combinado

**Files:**
- Modify: `lib/features/loans/data/drift_loan_repository.dart`, `lib/features/loans/domain/loan_repository.dart`
- Test: `test/features/loans/data/loan_payments_rd_test.dart`

**Interfaces:**
- Produces:
  - `payInstallment(String loanId, {required SplitParts parts, required String paidOn, int extraPrincipalMinor = 0, ExtraPaymentMode extraMode = ExtraPaymentMode.reduceTerm, int extraFeeMinor = 0, int? accountAmountMinor, int? fxRateE8})`: `parts.feeMinor` = mora; `extra*` crea además un pago `extra` (penalidad en su `fee`) en la misma transacción SQL.
  - `payExtra(..., int feeMinor = 0)`: penalidad.
  - Transacciones: seguro `expense` en "Seguros"; mora/penalidad `expense` en "Intereses y comisiones" (`income` en `receivable`); capital `transfer` como hoy.
  - `deleteLastPayment` revierte `insurance_tx_id` y `fee_tx_id`; si el préstamo es `interestOnly`, recalcula las cuotas abiertas sin pago.
- [ ] **Step 1: Write the failing tests:** pagar cuota con seguro 150000 y mora 5000 → 4 movimientos (capital transfer, interés, seguro "Seguros", mora), `paidMinor` de la cuota sin la mora, estado `paid`; pago parcial atrasado con mora 5000, segundo pago: `LoanCharges.lateFee(alreadyChargedMinor: 5000)` usado por la hoja (dato del repositorio: `Stream<Map<String, int>> watchChargedLateFees(String loanId)` por `installment_id`); `interestOnly` pagar 300000 sobre rédito 200000 con `extraPrincipalMinor: 100000` → 2 `loan_payments`, restante 900000, cuotas abiertas sin pago con interés 180000; `payExtra` con `feeMinor: 30000` → `expense` 30000; `deleteLastPayment` del pago combinado revierte ambos pagos (el `extra` es el último registrado; deshacer dos veces deja todo como antes) y restaura intereses 200000; monedas distintas con seguro: Σ movimientos en cuenta == `accountAmountMinor`.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar. **Step 4:** Run `flutter test test/features/loans` → PASS.
- [ ] **Step 5: Commit** `feat(loans): pay installments with insurance, late fees and penalties`.

### Task 9: Cambios de tasa, seguros y generación del rédito

**Files:**
- Modify: `lib/features/loans/data/drift_loan_repository.dart` (o `loan_terms_writer.dart`), `lib/features/loans/domain/loan_repository.dart`, `lib/features/recurring/presentation/recurring_runner.dart` (llamar también a la generación de rédito), `lib/features/backup/data/json_backup_service.dart` (tras importar, generar)
- Test: `test/features/loans/data/loan_changes_test.dart`

**Interfaces:**
- Produces:
  - `Future<Result<void>> changeRate(String loanId, {required String effectiveOn, required int rateBp})` (rechaza `none`, fecha < `startOn`, día repetido).
  - `Future<Result<void>> undoLastRateChange(String loanId)` (rechaza si alguna cuota con `dueOn > effectiveOn` tiene `paidMinor > 0`).
  - `Future<Result<void>> addInsurance(String loanId, LoanInsuranceDraft d)`, `changeInsuranceAmount(String insuranceId, {required int amountMinor, required String fromOn})` (cierra con `endsOn = fromOn` y abre otra), `endInsurance(String insuranceId, {required String endsOn})`. Cada una recalcula `insuranceMinor` de cuotas abiertas sin pago con `dueOn >= fecha`.
  - `Future<int> ensureInterestOnlyInstallments({required String today})`: idempotente; por préstamo `interestOnly` `active`, completa cuotas hasta `today + upcomingHorizonDays` y al menos 1 futura; devuelve cuántas creó.
  - Tasa vigente para generar: la última `LoanRateChange` con `effectiveOn < dueOn`, si no `loan.interestRateBp`.
- [ ] **Step 1: Write the failing tests:** `changeRate` en french con cuotas 1–3 pagadas y la 4 parcial → 1–4 intactas, 5–12 con cuota nueva, Σ capital total == capital; `undoLastRateChange` restaura las cuotas exactas; `undoLastRateChange` tras pagar la cuota 5 → error; `changeRate` en `none` → `ValidationFailure`; `changeInsuranceAmount` de 150000 a 165000 desde `2026-07-01` → cuotas abiertas sin pago desde julio con `insuranceMinor == 165000`, anteriores 150000; cuotas pagadas intactas; `ensureInterestOnlyInstallments` con préstamo creado `2026-01-01` y hoy `2026-12-10` → crea cuotas `2026-02-01`..`2027-03-01`; segunda llamada devuelve 0; `seq` sin huecos ni duplicados.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar; el runner llama `ensureInterestOnlyInstallments` al abrir la app tras `runGenerator()`. **Step 4:** Run → PASS.
- [ ] **Step 5: Commit** `feat(loans): change rates and insurance; keep interest-only dues generated`.

### Task 10: Ahorros en garantía en cuentas y avisos

**Files:**
- Modify: `lib/features/savings/presentation/withdrawal_lock.dart` (`confirmLockedWithdrawal` acepta también la garantía), `lib/features/transactions/presentation/transaction_form_page.dart:350-365`, `lib/features/goals/presentation/goal_money_sheet.dart:180-190`, `lib/features/savings/presentation/savings_yield_card.dart` (o el widget de detalle de la cuenta de ahorro donde quepa), `lib/features/loans/providers.dart`
- Create: `lib/features/loans/domain/guarantee_check.dart`
- Test: `test/features/loans/domain/guarantee_check_test.dart`, `test/features/savings/presentation/guarantee_widgets_test.dart`

**Interfaces:**
- Produces: `GuaranteeCheck.shortfall({required int balanceAfterMinor, required int committedMinor}) -> int` (lo que queda por debajo; 0 si no); provider `committedByAccountProvider` (de `watchCommittedByAccount`); `Future<bool> confirmLockedWithdrawal(BuildContext context, {SavingsLockReason? lock, int? guaranteeShortfallMinor, String? currencyCode})` con un solo diálogo y ambos motivos.
- [ ] **Step 1: Write the failing tests:** `shortfall(balanceAfter: 300000, committed: 500000) == 200000`; `(600000, 500000) == 0`; widget: cuenta con saldo 600000 y garantía 500000, gasto de 200000 → diálogo con texto de garantía, "Cancelar" no guarda, "Registrar igual" guarda; cuenta bloqueada + garantía → un solo diálogo con ambos textos; detalle de la cuenta muestra "Comprometido en garantía" y "Disponible" 100000 (con `AmountText`, oculto en modo privacidad).
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar (textos al ARB). **Step 4:** Run → PASS.
- [ ] **Step 5: Commit** `feat(savings): warn before withdrawing pledged savings`.

### Task 11: Próximos, proyección y alertas

**Files:**
- Modify: `lib/features/loans/domain/installment_movements.dart`, `lib/features/recurring/upcoming_providers.dart`, `lib/features/loans/domain/loan_due_alerts.dart`, `lib/features/loans/presentation/loan_alerts_card.dart`
- Test: `test/features/loans/domain/installment_movements_test.dart`, `test/features/loans/domain/loan_due_alerts_test.dart`, `test/features/recurring/upcoming_providers_test.dart`

**Interfaces:**
- Produces: movimientos de cuota con el seguro (total en cuenta de pago = capital + interés + seguro; barras por categoría: interés, seguro "Seguros"); `interestOnly` entra en la proyección (filtro actual "con plazo" pasa a "con cuotas"); alerta vencida con `int? accruingLateFeeMinor` (de `LoanCharges.lateFee` a hoy).
- [ ] **Step 1: Write the failing tests:** cuota 10000+2000+1500 → proyección resta 13500 en la cuenta de pago y suma 10000 en la del préstamo; barras: 2000 interés + 1500 "Seguros", nunca capital; préstamo `interestOnly` aparece en Próximos con su rédito; alerta de cuota vencida hace 10 días con mora 500 bp gracia 5 → `accruingLateFeeMinor == 5% del pendiente`; sin mora configurada → null; la notificación del sistema no cambia (sin montos).
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar. **Step 4:** Run → PASS.
- [ ] **Step 5: Commit** `feat(loans): show insurance and interest-only dues in projections and alerts`.

### Task 12: Formulario de alta

**Files:**
- Modify: `lib/features/loans/presentation/loan_terms_fields.dart`, `loan_form.dart`, `loan_draft_reader.dart`, `loan_schedule_preview.dart`, `loan_labels.dart`, `lib/l10n/app_es.arb`
- Create: `lib/features/loans/presentation/loan_more_terms_section.dart` (seguros, cierre, mora, penalidad, garantía), `lib/features/loans/presentation/loan_insurance_fields.dart`
- Test: `test/features/loans/presentation/loan_form_rd_test.dart`

**Interfaces:**
- Consumes: `LoanRate` (Task 3), `LoanCharges.realCost` (Task 5), `LoanDraft` (Task 2).
- [ ] **Step 1: Write the failing tests:** interruptor "Por período" con mensual y 1.5 → draft `interestRateBp == 1800`, `rateEntry == perPeriod`; al editar, muestra 1.5 otra vez; custom 10 días con 0.33 → error de campo; método "Solo rédito" oculta plazo y muestra aviso; "Más condiciones" plegada por defecto; gastos de cierre 3.5 % mín. 3000 máx. 6000 sobre RD$100,000 → monto 3500.00; sobre RD$1,000,000 → 6000.00; vista previa muestra columna seguro y "Recibes" / "Pagarás en total"; garantía "Ahorros" deja elegir cuenta de ahorro y monto; dirección "Me deben" oculta seguros, cierre y garantía de ahorros.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar (archivos < ~400 líneas, textos al ARB). **Step 4:** Run → PASS.
- [ ] **Step 5: Commit** `feat(loans): add RD terms to the loan form`.

### Task 13: Detalle, pagos en UI y respaldo

**Files:**
- Modify: `lib/features/loans/presentation/loan_detail_page.dart`, `loan_summary_card.dart`, `loan_schedule_list.dart`, `pay_installment_sheet.dart`, `extra_payment_sheet.dart`, `loan_actions.dart`, `lib/features/backup/data/json_backup_service.dart`, `lib/features/backup/domain/backup_models.dart`, `lib/l10n/app_es.arb`
- Create: `lib/features/loans/presentation/change_rate_sheet.dart`, `lib/features/loans/presentation/loan_insurances_card.dart`, `lib/features/loans/presentation/loan_rate_history.dart`
- Test: `test/features/loans/presentation/loan_detail_rd_test.dart`, `test/features/backup/loans_rd_backup_test.dart`

**Interfaces:**
- Consumes: Tasks 5, 7, 8, 9.
- [ ] **Step 1: Write the failing tests:**
  - Detalle: resumen con costo real; calendario con columna seguro; "Historial de tasas"; lista de seguros; garantía (tipo + descripción); `interestOnly` muestra "Rédito pagado" y "Capital", y el aviso "Tu deuda no está bajando" (con icono) tras 3 pagos solo rédito.
  - Hoja de pago atrasado: línea "Mora por 10 días de atraso" con 5000 editable a 0; pagar más que el rédito ofrece abono a capital con penalidad propuesta; abono extra muestra penalidad y ahorro neto.
  - "Cambiar tasa": por período o anual, fecha; guardar recalcula; "Deshacer último cambio de tasa".
  - Respaldo: exportar/importar préstamo con 2 cambios de tasa, 2 seguros (uno cerrado) y 1 garantía → idénticos; fusión donde gana el préstamo del respaldo → tasas/seguros/garantías locales tombstone y entrantes escritas; respaldo v4 (sin las tablas) importa con defaults; `kBackupSchemaVersion == 5`; tras importar se generan cuotas de rédito.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar (las tres tablas entran en la regla de préstamo como agregado). **Step 4:** Run → PASS.
- [ ] **Step 5: Commit** `feat(loans): show RD terms in loan detail and back them up`.

### Task 14: Cierre

**Files:**
- Modify: `docs/ROADMAP.md` (parte 4 implementada, rama, spec), ARB sin textos en línea nuevos.

- [ ] **Step 1:** `dart run build_runner build` (restaurar ruido de fin de línea, incl. `windows/flutter`), `flutter analyze` → `No issues found!`, `flutter test` → todo verde. Reportar la salida real.
- [ ] **Step 2:** `flutter build apk --debug`, `flutter build windows --debug`, `flutter build web` → los tres OK.
- [ ] **Step 3: Commit** `docs: mark phase 3 part 4 as implemented`.
