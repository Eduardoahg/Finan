# Fase 3 · Parte 5 — Tarjetas y compras en línea: plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ciclo y aviso de tarjeta, planes de tarjeta (extrafinanciamiento y compra en cuotas) sobre préstamos con cuotas que se anotan solas, y compras en línea con couriers, calculadora y registro estimado vs. real.

**Architecture:** Esquema v6: columnas nuevas en `loans`, `loan_installments`, `transactions`, `user_settings` y tablas `couriers`, `online_purchases`, `card_statement_notes`. Cálculo puro en dominio (`lib/features/cards/domain`, `lib/features/purchases/domain`); los planes de tarjeta son `loans` y se escriben por `DriftLoanRepository`. Respaldo v6.

**Tech Stack:** Flutter 3.50, Drift (+ `dart run drift_dev make-migrations`), Riverpod 3 + generator, freezed, go_router, gen-l10n.

**Spec:** `docs/superpowers/specs/2026-12-12-phase3-cards-online-purchases-design.md` (aprobado 2026-12-12, commit 60915df). Base de préstamos: `docs/superpowers/specs/2026-12-10-phase3-loans-design.md`, `docs/superpowers/specs/2026-12-12-phase3-rd-loans-design.md`.

## Global Constraints

- `CLAUDE.md` manda: dinero `int` minor + moneda; porcentajes en bp (18 % = 1800, 20 % = 2000); tasas `fxRateE8`; `BigInt` + `divRoundHalfEven` (usar `FxConverter.convert` de `lib/core/money/fx_converter.dart`); nada de `double`/`num`; entrada de usuario como texto → `int` (`decimal_parser.dart`); textos en `lib/l10n/app_es.arb`; tokens de `lib/core/theme/`; montos con `AmountText`; ámbar = avisos de tarjeta/préstamos, nunca el único indicador.
- `schemaVersion` 5 → 6 con `from5To6`; no se edita ninguna migración anterior; test de migración obligatorio. `docs/ARCHITECTURE.md` §4.2 se actualiza en la Task 1, antes de las columnas.
- Sin paquetes nuevos.
- La app no escribe en el libro intereses, cargos ni impuestos sin confirmación. **Única excepción:** cuotas de planes de tarjeta, que se anotan solas en su fecha.
- Transfer (no ingreso ni gasto): pagar la tarjeta, capital de cuota de plan (plan → tarjeta), desembolso de extrafinanciamiento. Gasto: interés de cuota, el bien de una compra en cuotas (una sola vez, en `startOn`), courier, impuestos.
- Planes de tarjeta: sin avisos de cuota, sin estado atrasada, sin mora.
- Calculadora: `CIF > umbral` estricto; arancel redondeado primero; ITBIS sobre CIF + arancel redondeado; cada parte convertida y redondeada por separado; total = suma de partes. Peso en décimas de libra; libras cobradas = techo(décimas / 10).
- Defaults de aduana: umbral US$200 (`20000` minor USD), ITBIS `1800` bp, arancel `2000` bp. Aviso de tarjeta: 5 días antes + el día de la fecha límite, 09:00, sin montos.
- Fin de mes: si el mes no tiene `statementDay`/`paymentDueDay`, se usa el último día (igual que `nextDueDate` en `net_worth.dart`).
- Cada tarea: `flutter analyze` 0 y sus tests en verde; commits Conventional Commits en inglés con el trailer del proyecto; nunca `dart format` sobre carpetas enteras.

## Review Focus

1. App sin abrir en meses con un plan de tarjeta: al abrir se anotan de una vez todas las cuotas vencidas hasta hoy, sin duplicar, y una cuota deshecha a mano no se vuelve a anotar → test en Task 5.
2. Tarjeta con `statementDay` 31 en febrero y corte el mismo día de un cargo (cargo con `occurredOn` == día de corte cuenta en el ciclo que cierra ese día) → test en Task 3.
3. Compra en cuotas editada (monto y fecha) después de tener cuotas anotadas: el gasto del bien se actualiza y no se duplica; Σ cuotas = capital + interés → test en Task 4.
4. Calculadora con CIF exactamente US$200.00 (no paga impuestos) y US$200.01 (paga), peso "0.1", courier en DOP con base DOP y en USD → test en Task 7.
5. Respaldo v5 importado en v6 y respaldo v6 con compra enlazada a un gasto y a un plan: enlaces intactos, sin gastos duplicados → test en Task 2.

