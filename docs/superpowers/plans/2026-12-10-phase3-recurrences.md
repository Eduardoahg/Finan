# Fase 3 · Parte 1 — Recurrencias: plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Reglas recurrentes con generador idempotente, "Por confirmar" con avisos 15/25/30/45 días y salto automático, vista Próximos con gráficas elegibles, proyección de saldo, costo anual de suscripciones y detector de cambio de precio.

**Architecture:** Feature nueva `lib/features/recurring/{domain,data,presentation}`. Dominio puro calcula calendario, pendientes, avisos, proyección y costos; `data` hace las escrituras atómicas en Drift reutilizando `DriftTransactionRepository`. Las notificaciones del sistema van detrás de una interfaz `NotificationScheduler` con implementación nula hasta que el usuario apruebe el paquete (Task 13).

**Tech Stack:** Flutter 3.50, Drift (+ `drift_dev make-migrations`), Riverpod 3 + generator, freezed, go_router, fl_chart, gen-l10n.

**Spec:** `docs/superpowers/specs/2026-12-10-phase3-recurrences-design.md`

## Global Constraints

- Dinero solo `int` minor + ISO-4217; tasas `fxRateE8`; half-even con `BigInt` vía `Money`/`FxConverter`. `double` solo como geometría de gráfica.
- Importar `package:material_ui/material_ui.dart`, nunca `package:flutter/material.dart`.
- Todo texto nuevo en `lib/l10n/app_es.arb`, leído con `context.l10n`.
- Colores solo de `lib/core/theme/` (`warning` = ámbar para alertas). Montos siempre con `AmountText` (respeta privacidad) y figuras tabulares.
- Dominio sin Flutter/Drift. Errores como `Result`/`Failure`, nunca excepciones entre capas.
- IDs UUID v7 (`IdGenerator`), fechas locales `YYYY-MM-DD` con `LocalDates`, tiempo vía `Clock` inyectado.
- Sumar días siempre con `DateTime(y, m, d + n)`, nunca `Duration(days:)` (DST).
- Logs con `AppLogger`, sin montos, nombres ni ids de usuario.
- **No instalar paquetes sin confirmación explícita del usuario** (afecta solo Task 13).
- Antes de cada commit: `dart run build_runner build`, `flutter analyze` (0 issues), `flutter test` verde.
- Responsivo: < 600 dp `NavigationBar`; 600–1023 `NavigationRail`; ≥ 1024 dp dos paneles.

## Review Focus

1. **Transacción generada que el usuario borra** → el generador no la vuelve a crear (índice único incluye borrados). Test en Task 6.
2. **Dos pestañas web / dos ejecuciones concurrentes** → la segunda inserción choca con el índice único y se trata como "ya registrada", no como error ni crash. Test en Task 6.
3. **Reloj del sistema hacia atrás** (hoy < fecha ya procesada) → no duplica, no vence ítems, no reprograma avisos pasados. Test en Task 7.
4. **Cuenta de la regla archivada después de crearla** → ocurrencia bloqueada con motivo "cuenta archivada", la app arranca normal, un solo ítem. Test en Task 6.
5. **Regla mensual día 31 que pasa por febrero y vuelve** → 31-ene, 28/29-feb, 31-mar (no se "pega" al 28). Test en Task 3.

---

### Task 1: Esquema v2 y migración

**Files:**
- Create: `build.yaml` (config `drift_dev`: `databases: {default: lib/core/db/app_database.dart}`, `schema_dir: drift_schemas/`, `test_dir: test/drift/`)
- Modify: `lib/core/db/tables.dart`, `lib/core/db/app_database.dart`
- Generated: `drift_schemas/default/drift_schema_v1.json`, `..._v2.json`, `lib/core/db/app_database.steps.dart`, `test/drift/default/...`
- Test: `test/core/db/migration_test.dart`

**Interfaces:**
- Produces: tabla `RecurringRules` (data class `RecurringRuleRow`) con columnas del spec §Datos + `SyncColumns`; tabla local `RecurringPendingNotices` (`RecurringPendingNoticeRow`): `ruleId` text, `dueOn` text, `enteredOn` text, `reason` text, `noticesSent` int default 0 (CHECK 0–4), `resolvedAt` int?, `resolution` text? (`posted|skipped|expired`), PK `{ruleId, dueOn}`; columna `Transactions.recurringDueOn` text?; índice único `idx_tx_recurring_occurrence (recurring_rule_id, recurring_due_on)`; índice `idx_rules_due (status, next_due_on)`. `schemaVersion => 2`.

