# Fase 3 · Parte 3 — Ahorro con rendimiento y metas: plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Cuentas de ahorro con rendimiento estimado (tasa con historial, compuesto/simple, ISR, certificados, tipos de cooperativa), metas de ahorro con aportes reales, ritmo sugerido y alertas de meta atrasada y certificado por vencer.

**Architecture:** Dos features nuevas: `lib/features/savings` (perfil de rendimiento, historial de tasas y un motor de interés puro que estima, compara y proyecta sin escribir en el libro) y `lib/features/goals` (metas + aportes vinculados a transferencias reales). Esquema v4 en una migración que además reconstruye `transactions` para la FK de `loan_id`. Las alertas reutilizan la tarjeta ámbar de Inicio y el `NoticeHub` con una fuente nueva `savings`.

**Tech Stack:** Flutter 3.50, Drift (+ `drift_dev make-migrations`), Riverpod 3 + generator, freezed, go_router, gen-l10n, `flutter_local_notifications` (ya instalado).

**Spec:** `docs/superpowers/specs/2026-12-11-phase3-savings-goals-design.md` (investigación de apoyo: `docs/research/2026-12-11-rd-ahorro-prestamos.md`)

## Global Constraints

- Dinero solo `int` minor + ISO-4217; tasa de interés `rate_bp` 0–100 000 nominal anual; retención y penalidad en bp 0–10 000. `BigInt` + `divRoundHalfEven` (`lib/core/money/rounding.dart`). Nada de `double`/`num`.
- **Solo estimación:** ningún código de `savings` escribe transacciones. Aportes y retiros de metas son `transfer` (nunca ingreso ni gasto).
- Devengo: cada día d suma `saldo_al_cierre_de_d × rate_bp(d)` sin redondear; al cerrar período `bruto = halfEven(acum / (10000 × day_count))`, `retención = halfEven(bruto × withholding_bp / 10000)`, `neto = bruto − retención`.
- Importar `package:material_ui/material_ui.dart`. Textos nuevos en `lib/l10n/app_es.arb`. Colores de `lib/core/theme/` (`savings` azul pizarra; `warning` ámbar para alertas). Montos con `AmountText`. Color nunca único indicador.
- Dominio sin Flutter/Drift; errores `Result`/`Failure`. IDs `IdGenerator`, fechas `LocalDates`, tiempo `Clock`.
- Logs con `AppLogger`, sin montos ni nombres. Notificaciones **sin montos**; Web sin notificaciones.
- Sin paquetes nuevos. La migración v3 no se edita.
- Antes de cada commit: `dart run build_runner build` (restaurar ruido de solo fin de línea, incluido `windows/flutter/*`), `flutter analyze` 0 issues, `flutter test` verde.

## Review Focus

1. **Cuenta de ahorro vieja a la que se le agrega rendimiento hoy** → la primera tasa vale desde `openingDate` (por defecto) y el estimado de meses pasados no sale en 0. Test en Task 4.
2. **Gastar dinero de una cuenta que respalda metas** → no se bloquea; "no asignado" queda negativo y cuenta y metas muestran "Faltan … para respaldar tus metas". Test en Task 7.
3. **Retiro de meta mayor que su progreso, o asignar más de lo no asignado** → `ValidationFailure` y nada escrito. Test en Task 7.
4. **Editar o borrar desde Movimientos una transferencia de aporte** → rechazado (`ValidationFailure {'goal'}`), igual que los movimientos de préstamo. Test en Task 7.
5. **Respaldo con la misma tasa (`account_id`, `effective_on`) en ambos lados y distinto `id`** → la fusión no choca con el índice único; gana la fila más reciente. Test en Task 10.

---

### Task 1: Esquema v4, migración (incluye FK `transactions.loan_id`) y documentos

**Files:**
- Modify: `docs/ROADMAP.md` (Fase 3: parte 3 = ahorro y metas según el spec; partes 4–6 como en "No objetivos" del spec), `docs/ARCHITECTURE.md` §4.2 (tablas nuevas, `savings_goals.account_id` obligatorio, `start_on`, `achieved_on`, `notes`; `goal_contributions.kind/occurred_on`; FK `loan_id` ya hecha), antes del código.
- Modify: `lib/core/db/tables.dart`, `lib/core/db/app_database.dart`
- Generated: `drift_schemas/default/drift_schema_v4.json`, `lib/core/db/app_database.steps.dart`, `test/drift/default/...`
- Test: `test/core/db/migration_test.dart`