---

### Task 1: Esquema v6 y ARCHITECTURE

**Files:**
- Modify: `docs/ARCHITECTURE.md` §4.2 (columnas y tablas nuevas; las 3 tablas nuevas a la lista de tablas con bloque de sync)
- Modify: `lib/core/db/tables.dart`, `lib/core/db/indexes.drift`, `lib/core/db/app_database.dart`
- Generate: `lib/core/db/app_database.steps.dart`, `drift_schemas/default/drift_schema_v6.json`, archivos de `make-migrations`
- Test: `test/core/db/migration_test.dart`

**Interfaces:**
- Produces:
  - `loans`: `card_account_id` text null → accounts (`@ReferenceName('cardPlanLoans')`); `card_plan_kind` text null `extraFinancing|installmentPurchase`; `disbursement_account_id` text null → accounts (`@ReferenceName('disbursementLoans')`). CHECK `(card_account_id IS NULL) = (card_plan_kind IS NULL)`; CHECK `card_plan_kind IS NULL OR direction = 'payable'`.
  - `loan_installments.auto_post_skipped` bool def false.
  - `transactions`: `online_purchase_id` text null → online_purchases; `purchase_role` text null `product|courier|taxes`; CHECK `(online_purchase_id IS NULL) = (purchase_role IS NULL)`; índice único parcial `idx_tx_purchase_role (online_purchase_id, purchase_role) WHERE deleted_at IS NULL AND online_purchase_id IS NOT NULL`.
  - `user_settings`: `customs_threshold_minor` int def 20000 (USD minor, ≥ 0); `customs_itbis_bp` int def 1800 (0..10000); `customs_duty_bp` int def 2000 (0..10000).
  - `couriers` (`CourierRow`): `name` 1..60, `currency_code` text(3), `per_lb_minor` ≥ 0, `fixed_fee_minor` ≥ 0.
  - `online_purchases` (`OnlinePurchaseRow`): `name` 1..80; `status` `ordered|received|cancelled` def `ordered`; `ordered_on` text; `courier_id` null → couriers; `base_currency` text(3); `price_usd_minor` ≥ 0; `shipping_usd_minor` ≥ 0; `weight_tenths_lb` ≥ 0; `duty_bp` 0..10000; `itbis_bp` 0..10000; `threshold_usd_minor` ≥ 0; `fx_rate_e8` > 0 (USD → base); `est_product_minor`, `est_courier_minor`, `est_taxes_minor`, `est_total_minor` (base, ≥ 0); `product_loan_id` null → loans; `note` ≤ 500 null. CHECK `est_total_minor = est_product_minor + est_courier_minor + est_taxes_minor`.
  - `card_statement_notes` (`CardStatementNoteRow`): `account_id` → accounts, `statement_on` text, `min_payment_minor` ≥ 0; índice único parcial `(account_id, statement_on) WHERE deleted_at IS NULL`.
- [ ] **Step 1:** Actualizar `docs/ARCHITECTURE.md` §4.2 con todo lo de "Produces".
- [ ] **Step 2: Write the failing tests** en `migration_test.dart`:
  - `v5 → v6 keeps loans, installments, transactions and settings`: sembrar v5 (préstamo `french` con cuotas y un pago, transacción con `loan_id`, settings); migrar; mismas filas, defaults nuevos (`auto_post_skipped = 0`, `customs_itbis_bp = 1800`, `customs_duty_bp = 2000`, `customs_threshold_minor = 20000`), `PRAGMA foreign_key_check` vacío, índices previos presentes.
  - `v6 CHECKs`: rechaza `card_plan_kind` sin `card_account_id`; rechaza plan con `direction = 'receivable'`; rechaza `purchase_role` sin `online_purchase_id`; rechaza segunda transacción viva con el mismo `(online_purchase_id, 'courier')`, la acepta si la primera tiene `deleted_at`; rechaza `online_purchases` con `est_total_minor` ≠ suma; rechaza `customs_itbis_bp = 10001`.