- [ ] **Step 1:** Crear `build.yaml` y, **antes de tocar `tables.dart`**, ejecutar `dart run drift_dev make-migrations`. Expected: aparece `drift_schemas/default/drift_schema_v1.json`.
- [ ] **Step 2:** Agregar tablas, columna e índices. `CHECK` en `RecurringRules` espejando `Transactions`: `kind IN ('income','expense','transfer')`; transfer ⇔ `to_account_id IS NOT NULL AND to_account_id <> account_id`; `to_amount_minor IS NULL OR (kind='transfer' AND to_amount_minor > 0)`; `income_source_id IS NULL OR kind='income'`; `amount_minor > 0`; `interval >= 1`; `by_month_day IS NULL OR by_month_day = -1 OR by_month_day BETWEEN 1 AND 31`; `max_occurrences IS NULL OR max_occurrences >= 1`; `occurrence_count >= 0`; `frequency IN ('daily','weekly','monthly','yearly')`; `mode IN ('autoPost','ask')`; `status IN ('active','paused','ended')`. Registrar ambas tablas en `@DriftDatabase`.
- [ ] **Step 3:** `schemaVersion => 2`; `onUpgrade: stepByStep(from1To2: (m, schema) async { createTable recurringRules; createTable recurringPendingNotices; addColumn transactions.recurringDueOn; createIndex ambos })`. Ejecutar `dart run build_runner build` y `dart run drift_dev make-migrations` de nuevo. Expected: `drift_schema_v2.json` y `app_database.steps.dart`.
- [ ] **Step 4:** Test `migration_test.dart` (usando los helpers generados en `test/drift/`): `v1 → v2 conserva transacciones existentes` (inserta una cuenta y una transacción en v1, migra, verifica fila intacta y `recurring_due_on IS NULL`); `índice único rechaza (rule, due_on) repetido aunque el primero esté borrado` (inserta dos transacciones con mismo par, la primera con `deleted_at`, espera `SqliteException`).
- [ ] **Step 5:** `flutter test test/core/db/migration_test.dart` → PASS; `flutter analyze` → 0 issues.
- [ ] **Step 6:** Commit `feat(db): add recurring rules schema v2`.

### Task 2: Entidades y validador de reglas

**Files:**
- Create: `lib/features/recurring/domain/recurring_rule.dart`, `lib/features/recurring/domain/recurring_rule_validator.dart`
- Test: `test/features/recurring/domain/recurring_rule_validator_test.dart`

**Interfaces:**
- Produces:
  - `enum RecurrenceFrequency { daily, weekly, monthly, yearly }`, `enum RecurringMode { autoPost, ask }`, `enum RecurringStatus { active, paused, ended }`.
  - freezed `RecurringSchedule({required RecurrenceFrequency frequency, @Default(1) int interval, int? byMonthDay, required String startOn, String? endOn, int? maxOccurrences})`.
  - freezed `RecurringRule({required String id, required String name, required TransactionKind kind, required String accountId, String? toAccountId, required int amountMinor, required String currencyCode, int? toAmountMinor, String? categoryId, String? incomeSourceId, String? counterpartyId, String? counterpartyName, PaymentMethod? paymentMethod, @Default('') String description, String? note, required RecurringSchedule schedule, required int occurrenceCount, String? nextDueOn, required RecurringMode mode, required RecurringStatus status})`.
  - freezed `RecurringRuleDraft` = mismos campos de negocio sin `currencyCode`/`occurrenceCount`/`nextDueOn`/`status`, con `String? id`.
  - `abstract final class RecurringRuleValidator { static Map<String,String> validate(RecurringRuleDraft d, {required Map<String, AccountFacts> accounts}); }` (reusa `AccountFacts` de `transaction_validator.dart`). Claves de error: `name`, `kind`, `account`, `toAccount`, `amount`, `toAmount`, `interval`, `byMonthDay`, `endOn`, `maxOccurrences`.

- [ ] **Step 1:** Tests: `rechaza adjustment`; `transfer sin destino → toAccount`; `transfer misma cuenta → toAccount`; `transfer entre monedas sin toAmount → toAmount` **no es error** (se permite: el generador lo manda a Por confirmar); `byMonthDay 0 → byMonthDay`, `-1 ok`, `32 → byMonthDay`; `byMonthDay con weekly → byMonthDay`; `endOn < startOn → endOn`; `interval 0 → interval`; `nombre vacío o > 80 → name`; `cuenta archivada → account`.
- [ ] **Step 2:** Run → FAIL (no existe).
- [ ] **Step 3:** Implementar entidades y validador. Mensajes de error en español (son `ValidationFailure` visibles; se migran al ARB junto con el formulario en Task 10).
- [ ] **Step 4:** `dart run build_runner build` y run → PASS.
- [ ] **Step 5:** Commit `feat(recurring): add rule entities and validator`.