**Interfaces:**
- Produces: tablas `SavingsProfiles` (`SavingsProfileRow`), `SavingsRates` (`SavingsRateRow`), `SavingsGoals` (`SavingsGoalRow`), `GoalContributions` (`GoalContributionRow`) con las columnas del spec §Datos + `SyncColumns`; índices únicos parciales (`WHERE deleted_at IS NULL`) `idx_savings_profile_account (account_id)`, `idx_savings_rate_day (account_id, effective_on)`, `idx_goal_contribution_tx (goal_id, transaction_id)`; índices `idx_goals_account (account_id)`, `idx_goal_contributions_goal (goal_id)`; `Transactions.loanId` con `.references(Loans, #id)`; `schemaVersion => 4`.

- [ ] **Step 1:** Actualizar ROADMAP y ARCHITECTURE.
- [ ] **Step 2:** Tablas y `CHECK`: `institution IN ('bank','association','cooperative','other')`; `kind IN ('demand','contributions','programmed','christmas','certificate')`; `compounding IN ('none','monthly','quarterly','annual','atMaturity')`; `day_count IN (360,365)`; `withholding_bp BETWEEN 0 AND 10000`; `(kind = 'certificate') = (start_on IS NOT NULL AND term_months IS NOT NULL AND maturity_on IS NOT NULL AND auto_renew IS NOT NULL AND payout IS NOT NULL AND early_penalty_bp IS NOT NULL)`; `term_months BETWEEN 1 AND 600`; `payout IN ('reinvest','account')`; `payout <> 'account' OR payout_account_id IS NOT NULL`; `compounding <> 'atMaturity' OR kind = 'certificate'`; `kind <> 'christmas' OR compounding = 'none'`; `rate_bp BETWEEN 0 AND 100000`; metas: `target_minor > 0`, `status IN ('active','achieved','archived')`, `deadline IS NULL OR deadline > start_on`; aportes: `kind IN ('deposit','withdrawal','assign','release')`, `(kind IN ('deposit','withdrawal')) = (transaction_id IS NOT NULL)`, `(kind IN ('deposit','assign') AND amount_minor > 0) OR (kind IN ('withdrawal','release') AND amount_minor < 0)`. FKs a `accounts`, `savings_goals`, `transactions`.
- [ ] **Step 3:** `from3To4`: crear tablas e índices; reconstruir `transactions` con `m.alterTable(TableMigration(schema.transactions))` con `PRAGMA foreign_keys = OFF` durante la reconstrucción; antes, poner `loan_id = NULL` en filas cuyo `loan_id` no exista en `loans` (huérfanas; log solo con el conteo); después, `PRAGMA foreign_key_check` vacío y todos los índices de `transactions` presentes (`idx_tx_loan`, `idx_tx_recurring_occurrence`, los de Fase 1). `build_runner` + `dart run drift_dev make-migrations`.
- [ ] **Step 4:** Tests: `v3 → v4 conserva transacciones, préstamos, cuotas y pagos` (inserta en v3 un préstamo con transacción vinculada y una transacción normal; migra; filas idénticas columna a columna); `v3 → v4 limpia loan_id huérfano`; `insertar transacción con loan_id inexistente falla en v4`; `perfil duplicado vivo para una cuenta falla; con el anterior borrado, se permite`; `aporte deposit sin transaction_id falla`; `assign con monto negativo falla`; `índices de transactions presentes tras migrar` (consulta `sqlite_master`).
- [ ] **Step 5:** `flutter test test/core/db test/features/transactions test/features/loans` → PASS; analyze 0.
- [ ] **Step 6:** Commit `feat(db): add savings and goals schema v4`.

### Task 2: Entidades y validador de rendimiento

**Files:**
- Create: `lib/features/savings/domain/savings_profile.dart` (freezed), `lib/features/savings/domain/savings_validator.dart`
- Test: `test/features/savings/domain/savings_validator_test.dart`