- [ ] **Step 3:** Run `flutter test test/core/db/migration_test.dart` → FAIL (v6 no existe).
- [ ] **Step 4:** Tablas, CHECKs e índices; `schemaVersion => 6`; `from5To6` con `TableMigration` para `loans` y `transactions` (CHECKs nuevos), `addColumn` para `loan_installments` y `user_settings`, crear las 3 tablas. `dart run build_runner build` y `dart run drift_dev make-migrations`.
- [ ] **Step 5:** Run la prueba → PASS; `flutter analyze` 0.
- [ ] **Step 6:** Commit `feat(db): schema v6 for card plans and online purchases`.

### Task 2: Respaldo v6

**Files:**
- Modify: `lib/features/backup/domain/backup_models.dart` (`kBackupSchemaVersion = 6`), `lib/features/backup/data/json_backup_service.dart`
- Test: `test/features/backup/` (archivo nuevo `cards_purchases_backup_test.dart`)

**Interfaces:**
- Consumes: tablas de la Task 1.
- Produces: exportar/importar `couriers`, `online_purchases`, `card_statement_notes` y las columnas nuevas; `_fillV6Defaults` para archivos v5 (mismo patrón que `_fillV5Defaults`). Los planes de tarjeta viajan dentro del agregado préstamo (regla existente). `online_purchases` es un agregado con sus transacciones enlazadas: si gana la compra del respaldo, sus enlaces se aplican; un enlace a una transacción o préstamo inexistente se descarta (no falla la importación).
- [ ] **Step 1: Write the failing tests:** `v6 round trip keeps couriers, purchases, statement notes and links` (dump igual tras exportar/importar en DB vacía; transacciones con `online_purchase_id`/`purchase_role` intactas; `product_loan_id` intacto); `v5 file imports into v6 with defaults` (settings con defaults de aduana, sin compras); `purchase link to a missing transaction is dropped, import succeeds`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implementar en el servicio y modelos.
- [ ] **Step 4:** Run `flutter test test/features/backup` → PASS.
- [ ] **Step 5:** Commit `feat(backup): backup v6 with card plans and online purchases`.

### Task 3: Ciclo de tarjeta y aviso

**Files:**
- Create: `lib/features/cards/domain/card_cycle.dart`, `lib/features/cards/domain/card_statement_note.dart`, `lib/features/cards/data/drift_card_repository.dart`, `lib/features/cards/providers.dart`
- Modify: `lib/features/dashboard/domain/net_worth.dart` (`upcomingCardPayments`), `lib/features/loans/domain/loan_notice_builder.dart` (bloque de tarjetas), sus llamadores
- Test: `test/features/cards/domain/card_cycle_test.dart`, `test/features/cards/data/drift_card_repository_test.dart`, tests existentes de `loan_notice_builder` y `net_worth`

**Interfaces:**
- Produces:
  - `CardCycleDates cardCycleDates({required int statementDay, required int? paymentDueDay, required DateTime today})` → `({DateTime lastStatementOn, DateTime nextStatementOn, DateTime? dueOn})`; `lastStatementOn` = el día de corte más reciente ≤ hoy; `dueOn` = primer `paymentDueDay` > `lastStatementOn`.
  - `CardCycle computeCardCycle({required CardCycleDates dates, required int balanceAtStatementMinor, required List<CardMovement> sinceStatement})` → `({int spentSinceStatementMinor, int dueFromStatementMinor})`. `CardMovement = ({String occurredOn, int amountMinor, bool isCharge})` (cargos: gastos y transferencias que salen de la tarjeta; pagos: transferencias que entran). Corte inclusivo: un movimiento con `occurredOn == lastStatementOn` pertenece al ciclo cerrado. `dueFromStatementMinor = max(0, −balanceAtStatementMinor − Σ pagos desde el corte)`.
  - `CardRepository.watchCycle(String accountId)` → `Stream<CardCycleView>` (fechas + montos + `minPaymentMinor?`); `setMinPayment(String accountId, String statementOn, int? minPaymentMinor)` → `Future<Result<void>>` (null borra lógicamente).
  - `upcomingCardPayments` pasa a recibir los ciclos y lista tarjetas con `dueFromStatementMinor > 0` y `dueOn` no nulo; el aviso usa 5 días antes **y** el día de `dueOn` (tags `soon`/`today`), sin montos.