### Task 3: Calendario (`Schedule`)

**Files:**
- Create: `lib/features/recurring/domain/schedule.dart`
- Test: `test/features/recurring/domain/schedule_test.dart`

**Interfaces:**
- Produces: `abstract final class Schedule`:
  - `static String? nthOccurrence(RecurringSchedule s, int n)` (n ≥ 0; null si pasa `endOn` o `maxOccurrences`).
  - `static String? firstOnOrAfter(RecurringSchedule s, String date)`.
  - `static String? firstAfter(RecurringSchedule s, String date)`.
  - `static List<String> between(RecurringSchedule s, {required String from, required String to, String? startingAt, int limit = 400})` (inclusive; `startingAt` = `nextDueOn`).
  - `static int countInNextDays(RecurringSchedule s, {required String from, required int days})`.

Las ocurrencias se calculan **desde `startOn` por índice n** (no encadenando la anterior), así el día 31 no se pega al 28:

```
monthly: mes = start.month + n*interval; día = byMonthDay ?? start.day;
         día = -1 → último día; día > díasDelMes → último día
yearly:  año = start.year + n*interval; mismo mes; 29-feb → 28-feb si no bisiesto
weekly:  start + 7*interval*n días;  daily: start + interval*n días
```

- [ ] **Step 1:** Tests con valores exactos: `mensual día 31 desde 2027-01-31 → 01-31, 02-28, 03-31, 04-30` (Review Focus 5); `mensual -1 en 2028 → 01-31, 02-29, 03-31`; `anual 2028-02-29 → 2029-02-28, 2032-02-29`; `quincenal (weekly, interval 2) desde 2026-12-10 → 12-10, 12-24, 2027-01-07`; `endOn inclusivo`; `maxOccurrences 3 → nthOccurrence(3) == null`; `between respeta startingAt`; `countInNextDays(mensual, 365) == 12`, `(semanal, 365) == 53` cuando hoy es ocurrencia (inclusive); `firstAfter('2027-02-28') de mensual 31 == '2027-03-31'`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Run → PASS.
- [ ] **Step 5:** Commit `feat(recurring): add schedule calculation`.

### Task 4: Ajustes al repositorio de transacciones

**Files:**
- Modify: `lib/features/transactions/domain/transaction_entry.dart`, `lib/features/transactions/domain/transaction_repository.dart`, `lib/features/transactions/data/drift_transaction_repository.dart`
- Test: `test/features/transactions/recurring_fields_test.dart`

**Interfaces:**
- Produces:
  - `TransactionEntry` y `TransactionDraft` ganan `String? recurringRuleId`, `String? recurringDueOn` (y `fromEntry` los copia).
  - `TransactionRepository.rateOnOrBefore(String from, String to, String onDate) → Future<({int rateE8, String effectiveOn})?>`.
  - `DriftTransactionRepository.writeInCurrentTransaction(TransactionDraft d) → Future<Result<String>>`: normaliza + `_write` **sin** abrir transacción propia ni `guardStorage`; el llamador ya está dentro de `_db.transaction`. `save()` pasa a usarlo.
  - `_write` no llama a `_rememberRate` cuando `d.origin == TransactionOrigin.recurring`.

- [ ] **Step 1:** Tests: `save guarda recurringRuleId y recurringDueOn`; `origin recurring en USD no crea fila en exchange_rates`; `rateOnOrBefore devuelve la tasa con effective_on ≤ fecha más reciente, ignora futuras y borradas`; `editar una transacción conserva recurringRuleId`.
- [ ] **Step 2:** Run → FAIL. **Step 3:** Implementar. **Step 4:** `build_runner build`, run → PASS; `flutter test` completo verde (no romper Fase 1/2).
- [ ] **Step 5:** Commit `feat(transactions): track recurring occurrence on transactions`.

### Task 5: Pendientes y política de avisos (dominio)

**Files:**
- Create: `lib/features/recurring/domain/pending_occurrence.dart`, `lib/features/recurring/domain/notice_policy.dart`
- Test: `test/features/recurring/domain/notice_policy_test.dart`, `test/features/recurring/domain/pending_occurrence_test.dart`