**Interfaces:**
- Produces: enums `SavingsInstitution {bank, association, cooperative, other}`, `SavingsKind {demand, contributions, programmed, christmas, certificate}`, `Compounding {none, monthly, quarterly, annual, atMaturity}`, `CertificatePayout {reinvest, account}`; `SavingsRate {id, accountId, rateBp, effectiveOn}`; `SavingsProfile {id, accountId, institution, kind, compounding, dayCount, withholdingBp, lockedUntil?, startOn?, termMonths?, maturityOn?, autoRenew?, payout?, payoutAccountId?, earlyPenaltyBp?}`; `SavingsProfileDraft` (mismos campos sin `id` obligatorio, sin `maturityOn`, + `initialRateBp`, `initialRateFrom`); `SavingsDefaults.forInstitution(SavingsInstitution, SavingsKind) -> ({Compounding compounding, int withholdingBp})` (banco/asociación/cooperativa → mensual, 1000; `christmas` → `none`; `certificate` → `atMaturity`); `SavingsValidator.validate(SavingsProfileDraft d, {required AccountType accountType, required String accountOpeningDate}) -> Map<String, String>`; `RateParser.parse(String text) -> int?` (texto "6,50" / "6.5" / "6" → 650; > 2 decimales o fuera de 0–1000 % → null).

- [ ] **Step 1:** Tests (claves): cuenta no `savings` → `account`; `rateBp` fuera de 0–100 000 → `rate`; `withholdingBp` fuera de 0–10 000 → `withholding`; `christmas` con `compounding ≠ none` → `compounding`; `atMaturity` sin certificado → `compounding`; certificado sin `termMonths` / con 0 o 601 → `term`; certificado `payout account` sin cuenta o con la misma cuenta → `payoutAccount`; `earlyPenaltyBp` fuera de rango → `penalty`; `programmed` con `lockedUntil` ≤ `openingDate` → `lockedUntil`; `initialRateFrom` mal formado → `rateFrom`; borrador válido → vacío. `RateParser`: "6,50"→650, "6.5"→650, "0"→0, "0,25"→25, "6,505"→null, "-1"→null, "1000,01"→null.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(savings): add savings profile entities and validator`.

### Task 3: Motor de interés

**Files:**
- Create: `lib/features/savings/domain/interest_engine.dart`, `lib/features/savings/domain/rate_schedule.dart`
- Test: `test/features/savings/domain/interest_engine_test.dart`

**Interfaces:**
- Produces:
  - `RateSchedule(List<SavingsRate> rates)` con `int rateOn(String date)` (fila con mayor `effectiveOn` ≤ `date`; si no hay, 0).
  - `typedef BalanceChange = ({String date, int deltaMinor});`
  - `typedef PeriodClose = ({String date, int grossMinor, int withholdingMinor, int netMinor});`
  - `InterestTerms {Compounding compounding; int dayCount; int withholdingBp; SavingsKind kind; String? maturityOn}` (constructor `InterestTerms.of(SavingsProfile)`).
  - `InterestEngine.run({required int openingBalanceMinor, required String from, required String to, List<BalanceChange> changes = const [], required RateSchedule rates, required InterestTerms terms, required bool capitalize}) -> InterestRun` con `InterestRun {List<PeriodClose> closes; int pendingGrossMinor; int pendingNetMinor; int endBalanceMinor}`. Días `from..to` inclusive; cada día aplica primero los `changes` de esa fecha y luego devenga. Cierres: `monthly` último día del mes; `quarterly` 31-mar/30-jun/30-sep/31-dic; `annual` 31-dic; `atMaturity` el día anterior a `maturityOn` (el día del vencimiento no devenga); `none` sin cierres salvo `christmas`, que cierra el 15-dic. `capitalize: true` suma `netMinor` al saldo tras cada cierre (excepto `none`).
  - `InterestEngine.project({required int balanceMinor, required String today, required List<int> horizonsMonths, int monthlyContributionMinor = 0, required int rateBp, required InterestTerms terms}) -> List<({int months, int balanceMinor, int interestNetMinor})>`: desde el día siguiente a `today` hasta `today + N meses` (fin de mes ajustado); aporte el día 1 de cada mes; `capitalize: true`; `interestNetMinor` = Σ netos cerrados + neto pendiente.
  - `CertificateMath.maturity(String startOn, int termMonths) -> String`; `CertificateMath.atMaturity({required int principalMinor, required String startOn, required String maturityOn, required RateSchedule rates, required InterestTerms terms}) -> PeriodClose`; `CertificateMath.cancelToday({..., required String today, required int earlyPenaltyBp}) -> ({int grossMinor, int penaltyMinor, int withholdingMinor, int netMinor})` (penalidad sobre bruto, retención sobre bruto − penalidad); `CertificateMath.nextTerm({required String maturityOn, required int termMonths, required String today}) -> String` (siguiente vencimiento > `today`).
- [ ] **Step 1:** Tests (valores calculados a mano; saldo 100 000 000 minor = RD$1 000 000, salvo indicación):
  - Enero 2027, 600 bp, base 360, mensual, retención 1000 → cierre `2027-01-31` bruto 516 667, retención 51 667, neto 465 000. Base 365 → 509 589 / 50 959 / 458 630.
  - Capitalizando ene–mar → febrero bruto 468 837, neto 421 953; marzo bruto 521 249, neto 469 124; `endBalanceMinor` 101 356 077. Sin capitalizar, febrero usa saldo 100 000 000.
  - Cambio de tasa `2027-01-16` a 1200 bp → bruto de enero 783 333.
  - `none` (no navideño) ene–feb → sin cierres, `pendingGrossMinor` 983 333.
  - `quarterly` ene–mar → un cierre `2027-03-31`: 1 500 000 / 150 000 / 1 350 000.
  - Navideño 1 000 000 minor, 1200 bp, retención 0, `2027-12-01..2027-12-20` → cierre `2027-12-15` bruto 5 000; `pendingGrossMinor` 1 667.
  - JPY (exp 0): 1 000 000, 10 bp, enero → bruto 86. KWD (exp 3) y tasa 0 → bruto 0; saldo 0 → 0.
  - `changes`: depósito el día 16 cuenta desde ese día.
  - Certificado 50 000 000, 835 bp, base 360, retención 1000, `2027-01-01` + 6 meses → `maturityOn` `2027-07-01`; al vencer bruto 2 099 097, retención 209 910, neto 1 889 187. Cancelar el `2027-04-01` con penalidad 1000 → bruto 1 043 750, penalidad 104 375, retención 93 938, neto 845 437. `nextTerm` con `today` `2027-08-01` → `2028-01-01`. `maturity('2027-08-31', 6)` → `2028-02-29`.
  - `project` 3 meses desde `today` `2026-12-31` con los datos de enero = `run` ene–mar capitalizando (101 356 077).
- [ ] **Step 2:** FAIL. **Step 3:** Implementar (acumulador `BigInt`, sin redondeo hasta el cierre). **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(savings): add interest engine`.