- [ ] **Step 1: Write the failing tests** (domain): `statement day 31 in February uses Feb 28/29`; `charge on statement day belongs to the closed cycle`; `due from statement subtracts payments after the statement, never negative`; `spent since statement sums charges after the statement only`; `due date in the next month when paymentDueDay < statementDay`.
- [ ] **Step 2: Write the failing tests** (repo + notices): `watchCycle reads balance at statement from transactions`; `setMinPayment stores one live note per statement`; notices: `card with nothing due from last statement gets no notice even with negative balance`; `card notice 5 days before and on due day, no amount in body`.
- [ ] **Step 3:** Run → FAIL.
- [ ] **Step 4:** Implementar dominio, repo (consultas Drift tipadas; saldo al corte = saldo de la tarjeta con transacciones `occurredOn <= lastStatementOn`), cambiar `upcomingCardPayments`, `LoanNoticeBuilder` y la sección de Inicio que los usa.
- [ ] **Step 5:** Run `flutter test test/features/cards test/features/loans test/features/dashboard` → PASS.
- [ ] **Step 6:** Commit `feat(cards): statement cycle, amount due and due-date notice`.

### Task 4: Planes de tarjeta sobre préstamos

**Files:**
- Modify: `lib/features/loans/domain/loan.dart` (`LoanDraft`/`Loan`: `cardAccountId`, `cardPlanKind`, `disbursementAccountId`), `loan_validator.dart`, `lib/features/loans/data/drift_loan_repository.dart`, `loan_notice_builder.dart`, `loan_due_alerts.dart`, la lógica de atrasada/mora en detalle y pago
- Create: `lib/features/loans/domain/card_plan_kind.dart`, `lib/features/cards/data/card_charges_category.dart` ("Intereses y cargos de tarjeta", patrón de `insurance_category.dart`)
- Test: `test/features/loans/data/card_plan_test.dart`, `test/features/loans/domain/loan_validator_test.dart`

**Interfaces:**
- Produces: `enum CardPlanKind { extraFinancing, installmentPurchase }`; `LoanDraft.cardAccountId` (String?), `.cardPlanKind` (CardPlanKind?), `.disbursementAccountId` (String?), `.purchaseCategoryId` (String?, solo `installmentPurchase`); `Loan.isCardPlan`; `LoanRepository.watchCardPlans(String cardAccountId)` → `Stream<List<Loan>>`.
- Reglas:
  - Plan: `direction = payable`, `paymentAccountId = cardAccountId` (tarjeta `creditCard`), método `none` con tasa 0 o `french` con tasa > 0, plazo obligatorio, sin mora/penalidad/seguros/garantía (el validador rechaza con `ValidationFailure`).
  - `extraFinancing`: desembolso (transfer) a `disbursementAccountId` (obligatorio, ≠ tarjeta).
  - `installmentPurchase`: sin desembolso; un gasto por `principalMinor` desde la cuenta oculta del préstamo, fecha `startOn`, categoría `purchaseCategoryId` (obligatoria), `loanId` = plan; **reemplaza** el saldo inicial de la cuenta oculta. Editar monto/fecha/categoría actualiza ese gasto en la misma transacción SQL; borrar el plan lo borra lógicamente.
  - `disbursementAccountId` no nulo en préstamos normales → el desembolso va ahí; null → `paymentAccountId` (comportamiento actual).
  - Planes de tarjeta excluidos de: avisos de cuota (`LoanNoticeBuilder`), alertas de vencida (`loan_due_alerts.dart`), estado/etiqueta "atrasada" y propuesta de mora. Siguen en próximos movimientos y proyección.
- [ ] **Step 1: Write the failing tests:** `extra financing disburses to the chosen account and pays from the card`; `installment purchase records one expense on startOn and no opening balance` (reportes: un gasto; saldo cuenta oculta = −principal); `editing amount and date of an installment purchase updates the expense, never duplicates` (Review Focus 3, con 2 cuotas ya pagadas: Σ cuotas = capital + interés); `deleting a plan soft-deletes its purchase expense`; `card plan rejects late fee, insurance and receivable`; `card plans get no installment notices and no overdue alert`; `normal loan with disbursementAccountId disburses there`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Run `flutter test test/features/loans` → PASS.
- [ ] **Step 5:** Commit `feat(loans): card plans for extra financing and installment purchases`.

### Task 5: Cuotas de planes que se anotan solas

**Files:**
- Modify: `lib/features/loans/domain/loan_repository.dart`, `drift_loan_repository.dart`, `lib/features/recurring/presentation/recurring_runner.dart`, `lib/features/backup/presentation/backup_page.dart`
- Test: `test/features/loans/data/card_plan_autopost_test.dart`