**Interfaces:**
- Produces:
  - `enum PendingReason { awaitingConfirmation, paused, missingRate, staleRate, missingToAmount, accountArchived, accountMissing, categoryMissing, currencyMismatch, invalid }`.
  - freezed `PendingOccurrence({required String ruleId, required String dueOn, required String enteredOn, required PendingReason reason, required int noticesSent})`.
  - `enum NoticeStage { first, second, third, lastChance }` con `int get day` = 15, 25, 30, 45.
  - `abstract final class NoticePolicy`: `static const noticeHour = 9;` `static const expiryHoursAfterLastChance = 48;` `static DateTime noticeAt(String enteredOn, NoticeStage s)` (local, `enteredOn + s.day` días a las 09:00); `static DateTime expiresAt(String enteredOn)` (= `noticeAt(lastChance)` + 48 h, sumando 2 días de calendario); `static List<NoticeStage> dueStages(String enteredOn, int noticesSent, DateTime now)`; `static bool isExpired(String enteredOn, DateTime now)`.
  - `PendingReason.fromValidation(Map<String,String> errors)` mapea claves de `TransactionValidator`/`RecurringRuleValidator` a razones.

- [ ] **Step 1:** Tests: `entered 2027-01-01 → avisos 01-16, 01-26, 01-31, 02-15 a las 09:00`; `expira 2027-02-17 09:00`; `dueStages con noticesSent 1 a 01-27 → [second]`; `dueStages tras días sin abrir la app → todas las pendientes juntas en orden`; `isExpired false a 02-17 08:59, true a 09:00`; `reloj atrás (now < enteredOn) → [] y no expira` (Review Focus 3).
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(recurring): add pending reasons and notice policy`.

### Task 6: Repositorio de recurrencias y generador

**Files:**
- Create: `lib/features/recurring/domain/recurring_repository.dart`, `lib/features/recurring/data/drift_recurring_repository.dart`, `lib/features/recurring/domain/notification_scheduler.dart`, `lib/features/recurring/providers.dart`
- Test: `test/features/recurring/data/recurring_repository_test.dart`, `test/features/recurring/data/generator_test.dart`

**Interfaces:**
- Consumes: Task 3 `Schedule`, Task 4 `writeInCurrentTransaction`, `rateOnOrBefore`, Task 5 tipos.
- Produces:
  - `abstract interface class NotificationScheduler { Future<void> sync(List<ScheduledNotice> notices); }` y freezed `ScheduledNotice({required int id, required DateTime at, required String title, required String body})`. `class NoopNotificationScheduler`.
  - `abstract interface class RecurringRepository`:
    - `Stream<List<RecurringRule>> watchRules()`; `Future<RecurringRule?> getById(String id)`
    - `Future<Result<RecurringRule>> save(RecurringRuleDraft d)` (alta: `nextDueOn = Schedule.firstOnOrAfter(startOn)`; edición de calendario: conserva `occurrenceCount`, `nextDueOn = Schedule.firstAfter(última ocurrencia resuelta)` o `firstOnOrAfter(startOn)` si no hay; `ended` con ocurrencias futuras → `active`)
    - `Future<Result<RecurringRule>> createFromTransaction(String transactionId, RecurringRuleDraft d)` (vincula la transacción: `recurringRuleId`, `recurringDueOn = occurredOn`; `occurrenceCount = 1`)
    - `Future<Result<void>> pause(String id)`; `Future<Result<void>> resume(String id)` (en la misma transacción inserta en `recurring_pending_notices` cada ocurrencia de `Schedule.between(nextDueOn, hoy)` con razón `paused` y `enteredOn = hoy`; sin columna extra en la regla. Mientras está `paused`, el generador la ignora)
    - `Future<Result<void>> delete(String id)` (borrado lógico; transacciones intactas)
    - `Future<Result<String>> post(String ruleId, String dueOn, {TransactionDraft? edited})`; `Future<Result<void>> skip(String ruleId, String dueOn)`
    - `Future<GeneratorReport> runGenerator()` → `({int posted, int blocked, int expired})`
    - `Stream<List<PendingOccurrence>> watchPending()`
    - `Stream<List<PendingOccurrence>> watchAutoSkipped()` (historial)
  - Providers: `recurringRepositoryProvider` (keepAlive), `notificationSchedulerProvider` (keepAlive, devuelve `NoopNotificationScheduler`), `recurringRulesProvider`, `pendingOccurrencesProvider`, `autoSkippedProvider`.

Reglas de implementación (del spec):
- `post`/`skip`/cada ocurrencia del generador = **una** `_db.transaction`: releer la regla; exigir `nextDueOn == dueOn` (si no, devolver `Ok` sin hacer nada: ya procesada); insertar transacción con `origin: recurring`, `recurringRuleId`, `recurringDueOn: dueOn`, `occurredAt` = `dueOn` a las 12:00 local; `occurrenceCount + 1`; `nextDueOn = Schedule.firstAfter(dueOn)` o `status = ended`; marcar el notice `resolution`. Si la validación falla dentro de la transacción, lanzar para revertir y devolver `Err`.
- Violación de `idx_tx_recurring_occurrence` (`SqliteException` UNIQUE) → avanzar la regla y tratar como ya registrada (Review Focus 2).
- Generador: reglas `active` + `autoPost` con `nextDueOn ≤ hoy`; tope 60 ocurrencias por regla; tasa con `rateOnOrBefore(moneda, base, dueOn)` y antigüedad ≤ 30 días respecto a `dueOn` (si no → `missingRate`/`staleRate`); transfer entre monedas sin `toAmountMinor` → `missingToAmount`; fallo de validación → razón vía `PendingReason.fromValidation`. Una ocurrencia bloqueada **detiene** esa regla en esa ejecución (las siguientes esperan, orden cronológico). Bloqueos y `ask` se materializan en `recurring_pending_notices` (insert-or-ignore por `(ruleId, dueOn)`). Al final: vencer ítems con `NoticePolicy.isExpired` (= `skip` con `resolution: expired`), luego `notificationScheduler.sync(...)` con los avisos futuros de todos los ítems abiertos (Task 7 construye la lista).
- `AppLogger` solo con contadores.

- [ ] **Step 1: tests del repositorio**: `alta calcula nextDueOn`; `createFromTransaction vincula y no duplica al correr generador`; `editar calendario conserva occurrenceCount y recalcula nextDueOn`; `reactivar ended al subir maxOccurrences`; `pausa → reanudar: ocurrencias de la pausa en pendientes con reason paused y enteredOn = día de reanudación`; `delete no borra transacciones`.
- [ ] **Step 2: tests del generador** (criterios del roadmap y Review Focus): `correr dos veces no duplica`; `dos runGenerator en paralelo (Future.wait) no duplican`; `transacción generada borrada no se recrea` (RF1); `tope 60 con regla diaria de 90 días atrasada → 60 y luego 30`; `USD sin tasa → pendiente missingRate, nada registrado, sin filas en exchange_rates`; `tasa de 31 días → staleRate`; `cuenta archivada → accountArchived, un solo ítem tras 3 ejecuciones` (RF4); `regla ask → nada registrado, pendiente awaitingConfirmation`; `post y skip avanzan nextDueOn`; `post con edited distinto guarda el monto editado`.
- [ ] **Step 3:** FAIL. **Step 4:** Implementar. **Step 5:** `build_runner`, PASS, `flutter test` completo verde.
- [ ] **Step 6:** Commit `feat(recurring): add repository and idempotent generator`.

### Task 7: Avisos (contenido, programación y vencimiento)

**Files:**
- Create: `lib/features/recurring/domain/notice_builder.dart`
- Modify: `lib/features/recurring/data/drift_recurring_repository.dart`, `lib/l10n/app_es.arb`
- Test: `test/features/recurring/domain/notice_builder_test.dart`, `test/features/recurring/data/notice_lifecycle_test.dart`

**Interfaces:**
- Consumes: Task 5 `NoticePolicy`, Task 6 `NotificationScheduler`.
- Produces: `abstract final class NoticeBuilder { static List<ScheduledNotice> build(List<(PendingOccurrence, RecurringRule)> items, {required DateTime now, required bool privacyMode, required NoticeTexts texts, required MoneyFormatter formatter}); static int noticeId(String ruleId, String dueOn, NoticeStage s); }`. `NoticeTexts` = clase de dominio con funciones de texto, construida en `presentation` desde `AppLocalizations` (el dominio no importa Flutter).
  - Solo avisos con `at > now`. Id determinista: FNV-1a de 32 bits de `'$ruleId|$dueOn|${s.name}'` & 0x7fffffff.
  - Cuerpo: nombre de la regla, fecha (`LocalDates.short`) y motivo (`PendingReason` → texto ARB). **Monto solo en `lastChance` y solo si `!privacyMode`** (spec §Privacidad).
  - El repositorio actualiza `noticesSent` al pasar cada umbral (para el canal en la app) y llama `sync` con la lista completa (la implementación del SO cancela lo que ya no esté).
- Textos ARB: `recurringNoticeTitle`, `recurringNoticeBody` (nombre, fecha, motivo), `recurringNoticeLastChanceTitle` ("Última oportunidad: se perderá en 48 h"), uno por `PendingReason` (`recurringReasonPaused` "la regla estaba pausada", `recurringReasonAwaiting` "esperando tu confirmación", `recurringReasonMissingRate` "sin tasa {from}→{to}", `recurringReasonStaleRate`, `recurringReasonMissingToAmount`, `recurringReasonAccountArchived` "cuenta archivada", `recurringReasonAccountMissing`, `recurringReasonCategoryMissing`, `recurringReasonCurrencyMismatch`, `recurringReasonInvalid`).

- [ ] **Step 1:** Tests: `4 avisos con ids distintos y estables`; `aviso normal sin monto`; `lastChance con monto formateado`; `lastChance sin monto si privacyMode`; `ítem resuelto → sus avisos desaparecen de la lista enviada a sync` (scheduler falso que registra llamadas); `ítem a 47 d + 1 min → expirado, en watchAutoSkipped, regla avanzada`; `reloj atrás: no expira ni reprograma avisos pasados` (RF3).
- [ ] **Step 2:** FAIL. **Step 3:** Implementar; `flutter gen-l10n` vía build. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(recurring): build and schedule pending notices`.