### Task 4: Repositorio de rendimiento y estimado vs. real

**Files:**
- Create: `lib/features/savings/domain/savings_repository.dart`, `lib/features/savings/data/drift_savings_repository.dart`, `lib/features/savings/domain/interest_comparison.dart`, `lib/features/savings/providers.dart`
- Test: `test/features/savings/data/savings_repository_test.dart`, `test/features/savings/domain/interest_comparison_test.dart`

**Interfaces:**
- Consumes: `SavingsValidator` (T2), `InterestEngine` (T3), `InterestCategory.find(db, 'income')`.
- Produces: `abstract interface class SavingsRepository { Stream<SavingsProfile?> watchProfile(String accountId); Stream<List<SavingsRate>> watchRates(String accountId); Stream<List<SavingsProfile>> watchProfiles(); Future<Result<SavingsProfile>> saveProfile(SavingsProfileDraft d); Future<Result<void>> deleteProfile(String accountId); Future<Result<SavingsRate>> addRate(String accountId, {required int rateBp, required String effectiveOn}); Future<Result<void>> deleteRate(String rateId); Stream<AccountActivity> watchActivity(String accountId, {required String from}); }` con `AccountActivity {int openingBalanceMinor /* saldo al cierre del día anterior a from */; List<BalanceChange> changes; Map<String, int> realInterestByMonth /* 'YYYY-MM' → Σ ingresos categoría intereses */}`. `InterestComparison.lastMonths({required AccountActivity activity, required RateSchedule rates, required InterestTerms terms, required String today, int months = 6}) -> List<({String month, int estimatedNetMinor, int realMinor})>` (mes en curso = estimado a hoy, sin cierre). Providers: `savingsRepositoryProvider`, `savingsProfileProvider(accountId)`, `savingsRatesProvider(accountId)`, `interestComparisonProvider(accountId)`, `savingsProjectionProvider(accountId, monthlyContributionMinor, customMonths)` (`customMonths` `int?` 1–600; horizontes 3, 6, 12, 24 + `customMonths` si no es null y no repetido).
- [ ] **Step 1:** Tests: `saveProfile` crea perfil + primera tasa en una transacción con `effectiveOn` = `initialRateFrom` (por defecto el `openingDate` de la cuenta) (Review Focus 1); certificado calcula `maturityOn`; segundo `saveProfile` sobre la misma cuenta actualiza (no duplica); `addRate` con fecha repetida → `ValidationFailure {'rateFrom'}`; `deleteRate` de la única tasa → `ValidationFailure`; `deleteProfile` borra lógicamente perfil y tasas; para certificados con `payout account`, `realInterestByMonth` suma la cuenta de pago; ninguna operación crea transacciones (cuenta de transacciones igual antes y después). `InterestComparison`: cuenta abierta en 2026 con tasa desde su apertura → los 6 meses tienen estimado > 0; meses con interés registrado muestran `realMinor`.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(savings): add savings repository and interest comparison`.

### Task 5: UI de rendimiento en cuentas

**Files:**
- Create: `lib/features/savings/presentation/savings_profile_section.dart` (campos del formulario), `lib/features/savings/presentation/savings_yield_card.dart` (detalle: tasa vigente, estimado del mes, tabla 6 meses, botón "Registrar interés real"), `lib/features/savings/presentation/savings_projection_card.dart` (filas 3/6/12/24 meses + campo "Otro plazo" de 1 a 600 meses que agrega una fila, y campo de aporte mensual; ninguno se guarda), `lib/features/savings/presentation/certificate_card.dart`, `lib/features/savings/presentation/new_rate_sheet.dart`, `lib/features/savings/presentation/withdrawal_lock.dart` (función pura `WithdrawalLock.reason(SavingsProfile?, String date) -> SavingsLockReason?` en `lib/features/savings/domain/withdrawal_lock.dart` + diálogo)
- Modify: `lib/features/accounts/presentation/account_form_page.dart`, `lib/features/accounts/presentation/account_detail_page.dart`, `lib/features/transactions/presentation/transaction_form_page.dart` (confirmación antes de guardar un gasto o transferencia saliente de una cuenta bloqueada), `lib/l10n/app_es.arb`
- Test: `test/features/savings/domain/withdrawal_lock_test.dart`, `test/features/savings/presentation/savings_account_widgets_test.dart`

**Interfaces:**
- Consumes: providers de T4; `TransactionFormPage` existente.
- Produces: `SavingsLockReason {contributions, programmed(String until), certificate(String maturityOn)}`.
- [ ] **Step 1:** Tests: `WithdrawalLock` → `contributions` siempre; `programmed` solo antes de `lockedUntil`; certificado solo antes de `maturityOn`; `demand`/sin perfil → null. Widget: crear cuenta `savings` con rendimiento cooperativa 6,50 % → perfil guardado con 650 bp y retención 1000; la línea "Las cooperativas no están cubiertas por el Fondo de Contingencia" aparece solo en cooperativas; el detalle muestra la tabla de 6 meses; la proyección muestra filas de 3, 6, 12 y 24 meses y cambia al escribir un aporte mensual; escribir 36 en "Otro plazo" agrega la fila de 36 meses; 0 o 601 muestra error y no agrega fila; "Nueva tasa desde…" agrega una fila; guardar un gasto desde una cuenta de aportaciones pide confirmación y "Cancelar" no guarda; modo privacidad oculta todos los montos de las tarjetas.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar (responsivo como el resto del detalle de cuenta). **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(savings): show yield, projection and certificates on accounts`.