**Interfaces:**
- Produces: `Future<int> LoanRepository.postDueCardPlanInstallments({required String today})` → número de cuotas anotadas. Para cada plan activo, cada cuota `due` con `dueOn <= today` y `auto_post_skipped = false`, en orden de `seq`: `payInstallment` con la cuota completa desde la tarjeta, `paidOn = dueOn` (capital transfer plan → tarjeta; interés gasto en la tarjeta con categoría "Intereses y cargos de tarjeta"). Idempotente.
- `deleteLastPayment` en un plan marca `auto_post_skipped = true` en la cuota que deshace; volver a pagarla a mano la limpia.
- Se llama tras `ensureInterestOnlyInstallments` en `recurring_runner.dart` y tras importar en `backup_page.dart` (try/catch + `AppLogger`, como el hook de solo rédito).
- [ ] **Step 1: Write the failing tests:** `posts all overdue installments once after months closed` (Review Focus 1: correr dos veces, mismo resultado); `does not post future installments`; `undone installment is not posted again`; `manual pay of a skipped installment clears the flag`; `interest goes to the card charges category and capital is a transfer` (reportes: solo el interés como gasto).
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implementar y conectar los dos llamadores.
- [ ] **Step 4:** Run `flutter test test/features/loans test/features/backup test/features/recurring` → PASS.
- [ ] **Step 5:** Commit `feat(loans): post card plan installments on their due date`.

### Task 6: Pantallas de tarjeta

**Files:**
- Modify: `lib/features/accounts/presentation/account_detail_page.dart` (bloques para `creditCard`)
- Create: `lib/features/cards/presentation/card_cycle_card.dart`, `card_plans_card.dart`, `card_plan_form_page.dart`, `min_payment_dialog.dart`
- Modify: `lib/app/router.dart` (ruta `/accounts/:id/plans/new` y `/accounts/:id/plans/:loanId`→ detalle de préstamo existente), `lib/l10n/app_es.arb`
- Test: `test/features/cards/presentation/card_screens_test.dart`

**Interfaces:**
- Consumes: `CardRepository.watchCycle`, `setMinPayment` (Task 3); `LoanRepository.watchCardPlans`, `create`/`update` con campos de plan (Task 4).
- UI: "Este ciclo" (gastado desde el corte, próximo corte); "A pagar" (monto del último corte, fecha límite, pago mínimo editable, botón Pagar tarjeta → formulario de transferencia existente con destino la tarjeta); "Cuotas" (planes con cuotas pagadas/total, próxima cuota, falta por pagar; botón nuevo plan). Formulario: tipo, nombre, monto, cuotas, tasa (mensual/anual como préstamos, 0 permitido), primera cuota, cuenta destino (extrafinanciamiento) o categoría (compra en cuotas). Decisión de la tarea (spec "lo decide el builder"): los planes se muestran **solo** dentro de la tarjeta; la lista de Préstamos los excluye.
- [ ] **Step 1: Write the failing widget tests:** `card detail shows spent since statement and amount due` (con `AmountText`, privacidad oculta montos); `min payment saves and shows`; `new installment purchase plan appears in the card's list and not in Loans`; `extra financing form requires a destination account`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implementar (textos al ARB, tokens, ámbar en "A pagar" cuando faltan ≤ 5 días, con icono y texto).
- [ ] **Step 4:** Run `flutter test test/features/cards test/features/loans` → PASS.
- [ ] **Step 5:** Commit `feat(cards): card detail with cycle, amount due and plans`.

### Task 7: Calculadora de aduana (dominio)

**Files:**
- Create: `lib/features/purchases/domain/customs_estimate.dart`
- Test: `test/features/purchases/domain/customs_estimate_test.dart`