### Task 8: Calculadoras (proyección, costo anual, cambio de precio)

**Files:**
- Create: `lib/features/recurring/domain/projection_calculator.dart`, `annual_cost_calculator.dart`, `price_change_detector.dart`
- Test: `test/features/recurring/domain/calculators_test.dart`

**Interfaces:**
- Produces:
  - `ProjectionCalculator.project({required Map<String, ProjectionAccount> accounts, required List<RecurringRule> rules, required List<PendingOccurrence> pending, required List<TransactionEntry> futureDated, required String today, int days = 90}) → Map<String, AccountProjection>`; `ProjectionAccount({currencyCode, balanceMinor /* incluye futuras, como accounts */, AccountType type})`; `AccountProjection({List<({String date, int balanceMinor})> daily, String? firstNegativeOn})`. Inicio = balance − futuras; futuras en su fecha; pendientes en `today`; ocurrencias de reglas `active` (ambos modos) desde `nextDueOn`. `firstNegativeOn` nunca para `creditCard`, `loanPayable`, `loanReceivable`.
  - `AnnualCostCalculator.compute({required List<RecurringRule> rules, required String today, required String baseCurrency, required Map<String, int> latestRatesToBase}) → AnnualCostSummary({List<({RecurringRule rule, int annualMinor, int? annualBaseMinor})> items, int totalBaseMinor, int withoutRateCount})`. Solo `expense` + `active`; `annualMinor = amountMinor × Schedule.countInNextDays(365)`; conversión con `FxConverter` half-even.
  - `PriceChangeDetector.changeBp({required int ruleAmountMinor, required int lastPostedMinor}) → int?` (null si iguales; `(last − rule) × 10000 / rule` half-even vía `divRoundHalfEven`).
  - `UpcomingAggregator.outflowsByDay(...)` y `.byCategory(...)`: solo `expense`; transfers excluidas; items sin tasa contados aparte (`withoutRateCount`).