### Task 6: Entidades de metas, ritmo y atraso

**Files:**
- Create: `lib/features/goals/domain/goal.dart` (freezed), `lib/features/goals/domain/goal_validator.dart`, `lib/features/goals/domain/goal_pace.dart`
- Test: `test/features/goals/domain/goal_validator_test.dart`, `test/features/goals/domain/goal_pace_test.dart`

**Interfaces:**
- Produces: enums `GoalStatus {active, achieved, archived}`, `ContributionKind {deposit, withdrawal, assign, release}`; `Goal {id, name, targetMinor, currencyCode, accountId, startOn, deadline?, status, achievedOn?, colorToken, icon?, notes?, progressMinor}`; `GoalContribution {id, goalId, kind, transactionId?, amountMinor, occurredOn}`; `GoalDraft`; `GoalValidator.validate(GoalDraft d, {required Map<String, AccountFacts> accounts}) -> Map<String, String>`; `GoalPace.monthsBetween(String from, String to) -> int`; `GoalPace.suggestedMonthly({required int targetMinor, required int progressMinor, required String today, required String deadline}) -> int?` (null si ya llegó o la fecha pasó); `GoalPace.expectedByToday(Goal g, String today) -> int?`; `GoalPace.isBehind(Goal g, String today) -> bool`; `GoalPace.isPastDeadline(Goal g, String today) -> bool`; `GoalPace.averageMonthly(List<GoalContribution> c, String today) -> int` (Σ neto de los últimos 3 meses / 3, half-even); `GoalPace.reachDate({required int remainingMinor, required int monthlyMinor, required String today}) -> String?`; `GoalPace.reachDateWithInterest({required int progressMinor, required int targetMinor, required int monthlyMinor, required String today, required int rateBp, required InterestTerms terms}) -> String?` (simulación mes a mes con `InterestEngine.project`; null pasado 600 meses); `GoalTemplates.christmasDeadline(String today) -> String`.
- [ ] **Step 1:** Tests: validador (nombre vacío/>80 → `name`; objetivo ≤ 0 o > `kMaxAbsMinor` → `target`; cuenta inexistente/archivada/de préstamo → `account`; `deadline ≤ startOn` → `deadline`; moneda distinta a la de la cuenta → `currency`). `monthsBetween('2027-01-10','2027-07-15')` = 6, `('2027-01-10','2027-02-05')` = 0. `suggestedMonthly(12 000 000, 3 000 000, '2027-01-10', '2027-07-15')` = 1 500 000; `(10 000 001, 0, '2027-01-10', '2027-04-10')` = 3 333 334; plazo de menos de un mes → todo el faltante. Atraso: objetivo 3 640 000, `startOn` `2027-01-01`, `deadline` `2027-12-31`, hoy `2027-07-02` → esperado 1 820 000; progreso 1 819 999 → atrasada; 1 820 000 → no. Meta `achieved`/`archived` o sin fecha → nunca atrasada. `christmasDeadline('2027-11-10')` = `2027-12-15`; `('2027-11-20')` = `2028-12-15`. `reachDateWithInterest` con tasa 0 = `reachDate`.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(goals): add goal entities, pace and behind rules`.

### Task 7: Repositorio de metas

**Files:**
- Create: `lib/features/goals/domain/goal_repository.dart`, `lib/features/goals/data/drift_goal_repository.dart`, `lib/features/goals/providers.dart`
- Modify: `lib/features/transactions/domain/transaction_entry.dart` (`TransactionEntry.goalId`), `lib/features/transactions/data/drift_transaction_repository.dart` (leer `goalId` desde `goal_contributions` vivos; el guard de solo lectura de préstamos también rechaza `save`/`delete`/`restore` de transacciones con aporte vivo → `ValidationFailure({'goal': …})`; `writeInCurrentTransaction` sigue sin guard)
- Test: `test/features/goals/data/goal_repository_test.dart`

**Interfaces:**
- Consumes: `GoalValidator`, `GoalPace` (T6); `DriftTransactionRepository.writeInCurrentTransaction`.
- Produces: `abstract interface class GoalRepository { Stream<List<Goal>> watchGoals(); Stream<Goal?> watchGoal(String id); Stream<List<GoalContribution>> watchContributions(String goalId); Stream<Map<String, int>> watchUnassignedByAccount(); Future<Result<Goal>> save(GoalDraft d); Future<Result<void>> setArchived(String id, {required bool archived}); Future<Result<void>> delete(String id); Future<Result<String>> deposit(String goalId, {required String fromAccountId, required int amountMinor /* en la cuenta origen */, int? toAmountMinor /* en la cuenta de la meta, si las monedas difieren */, required String occurredOn, int? fxRateE8}); Future<Result<String>> withdraw(String goalId, {required String toAccountId, required int amountMinor, int? toAmountMinor, required String occurredOn, int? fxRateE8}); Future<Result<String>> assign(String goalId, int amountMinor, String occurredOn); Future<Result<String>> release(String goalId, int amountMinor, String occurredOn); Future<Result<void>> deleteContribution(String contributionId); }`; providers `goalRepositoryProvider`, `goalsProvider`, `goalProvider(id)`, `goalContributionsProvider(id)`, `unassignedByAccountProvider`.
- [ ] **Step 1:** Tests:
  - `deposit` crea `transfer` origen → cuenta de la meta + aporte `deposit` en una transacción SQL; progreso sube; la transferencia no cuenta como ingreso/gasto (reporte del mes sin cambios).
  - `deposit` entre monedas usa el monto que entra a la cuenta de la meta.
  - `withdraw` mayor que el progreso → `ValidationFailure {'amount'}` y nada escrito; `assign` mayor que lo no asignado → `ValidationFailure {'amount'}` (Review Focus 3).
  - Dos metas en la misma cuenta: `unassigned = saldo − Σ progreso` (archivadas fuera). Un gasto de la cuenta deja `unassigned` negativo sin error (Review Focus 2).
  - Al llegar al objetivo → `achieved` con `achievedOn`; un `release` que baja del objetivo → `active`, `achievedOn` null.
  - `deleteContribution` de un `deposit` borra lógicamente aporte y transferencia en una transacción.
  - `delete` de la meta borra sus aportes; sus transferencias quedan vivas y ya editables.
  - `DriftTransactionRepository.save/delete` sobre la transferencia de un aporte vivo → `ValidationFailure {'goal'}` (Review Focus 4); `TransactionEntry.goalId` no nulo.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar (`_db.transaction` + `guardStorage`). **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(goals): add goal repository`.