**Interfaces:**
- Produces: `CustomsEstimate estimateCustoms(CustomsInput i)`.
  - `CustomsInput`: `priceUsdMinor`, `shippingUsdMinor`, `weightTenthsLb`, `courierPerLbMinor`, `courierFixedMinor`, `courierCurrency` (USD o base), `dutyBp`, `itbisBp`, `thresholdUsdMinor`, `baseCurrency`, `fxRateE8` (USD → base); `courierOverrideMinor` (int?, en `courierCurrency`, reemplaza el cálculo por libra).
  - `CustomsEstimate`: `cifUsdMinor`, `taxable` (bool), `dutyUsdMinor`, `itbisUsdMinor`, `chargedLb`, `productMinor`, `courierMinor`, `taxesMinor`, `totalMinor` (todos en base).
  - Algoritmo: `cif = price + shipping`; `taxable = cif > threshold`; `duty = taxable ? round(cif × dutyBp / 10000) : 0`; `itbis = taxable ? round((cif + duty) × itbisBp / 10000) : 0` (half-even, BigInt); `chargedLb = ceil(weightTenthsLb / 10)`; `courierNative = override ?? chargedLb × perLb + fixed`; `productMinor = convert(cif)`; `courierMinor = courierCurrency == base ? courierNative : convert(courierNative)`; `taxesMinor = convert(duty) + convert(itbis)`; `totalMinor = product + courier + taxes`. `convert` = `FxConverter.convert(USD → base, fxRateE8)`.
- Parseo del peso: `int? parseWeightTenths(String input)` acepta `"3"`, `"3.5"`, `"0.1"`, rechaza más de un decimal y negativos.
- [ ] **Step 1: Write the failing tests** (Review Focus 4): `CIF of exactly 200.00 USD pays no taxes`; `CIF of 200.01 USD pays duty then ITBIS on CIF + rounded duty` (valores exactos con fx 58.75 → `5875000000`); `weight 0.1 lb charges 1 lb`; `courier in base currency is not converted`; `courier override replaces per-pound`; `total always equals the sum of parts` (tabla de 6 casos); `parseWeightTenths rejects "1.25" and "-1"`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Run → PASS.
- [ ] **Step 5:** Commit `feat(purchases): customs and courier estimate`.

### Task 8: Couriers y ajustes de aduana

**Files:**
- Create: `lib/features/purchases/domain/courier.dart`, `lib/features/purchases/data/drift_courier_repository.dart`, `lib/features/purchases/presentation/couriers_page.dart`, `customs_settings_section.dart`
- Modify: `lib/features/settings/...` (repositorio/proveedor de settings: leer/guardar `customs_*`), `lib/features/settings/presentation/more_page.dart` (entrada "Compras en línea" con Couriers y Ajustes de aduana), `lib/app/router.dart` (`/more/purchases`, `/more/purchases/couriers`), `app_es.arb`
- Test: `test/features/purchases/data/drift_courier_repository_test.dart`, `test/features/purchases/presentation/couriers_page_test.dart`

**Interfaces:**
- Produces: `Courier` (freezed: `id`, `name`, `currencyCode`, `perLbMinor`, `fixedFeeMinor`); `CourierRepository.watchAll()`, `create`, `update`, `delete` (lógico) → `Result`; validación: nombre 1..60, moneda USD o la base, montos ≥ 0. `CustomsSettings` (`thresholdUsdMinor`, `itbisBp`, `dutyBp`) con `watch()`/`save()` en el repositorio de settings; validación 0..10000 bp, umbral ≥ 0.
- [ ] **Step 1: Write the failing tests:** repo CRUD + validación (moneda EUR rechazada); `customs settings default to 200.00 USD, 18 %, 20 % and save`; widget `add courier and see it listed`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Run `flutter test test/features/purchases test/features/settings` → PASS.
- [ ] **Step 5:** Commit `feat(purchases): couriers and customs settings`.

### Task 9: Registro de compras en línea (datos)

**Files:**
- Create: `lib/features/purchases/domain/online_purchase.dart`, `online_purchase_repository.dart`, `lib/features/purchases/data/drift_online_purchase_repository.dart`, `customs_category.dart` ("Impuestos y aduana")
- Modify: `lib/features/transactions/data/drift_transaction_repository.dart` (las transacciones enlazadas siguen editables en monto/cuenta/fecha; borrar una enlazada quita el enlace)
- Test: `test/features/purchases/data/drift_online_purchase_repository_test.dart`