- [ ] **Step 1:** Tests al centavo: `proyección DOP con alquiler mensual y nómina quincenal → saldos exactos días 0/15/30 y firstNegativeOn correcto`; `tarjeta de crédito negativa no alerta`; `transfer resta en origen y suma toAmountMinor en destino de otra moneda`; `transacción futura ya guardada no se cuenta doble`; `pendiente aplicado hoy`; `costo anual JPY (exp 0) 1200 × 12 = 14400`; `KWD (exp 3) convertido a DOP half-even`; `regla sin tasa → withoutRateCount 1 y excluida del total`; `changeBp(1000, 1120) == 1200`; `changeBp(1000, 1000) == null`; `outflows excluye transfers`.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(recurring): add projection, annual cost and price change`.

### Task 9: Arranque y regreso a primer plano

**Files:**
- Create: `lib/features/recurring/presentation/recurring_runner.dart`
- Modify: `lib/app/app.dart` (envuelve el router con `RecurringRunner`)
- Test: `test/features/recurring/presentation/recurring_runner_test.dart`

**Interfaces:**
- Produces: `class RecurringRunner extends ConsumerStatefulWidget` con `WidgetsBindingObserver`: llama `runGenerator()` en `initState` (post-frame) y en `AppLifecycleState.resumed`; ignora llamadas mientras otra corre. Errores → `AppLogger`, nunca rompe la UI.

- [ ] **Step 1:** Test (patrón de `test/app_smoke_test.dart`, DB en memoria, bombeo de reloj): `al abrir la app con regla autoPost vencida aparece la transacción`; `resumed dispara otra ejecución sin duplicar`.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS. **Step 5:** Commit `feat(recurring): run generator on start and resume`.

### Task 10: UI de reglas

**Files:**
- Create: `lib/features/recurring/presentation/recurring_rules_page.dart`, `recurring_rule_form_page.dart`, `recurring_rule_tile.dart`, `schedule_label.dart` (texto "cada mes, día 5")
- Modify: `lib/app/router.dart` (`Routes.recurring = '/more/recurring'`, `newRecurring`, `editRecurring(id)`, `recurringFromTransaction(txId)`), `lib/features/settings/presentation/more_page.dart`, `lib/features/transactions/presentation/transaction_detail_panel.dart` (acción "Hacer recurrente"), `lib/l10n/app_es.arb`
- Test: `test/features/recurring/presentation/recurring_rules_page_test.dart`

**Interfaces:**
- Consumes: Task 6 repositorio/providers, Task 2 validador.
- Formulario: campos de transacción reutilizando `form_fields.dart` + frecuencia, intervalo, día del mes (solo mensual/anual; opción "último día"), inicio (por defecto hoy), fin (fecha / N veces / nunca), modo. Si `autoPost` y `startOn < hoy`: diálogo "Se registrarán N movimientos atrasados" (N = `Schedule.between(startOn, hoy).length`) antes de guardar.
- Lista: agrupada por tipo; tile con `AmountText`, `ScheduleLabel`, próximo vencimiento, chip de modo, menú pausar/reanudar/borrar.

- [ ] **Step 1:** Tests: `crear regla mensual aparece en la lista con "cada mes, día 5"`; `fecha pasada + autoPost muestra el aviso de N movimientos`; `"Hacer recurrente" prellena desde la transacción`; `pausar cambia el estado mostrado`.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS, `flutter analyze` 0.
- [ ] **Step 5:** Commit `feat(recurring): add rules list and form`.

### Task 11: Próximos, gráficas elegibles e Inicio

**Files:**
- Create: `lib/features/recurring/presentation/upcoming_page.dart`, `pending_section.dart`, `upcoming_chart_selector.dart`, `projection_line_chart.dart`, `outflow_heatmap.dart`, `subscriptions_card.dart`, `upcoming_list.dart`, `auto_skipped_page.dart`, `lib/features/recurring/presentation/upcoming_chart_preference.dart` (provider)
- Modify: `lib/app/router.dart` (`Routes.upcoming = '/home/upcoming'`, `Routes.autoSkipped`), `lib/features/dashboard/presentation/dashboard_page.dart` (tarjeta "Próximos 7 días"), `lib/l10n/app_es.arb`
- Test: `test/features/recurring/presentation/upcoming_page_test.dart`

**Interfaces:**
- Consumes: Tasks 6–8.
- `enum UpcomingChart { projection, calendar, byCategory }`; `UpcomingChartPreference` (Notifier async) lee/escribe `app_meta` clave `upcoming.chart`.
- "Por confirmar": por ítem nombre, fecha, motivo (texto + icono), `AmountText`, botones Registrar / Editar (abre `TransactionFormPage` prellenado; al guardar llama `post(edited:)` y, si el monto difiere, ofrece "Actualizar monto de la regla" mostrando `changeBp` como "subió 12 %" con signo e icono) / Saltar. Ítems con `noticesSent > 0` en ámbar (`warning`) + icono + texto del aviso.
- Gráficas: `SegmentedButton<UpcomingChart>`. `projection_line_chart`: `LineChart` de fl_chart, selector de cuenta, línea vertical en `firstNegativeOn`. `outflow_heatmap`: widget propio de 13 semanas × 7 días, intensidad por cuartiles de salidas del día (4 niveles del token `expense` con opacidad de tema), `Semantics`/`Tooltip` con fecha y monto. `byCategory`: reutiliza `horizontal_bars.dart` con rango 30/90 días.
- Tarjeta suscripciones: `AnnualCostSummary` con total en base y "N sin tasa".
- Inicio: tarjeta "Próximos 7 días": total de salidas, contador "Por confirmar", alerta ámbar "{cuenta} quedaría en negativo el {fecha}" si hay `firstNegativeOn`. Toca → `Routes.upcoming`.
- ≥ 1024 dp: gráfica a la izquierda, lista a la derecha.

- [ ] **Step 1:** Tests: `cambiar a Calendario persiste tras recrear la app` (lee `app_meta`); `Registrar en Por confirmar crea transacción y quita el ítem`; `Saltar quita el ítem sin crear transacción`; `alerta de negativo visible en Inicio con texto (no solo color)`; `modo privacidad oculta montos de la lista y suscripciones`.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS, `flutter analyze` 0.
- [ ] **Step 5:** Commit `feat(recurring): add upcoming view with selectable charts`.

### Task 12: Respaldo JSON

**Files:**
- Modify: `lib/features/backup/data/json_backup_service.dart` (handler `recurringRules` antes de `transactions`; `kBackupSchemaVersion` + 1; importar respaldos de la versión anterior sin la clave)
- Test: agregar casos a `test/features/phase2_test.dart` o nuevo `test/features/backup/recurring_backup_test.dart`

`recurring_pending_notices` **no** se exporta (local; se reconstruye al correr el generador).

- [ ] **Step 1:** Tests: `export incluye recurringRules`; `import de respaldo con versión anterior sin recurringRules funciona`; `roundtrip conserva recurringDueOn de transacciones`.
- [ ] **Step 2:** FAIL. **Step 3:** Implementar. **Step 4:** PASS. **Step 5:** Commit `feat(backup): include recurring rules`.

### Task 13: Notificaciones del sistema (Android y Windows) — requiere aprobación de paquetes

**Gate:** antes de cualquier cambio, consultar en pub.dev la última versión estable de `flutter_local_notifications` y de lo que requiera para programar (`timezone`, y `flutter_timezone` si hace falta la zona local), confirmar soporte de programación en Windows, y **pedir confirmación explícita al usuario con nombres y versiones**. Sin aprobación, la tarea se detiene y queda el canal dentro de la app (`NoopNotificationScheduler`).

**Files:**
- Modify: `pubspec.yaml`, `android/app/src/main/AndroidManifest.xml` (`POST_NOTIFICATIONS`, receptores del paquete; alarmas **inexactas**, sin `SCHEDULE_EXACT_ALARM`), `android/app/build.gradle.kts` (desugaring si el paquete lo exige)
- Create: `lib/features/recurring/data/local_notification_scheduler.dart`, `lib/features/recurring/presentation/notification_permission.dart`
- Modify: `lib/features/recurring/providers.dart` (Android/Windows → `LocalNotificationScheduler`; Web → `NoopNotificationScheduler`), `recurring_rule_form_page.dart` (pedir permiso al guardar la primera regla)
- Test: `test/features/recurring/data/local_notification_scheduler_test.dart` (contra un plugin falso: `sync` cancela ids ausentes y programa los nuevos)

- [ ] **Step 1:** Gate de paquetes (arriba). Esperar respuesta.
- [ ] **Step 2:** `flutter pub add ...` con las versiones aprobadas.
- [ ] **Step 3:** Test `sync programa nuevos y cancela ausentes; no reprograma ids ya programados con la misma hora`. FAIL.
- [ ] **Step 4:** Implementar `LocalNotificationScheduler implements NotificationScheduler` (`zonedSchedule`, canal Android "Recordatorios", visibilidad `private` en Android). Permiso: pedir en el primer guardado de regla; si se niega, seguir solo con el canal en la app.
- [ ] **Step 5:** PASS; `flutter build apk --debug` y `flutter build windows --debug` compilan.
- [ ] **Step 6:** Commit `feat(recurring): schedule system notifications on android and windows`.

### Task 14: Cierre de la parte 1

- [ ] **Step 1:** `dart run build_runner build` → sin errores.
- [ ] **Step 2:** `flutter analyze` → `No issues found!`.
- [ ] **Step 3:** `flutter test` → todos verdes. Reportar conteo real.
- [ ] **Step 4:** `flutter build apk --debug`, `flutter build windows --debug`, `flutter build web` → los tres compilan.
- [ ] **Step 5:** `docs/ROADMAP.md` Fase 3: anotar "Parte 1 (recurrencias) implementada el <fecha>" y lo pendiente (préstamos, metas, alertas de tarjeta/cuota/meta).
- [ ] **Step 6:** Commit `docs: mark phase 3 part 1 done`.