### Task 8: UI de metas

**Files:**
- Create: `lib/features/goals/presentation/goals_page.dart` (secciones Activas/Logradas/Archivadas; lista/detalle a ≥ 1024 dp), `goal_tile.dart`, `goal_detail_page.dart`, `goal_form_page.dart` (con botón de plantilla "Ahorro navideño"), `goal_money_sheet.dart` (aportar/retirar/asignar/liberar), `goal_pace_card.dart` (ritmo sugerido, "a este ritmo", "con intereses estimados llegas el …"), `goal_backing_notice.dart` ("Faltan … para respaldar tus metas")
- Modify: `lib/app/router.dart` (`/more/goals`, `/more/goals/new`, `/more/goals/:id`, `/more/goals/:id/edit`), `lib/features/settings/presentation/more_page.dart` (entrada "Metas"), `lib/features/accounts/presentation/account_detail_page.dart` (aviso de respaldo), `lib/features/transactions/presentation/loan_transaction_view.dart` → generalizar a vista de solo lectura para préstamo **o** meta (texto distinto), `lib/features/transactions/presentation/transaction_detail_panel.dart` (sin Editar/Eliminar/Hacer recurrente cuando `goalId != null`), `lib/l10n/app_es.arb`
- Test: `test/features/goals/presentation/goals_widgets_test.dart`