**Interfaces:**
- Consumes: `estimateCustoms` (Task 7); `Courier` (Task 8); `LoanRepository.watchCardPlans` (Task 4).
- Produces: `OnlinePurchase` (freezed, campos de la tabla + `parts: List<PurchasePart>`); `PurchasePart = ({PurchaseRole role, String transactionId, int baseAmountMinor})`; `OnlinePurchaseRepository`:
  - `watchAll()` (pedidas primero, luego por `orderedOn` desc), `watch(String id)`.
  - `createFromEstimate({required String name, required CustomsInput input, required CustomsEstimate estimate, String? courierId, required String orderedOn})` → `Result<String>`.
  - `receive(String id, {required ReceiveDraft d})` → `Result<void>`: en una transacción SQL crea o enlaza las partes. `ReceiveDraft`: `product` = `NewExpense` | `LinkExpense(transactionId)` | `LinkCardPlan(loanId)` | null; `courier`, `taxes` = `NewExpense?` (cuenta, monto, moneda, fecha, categoría; courier e impuestos por defecto "Impuestos y aduana"). Estado → `received`.
  - `cancel(String id)`, `delete(String id)` (lógico; quita enlaces, no borra gastos).
  - "Real" = Σ `baseAmountMinor` de las partes; con `LinkCardPlan` el real del producto = `principalMinor` del plan convertido a base con la tasa guardada si la moneda difiere.
- Reglas de enlace: solo gastos (`kind = expense`) sin `loanId` y sin otra compra; enlazar no cambia monto ni categoría; `LinkCardPlan` solo planes `installmentPurchase`.
- [ ] **Step 1: Write the failing tests:** `create from estimate stores the estimate and status ordered`; `receive with new expenses creates three expenses linked by role` (reportes: courier e impuestos en "Impuestos y aduana"); `linking an existing expense does not create another` (conteo de transacciones igual); `cannot link a loan expense or an expense already linked`; `linking a card plan uses its principal as the real product amount`; `estimate vs real totals in base currency`; `deleting a purchase keeps the expenses and clears the links`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Run `flutter test test/features/purchases test/features/transactions` → PASS.
- [ ] **Step 5:** Commit `feat(purchases): online purchase record with estimate and real parts`.

### Task 10: Pantallas de compras en línea

**Files:**
- Create: `lib/features/purchases/presentation/customs_calculator_page.dart`, `online_purchases_page.dart`, `online_purchase_detail_page.dart`, `receive_purchase_sheet.dart`
- Modify: `lib/app/router.dart` (`/more/purchases` lista, `/more/purchases/new` calculadora, `/more/purchases/:id`), `more_page.dart`, `app_es.arb`
- Test: `test/features/purchases/presentation/purchase_screens_test.dart`

**Interfaces:**
- Consumes: Tasks 7–9; tasa USD → base de `watchLatestToBase` (editable en la calculadora; si no hay tasa, el campo es obligatorio).
- UI: calculadora (precio, envío a Miami, peso, courier, arancel %, tasa) con desglose en vivo (CIF, impuestos sí/no con el umbral, arancel, ITBIS, courier, total) y aviso fijo "Es una estimación; aduanas y el courier deciden el monto final."; "Guardar como compra" pide nombre. Lista: pedidas arriba. Detalle: estimado vs. real por parte y total (`AmountText`), botón "Recibí el paquete" → hoja con las tres partes (producto: nuevo gasto / enlazar gasto / enlazar plan de cuotas).
- [ ] **Step 1: Write the failing widget tests:** `calculator shows no taxes at 200.00 and taxes at 200.01`; `save as purchase lists it as ordered`; `receive with a linked expense shows estimate vs real`; `privacy mode hides all amounts`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implementar (navegación responsiva existente; textos al ARB; tokens).
- [ ] **Step 4:** Run `flutter test test/features/purchases` → PASS.
- [ ] **Step 5:** Commit `feat(purchases): calculator, purchase list and receive flow`.

### Task 11: Cierre

**Files:**
- Modify: `docs/ROADMAP.md` (parte 5 implementada en su rama, sin fusionar; Fase 3 completa pendiente de merge)

- [ ] **Step 1:** `dart run build_runner build`; restaurar archivo por archivo solo el ruido de formato/fin de línea (incluido `windows/flutter`).
- [ ] **Step 2:** `flutter analyze` → "No issues found!".
- [ ] **Step 3:** `flutter test` → todo en verde.
- [ ] **Step 4:** `flutter build apk --debug`, `flutter build windows --debug`, `flutter build web` → los tres "Built".
- [ ] **Step 5:** Revisar que no haya textos nuevos en línea fuera del ARB en las carpetas tocadas.
- [ ] **Step 6:** Commit `docs: mark phase 3 part 5 as implemented`.