**Interfaces:**
- Consumes: providers de T7; `GoalPace` (T6); `savingsProfileProvider`/`savingsRatesProvider` (T4) para "con intereses".
- [ ] **Step 1:** Tests: crear meta con la plantilla navideña prellena nombre y 15 de diciembre; aportar desde otra cuenta muestra el progreso (barra + % en texto) y el historial; la meta atrasada muestra chip "Atrasada" con icono; el ritmo sugerido aparece con fecha límite; con cuenta con tasa aparece "con intereses estimados llegas el"; retirar más que el progreso muestra el error del campo; una transferencia de aporte abierta desde Movimientos se ve en solo lectura sin Editar/Eliminar/Hacer recurrente; modo privacidad oculta montos.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(goals): add goals screens`.

### Task 9: Alertas de Inicio y avisos del sistema

**Files:**
- Create: `lib/features/savings/domain/savings_alerts.dart`, `lib/features/savings/domain/savings_notice_builder.dart`, `lib/features/savings/data/savings_notice_sync.dart`
- Modify: `lib/features/loans/presentation/loan_alerts_card.dart` (añade las filas de `savingsAlertsProvider` debajo de las de préstamos/tarjetas; la tarjeta se muestra si cualquiera de las dos listas tiene filas), `lib/features/savings/providers.dart`, `lib/features/recurring/presentation/recurring_runner.dart` (escuchar metas, perfiles y cuentas y llamar a `SavingsNoticeSync.sync()` como `LoanNoticeSync`), `lib/app/router.dart` si hace falta para el destino de toque, `lib/l10n/app_es.arb`
- Test: `test/features/savings/domain/savings_alerts_test.dart`, `test/features/savings/domain/savings_notice_builder_test.dart`, `test/features/dashboard/loan_alerts_card_test.dart` (o el test existente de la tarjeta)

**Interfaces:**
- Consumes: `GoalPace` (T6), `CertificateMath.nextTerm` (T3), `NoticeHub.update`, `LoanDueAlerts.alertDays` (5).
- Produces: `sealed class SavingsAlert` con `GoalBehindAlert(Goal)`, `GoalPastDeadlineAlert(Goal)`, `CertificateDueAlert({String accountId, String accountName, int days})`; `SavingsAlerts.select({required List<Goal> goals, required List<(Account, SavingsProfile)> certificates, required String today}) -> List<SavingsAlert>` (máx. 3; orden: fecha pasada, certificados por días, atrasadas); `const savingsNoticeSource = 'savings'`; `SavingsNoticeBuilder.build({required List<Goal> goals, required List<(Account, SavingsProfile)> certificates, required DateTime now, required SavingsNoticeTexts texts}) -> List<ScheduledNotice>`.
- [ ] **Step 1:** Tests: meta atrasada → `GoalBehindAlert`; fecha pasada sin lograr → `GoalPastDeadlineAlert`; certificado que vence en 5 días → alerta con `days 5`, en 6 → nada; con `autoRenew` ya vencido → usa `nextTerm`; avisos: meta atrasada → un aviso el día 1 del mes siguiente a las 09:00 local; si deja de estar atrasada, la lista ya no lo trae; certificado → avisos 5 días antes y el día, 09:00; ningún texto contiene dígitos de montos (nombres sí); IDs estables con prefijo `savings` vía `fnv1a`. Widget: la tarjeta de Inicio muestra "Meta atrasada · <nombre>" con icono y texto, y tocarla navega a `/more/goals/<id>`.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(savings): add goal and certificate alerts and notices`.

### Task 10: Respaldo

**Files:**
- Modify: `lib/features/backup/domain/backup_models.dart` (`kBackupSchemaVersion = 4`), `lib/features/backup/data/json_backup_service.dart`
- Test: `test/features/backup/savings_backup_test.dart`

**Interfaces:**
- Consumes: tablas de T1; patrones de validación y fusión existentes (`_assertSafe`, `_dateKeys`, fusión por préstamo R30).
- [ ] **Step 1:** Tests (datos creados por los repositorios): ida y vuelta de perfiles, tasas, metas y aportes en DB vacía → igual columna a columna; respaldo v3 (sin tablas nuevas) importa; validación rechaza (todo revierte): perfil de cuenta no `savings`, `rate_bp` 100 001, aporte `withdrawal` positivo, aporte con `transaction_id` inexistente o de préstamo, fecha mal formada; fusión: misma tasa `(account_id, effective_on)` con `id` distinto en ambos lados → sin error, gana `updated_at` mayor, una sola fila viva (Review Focus 5); mismo perfil por cuenta con `id` distinto → igual; resumen de importación cuenta las tablas nuevas.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar (perfiles por `account_id`, tasas por `(account_id, effective_on)`, metas y aportes por `id`; orden de escritura que respeta FKs). **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(backup): include savings and goals`.

### Task 11: Cierre y verificación en las tres plataformas

**Files:**
- Modify: `docs/ROADMAP.md` (estado: parte 3 implementada el <fecha> en la rama de trabajo; pendiente: partes 4–6)

- [ ] **Step 1:** Actualizar ROADMAP.
- [ ] **Step 2:** `dart run build_runner build`, `flutter analyze` (0 issues), `flutter test` (todo verde).
- [ ] **Step 3:** `flutter build apk --debug`, `flutter build windows --debug`, `flutter build web` → los tres OK. Restaurar ruido de fin de línea.
- [ ] **Step 4:** Commit `docs: mark phase 3 savings and goals implemented`.
