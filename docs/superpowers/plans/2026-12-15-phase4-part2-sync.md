# Fase 4 parte 2: sincronización con Supabase — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** que la misma cuenta muestre los mismos datos en Android, Windows y Web, con una base local por cuenta y un motor propio de push/pull sobre Supabase.

**Architecture:** cada cuenta abre su propia base Drift `finan_<userId>`. Un `SyncEngine` (core, sin Flutter) sube filas `sync_state = 1` y baja cambios por `server_updated_at` a través de una interfaz `SyncRemote` (implementación Supabase + fake en tests). LWW por fila en el servidor (`sync_guard`) y en el cliente; las filas que nacen de una regla usan `id` deterministas (UUID v5) para que dos dispositivos escriban la misma fila.

**Tech Stack:** Flutter 3.50, Drift, Riverpod 3 (`riverpod_generator`), `supabase_flutter`, `flutter_secure_storage`, `uuid` (v5). Sin paquetes nuevos.

**Spec:** `docs/superpowers/specs/2026-12-15-phase4-part2-sync-design.md`

## Global Constraints

- Rama `feat/phase4-sync` (ya creada, base `main` 4e1a1b0). Commits pequeños, Conventional Commits, con las líneas de atribución de la sesión.
- **No instalar paquetes ni cambiar dependencias.** Todo lo necesario ya está en `pubspec.yaml`.
- Dinero solo `int` (`amountMinor`), nunca `double`/`num`. Montos ≤ 10^15 (caben en `int` de Web).
- Sin `DELETE` físico de filas sincronizables: borrado lógico `deleted_at`. Excepción: borrar la base local entera de una cuenta.
- Solo consultas tipadas (Drift / query builder de Supabase). Prohibido concatenar SQL con datos.
- Logs con `AppLogger`; nunca montos, nombres, correos ni tokens.
- Textos de UI en `lib/l10n/app_es.arb`, leídos con `context.l10n`.
- Material desde `package:material_ui/material_ui.dart`. Colores solo de `lib/core/theme/`.
- `domain` en Dart puro. `SyncEngine` y `SyncRemote` no importan Flutter ni Supabase (la implementación Supabase vive en `data`).
- Cambio de esquema local: `schemaVersion` 6 → 7, migración paso a paso y test de migración. Nunca editar migraciones publicadas (`supabase/migrations/*` existentes ni pasos `from1To2`…`from5To6`).
- Toda tarea termina con `dart run build_runner build`, `flutter analyze` (0 issues) y `flutter test` en verde. La última, además, con `flutter build apk --debug`, `flutter build windows --debug`, `flutter build web`.
- Widget tests con Drift: `NativeDatabase.memory()` + override de `appDatabaseProvider`; bombear el reloj fake (helpers de `test/app_smoke_test.dart`), nunca `runAsync`.
- Migraciones Supabase: archivo nuevo en `supabase/migrations/` y aplicarlo al proyecto con el conector (`apply_migration`; el usuario lo permitió en la parte 1).

## Review Focus

1. **App cerrada a mitad de un ciclo** (tras subir un lote o bajar una página): al reabrir no se pierde ni se duplica nada. El cursor de una tabla solo avanza después de guardar localmente la página. Test en Task 6.
2. **Primera bajada de una cuenta grande** (más de 500 filas en una tabla, padres e hijos en páginas distintas): todo llega y las FK locales no fallan. Test en Task 6.
3. **Reloj del dispositivo desfasado horas**: una edición hecha "ahora" en un dispositivo atrasado igual gana a una más vieja. Test en Task 6.
4. **Sesión vencida o sin red a mitad del ciclo**: el ciclo termina sin error visible grave, las filas siguen pendientes y se reintenta con backoff. Test en Task 6 y Task 8.
5. **Cambiar de cuenta mientras corre una sync**: ninguna escritura cae en la base de la otra cuenta. Test en Task 8.

---

### Task 1: Documentos, `id` deterministas y esquema local v7

**Files:**
- Modify: `docs/ARCHITECTURE.md` (§4.1 `sync_state` 0/1/2 y tabla `sync_cursors`; §5.5 quitar el pendiente (1) de cuotas y decir que se resolvió con `id` v5; §6.1 base por cuenta, adopción, cerrar sesión con casilla de borrado, cuenta borrada en otro dispositivo; §6.2 natural keys "gana el servidor", `server_now()`, disparadores definitivos)
- Create: `lib/core/utils/deterministic_ids.dart`
- Modify: `lib/core/db/tables.dart` (nueva tabla `SyncCursors`; comentario de `syncState`: 0 sincronizado, 1 pendiente, 2 rechazado por el servidor)
- Modify: `lib/core/db/app_database.dart` (`schemaVersion => 7`, paso `from6To7`)
- Regenerate: `drift_schemas/` y `app_database.steps.dart` según el flujo de `drift_dev` que ya usa el repo
- Test: `test/core/utils/deterministic_ids_test.dart`, `test/core/db/migration_test.dart`

**Interfaces:**
- Produces:
  - `abstract final class DeterministicIds { static String installment(String loanId, int seq); static String occurrence(String ruleId, String dueOn); static String userSettings(String userId); static String retiredInstallment(String oldId); }` — UUID v5 con un namespace fijo propio de Finan (constante en el archivo) sobre `"installment:<loanId>:<seq>"`, `"occurrence:<ruleId>:<dueOn>"`, `"user_settings:<userId>"`.
  - Tabla `SyncCursors` (`@DataClassName('SyncCursorRow')`): `tableName` text PK, `cursorMs` int (último `server_updated_at` recibido, ms UTC). Solo local.
  - `AppMeta` claves usadas por tareas posteriores: `sync.clock_skew_ms`, `sync.last_success_ms`.

- [ ] **Step 1: Actualizar `docs/ARCHITECTURE.md`** con las decisiones del spec (secciones listadas arriba). CLAUDE.md exige documento primero.
- [ ] **Step 2: Test de `DeterministicIds`**

```dart
test('same input gives the same id, different input a different one', () {
  expect(DeterministicIds.installment('L1', 3), DeterministicIds.installment('L1', 3));
  expect(DeterministicIds.installment('L1', 3), isNot(DeterministicIds.installment('L1', 4)));
  expect(DeterministicIds.occurrence('R1', '2026-12-01'), isNot(DeterministicIds.installment('R1', 1)));
  expect(Uuid.isValidUUID(fromString: DeterministicIds.userSettings('u1')), isTrue);
});
```

- [ ] **Step 3: Implementar `DeterministicIds`** con `Uuid().v5(namespace, name)`.
- [ ] **Step 4: Test de migración v6 → v7** en `test/core/db/migration_test.dart`, siguiendo el patrón existente: con un préstamo, 3 cuotas con `id` v7 y un `loan_payments.installment_id` apuntando a la cuota 2, tras migrar:
  - cada cuota tiene `id == DeterministicIds.installment(loanId, seq)` y `sync_state = 1`;
  - el pago apunta a `DeterministicIds.installment(loanId, 2)`;
  - existe la tabla `sync_cursors` vacía;
  - si un mismo préstamo y `seq` tiene varias filas (una viva y otras borradas), la viva recibe `DeterministicIds.installment(loanId, seq)` y cada borrada recibe `DeterministicIds.retiredInstallment(oldId)` (UUID v5 de `"installment-retired:<oldId>"`), para no chocar con la viva.
- [ ] **Step 5: Implementar `from6To7`**: `createTable(schema.syncCursors)` y re-key de cuotas con la API tipada de Drift (leer filas, actualizar `id` y `loan_payments.installment_id` dentro de la transacción de migración; FKs están desactivadas durante la migración).
- [ ] **Step 6: Run** `dart run build_runner build`, `flutter test test/core` — PASS.
- [ ] **Step 7: Commit** `feat(db): deterministic ids and schema v7 with sync cursors`

---

### Task 2: Cuotas y recurrencias con `id` deterministas, sin borrados físicos

**Files:**
- Modify: `lib/features/loans/data/drift_loan_repository.dart` (`_insertInstallments` ~2349, regeneración ~466, alta de cuotas ~1317)
- Modify: `lib/features/recurring/data/drift_recurring_repository.dart` (`runGenerator` ~546 y el draft ~515-535)
- Modify: `lib/features/transactions/data/drift_transaction_repository.dart` (`save` ~221)
- Test: `test/features/loans/data/loan_installment_ids_test.dart`, `test/features/recurring/data/recurring_occurrence_ids_test.dart`

**Interfaces:**
- Consumes: `DeterministicIds` (Task 1).
- Produces:
  - Regenerar un calendario: cuotas con `seq` que sigue existiendo se **actualizan** (mismo `id`, `updated_at = now`, `sync_state = 1`); `seq` que ya no existen → `deleted_at = now`; `seq` nuevos → insert con `id` v5. Nunca `delete`.
  - `TransactionRepository.save(draft)` con `draft.id` no nulo y sin fila existente **inserta** con ese `id` (hoy solo actualiza). Con fila existente sigue actualizando.
  - El generador arma el draft con `id: DeterministicIds.occurrence(rule.id, dueOn)`.

- [ ] **Step 1: Tests de cuotas**
  - `regenerating a schedule keeps ids per seq and tombstones removed seqs`: préstamo de 12 cuotas, cambiar a 10; las cuotas 1-10 conservan `id` v5, 11-12 tienen `deleted_at`, ninguna fila se borró (`count(*)` incluye las 12).
  - `two databases regenerating the same loan produce the same installment ids`: dos `AppDatabase` en memoria, mismo préstamo (mismo `loanId`), mismos términos → mismo conjunto de `id`.
  - `payments keep pointing at the same installment after regeneration`.
- [ ] **Step 2: Test de recurrencias** `an occurrence posted twice keeps one transaction`: ejecutar `runGenerator()` en dos bases con la misma regla (mismo `ruleId`) y copiar la transacción de una a la otra por `id` → una sola fila por (regla, fecha); y en una misma base, publicar una ocurrencia cuyo `id` ya existe no crea otra.
- [ ] **Step 3: Run** — FAIL.
- [ ] **Step 4: Implementar** los cambios de Interfaces.
- [ ] **Step 5: Run** `flutter test test/features/loans test/features/recurring test/features/transactions` — PASS.
- [ ] **Step 6: Commit** `feat(sync): rule-born rows get deterministic ids and no hard deletes`

---

### Task 3: Respaldo compatible con sync

**Files:**
- Modify: `lib/features/backup/data/json_backup_service.dart` (restore ~237-245 y ~850; merge por préstamo ~574-626 y ~731-794)
- Test: `test/features/backup/data/backup_sync_test.dart`

**Interfaces:**
- Consumes: `DeterministicIds.userSettings` (Task 1); `currentUserId` pasado al servicio (nuevo parámetro opcional `String? currentUserId` en el constructor; `null` sin nube).
- Produces (comportamiento):
  - **Restaurar** (instalación limpia): las filas locales que no están en el respaldo quedan `deleted_at = now`; las restauradas se escriben con `updated_at = now`, `sync_state = 1`. `user_settings` conserva el `id` de la fila local existente.
  - **Fusionar**: mantiene LWW; los borrados físicos (p. ej. cuotas, ~626) pasan a tombstones; un préstamo del respaldo que gana se escribe completo (préstamo, cuotas, pagos, movimientos con `loan_id`) con `updated_at = now`.
  - **Respaldo de otra cuenta**: si alguna fila trae `user_id` no nulo distinto de `currentUserId`, todos los `id` del respaldo se regeneran (nuevos v7; cuotas v5 con el nuevo `loanId`) con sus referencias antes de escribir.
  - Toda fila escrita lleva `user_id = currentUserId`.

- [ ] **Step 1: Tests**
  - `restore re-stamps rows and tombstones rows missing from the backup` (ninguna fila borrada físicamente; `updated_at` = reloj fijo del test).
  - `merge never hard-deletes installments`.
  - `a winning loan from a merge is written whole with a fresh updated_at`.
  - `a backup from another account is imported with new ids` (ningún `id` del archivo aparece en la base; referencias consistentes).
  - `restore keeps the existing user_settings id`.
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implementar.**
- [ ] **Step 4: Run** `flutter test test/features/backup` — PASS (incluidos los tests existentes de respaldo).
- [ ] **Step 5: Commit** `feat(backup): restore and merge produce tombstones and win under sync`

---

### Task 4: Una base local por cuenta

**Files:**
- Modify: `lib/core/db/app_database.dart` (`AppDatabase.open({String name = 'finan'})`)
- Modify: `lib/core/db/seed.dart` (`Seeder({String? userId})`: `user_settings.id = DeterministicIds.userSettings(userId)` y `user_id = userId` cuando hay usuario; `const Seeder.none()` que no inserta nada)
- Modify: `lib/core/db/database_provider.dart`
- Create: `lib/core/db/local_database_store.dart` (+ `local_database_store_native.dart`, `local_database_store_web.dart` con import condicional)
- Create: `lib/core/sync/device_registry.dart`
- Test: `test/core/db/database_provider_test.dart`, `test/core/sync/device_registry_test.dart`

**Interfaces:**
- Consumes: `authStateProvider`, `cloudEnabledProvider` (`lib/features/auth/providers.dart`); `DeterministicIds` (Task 1).
- Produces:
  - `String accountDatabaseName(String userId) => 'finan_$userId';`
  - `@Riverpod(keepAlive: true) String? sessionUserId(Ref ref)` — `userId` de `AuthSignedIn`, `null` en otro caso; con nube apagada, `null`.
  - `appDatabaseProvider`: nube apagada → abre `finan` como hoy. Nube encendida → depende de `sessionUserIdProvider`; abre `finan_<userId>` vía `AccountDatabaseBootstrap` (Task 7) — en esta tarea, abre directamente `finan_<userId>` con `Seeder(userId: …)`; sin usuario lanza `StateError('No session: no account database')`. Cierra la base anterior al cambiar (`ref.onDispose`).
  - `abstract interface class LocalDatabaseStore { Future<bool> hasData(String name); Future<void> delete(String name); }` — `hasData`: la base existe y tiene al menos una fila en `user_settings` (abrir con `Seeder.none()`; si se acaba de crear, queda vacía y devuelve `false`). `delete`: nativo borra el archivo (con la base cerrada); Web vacía todas las tablas con la API tipada.
  - `class DeviceRegistry { DeviceRegistry(FlutterSecureStorage storage); Future<String?> legacyAdoptedBy(); Future<void> markLegacyAdopted(String userId); }` — clave `finan.legacy_adopted_by`.

- [ ] **Step 1: Tests**
  - `signed-in user gets their own database and switching users swaps it` (override de auth con un fake que emite A, luego B: la base de A ≠ la de B; datos insertados en A no se ven en B; volver a A los muestra).
  - `seeded settings use the deterministic id of the user`.
  - `DeviceRegistry remembers who adopted the legacy database` (con un fake de `FlutterSecureStorage` en memoria).
  - `hasData is false for a database that did not exist`.
- [ ] **Step 2: Run** — FAIL.
- [ ] **Step 3: Implementar.** Revisar que los tests y helpers existentes que hacen override de `appDatabaseProvider` sigan funcionando (nube apagada por defecto en tests).
- [ ] **Step 4: Run** `flutter test` completo — PASS.
- [ ] **Step 5: Commit** `feat(db): one local database per signed-in account`

---

### Task 5: Capa remota (`SyncRemote`), codec de filas y `server_now()`

**Files:**
- Create: `supabase/migrations/20261215000100_server_now.sql`
- Create: `lib/core/sync/sync_remote.dart` (interfaz y tipos, Dart puro)
- Create: `lib/core/sync/sync_tables.dart` (orden de tablas, FKs, claves naturales)
- Create: `lib/core/sync/row_codec.dart`
- Create: `lib/features/sync/data/supabase_sync_remote.dart`
- Create: `test/core/sync/fake_sync_remote.dart` (fake reutilizable)
- Test: `test/core/sync/row_codec_test.dart`, `test/core/sync/fake_sync_remote_test.dart`, `test/supabase/schema_parity_test.dart` (ampliar)

**Interfaces:**
- Produces:
  - SQL: `create function public.server_now() returns bigint language sql stable security invoker set search_path = '' as $$ select (extract(epoch from now()) * 1000)::bigint $$;` `revoke all … from public, anon; grant execute … to authenticated;`
  - `typedef RemoteRow = Map<String, Object?>;` (claves snake_case del servidor)
  - `sealed class PushRowResult` → `PushAccepted(String id)`, `PushDuplicateKey(String id)` (23505), `PushRejected(String id, String code)` (CHECK/FK/otro 4xx).
  - `abstract interface class SyncRemote { Future<int> serverNowMs(); Future<bool> accountHasData(); Future<List<RemoteRow>> pull(String table, {required int sinceMs, required int limit}); Future<List<PushRowResult>> push(String table, List<RemoteRow> rows); Future<RemoteRow?> findByNaturalKey(String table, Map<String, Object?> key); }` — errores de red/sesión se lanzan como `SyncNetworkException` / `SyncAuthException` (tipos en el mismo archivo).
  - `pull`: `server_updated_at > since` (ISO a partir de ms), orden ascendente, `limit`. `push`: `upsert` por `id` en lote; si el lote falla por una fila, reintenta fila por fila para clasificar.
  - `accountHasData`: alguna fila en `accounts`, `categories`, `transactions` o `user_settings` (limit 1 cada una).
  - `const List<String> syncTableOrder` = los 23 de `syncTables` del test de paridad, en orden de dependencias (padres primero).
  - `const List<SyncForeignKey> syncForeignKeys` (`childTable`, `column`, `parentTable`) — todas las FK entre tablas sincronizables.
  - `const Map<String, List<List<String>>> naturalKeys` — claves únicas no-`id` de §5.4b (de `indexes.drift`, `tables.dart` y migraciones del servidor), p. ej. `'user_settings': [['user_id']]`, `'loan_installments': [['loan_id','seq']]`, `'transactions': [['recurring_rule_id','recurring_due_on'], ['online_purchase_id','purchase_role']]`.
  - `class RowCodec { RemoteRow toRemote(TableInfo table, Map<String, Object?> localRow, String userId); Map<String, Object?> fromRemote(TableInfo table, RemoteRow row); }` — genérico por `table.$columns`: quita `sync_state` y `server_updated_at` al subir; bool local `int` ↔ `bool`; `server_updated_at` ISO ↔ ms; fuerza `user_id`.
  - `FakeSyncRemote`: tablas en memoria por usuario; `server_updated_at` creciente; aplica LWW de `sync_guard` (ignora `updated_at` menor); rechaza duplicados de `naturalKeys` entre filas vivas con `PushDuplicateKey`; reloj del servidor inyectable; puede simular `SyncNetworkException` en la llamada N.

- [ ] **Step 1: Tests de codec** (round-trip de una fila de cada tipo de columna; bool; `server_updated_at`; `user_id` forzado) y del fake (LWW, duplicado de clave natural, paginación por cursor).
- [ ] **Step 2: Ampliar `schema_parity_test.dart`**: `syncTableOrder` contiene exactamente `syncTables`; cada FK de `syncForeignKeys` aparece en las migraciones; cada padre va antes que su hijo en `syncTableOrder`; cada clave de `naturalKeys` existe como índice único (parcial o no) **tanto** en las migraciones del servidor **como** en la base local (`indexes.drift` / `tables.dart`). Si alguna falta en un lado, añadirla en una migración nueva del servidor o en el esquema local v7 (Task 1 ya bumpeó la versión; agregar el índice en `from6To7` si la tarea anterior no se ha fusionado, o en una migración de servidor nueva).
- [ ] **Step 3: Run** — FAIL.
- [ ] **Step 4: Implementar** archivos de Interfaces. Aplicar la migración `server_now` al proyecto Supabase con `apply_migration` y comprobar con `execute_sql` `select public.server_now();`.
- [ ] **Step 5: Run** `flutter test test/core/sync test/supabase` — PASS.
- [ ] **Step 6: Commit** `feat(sync): remote interface, row codec and server_now`

---

### Task 6: Motor de sincronización

**Files:**
- Create: `lib/core/sync/sync_engine.dart`
- Create: `lib/core/sync/sync_report.dart`
- Test: `test/core/sync/sync_engine_test.dart`, `test/core/sync/sync_convergence_test.dart`

**Interfaces:**
- Consumes: `SyncRemote`, `RowCodec`, `syncTableOrder`, `syncForeignKeys`, `naturalKeys` (Task 5); `SyncCursors`, `AppMeta` (Task 1).
- Produces:
  - `class SyncEngine { SyncEngine({required AppDatabase db, required SyncRemote remote, required String userId, required int Function() nowMs}); Future<SyncReport> syncOnce(); }` — un ciclo completo; nunca dos a la vez (si se llama durante un ciclo, devuelve el `Future` en curso).
  - `class SyncReport { final int pushed; final int pulled; final int rejected; final bool completed; }`
  - `Future<int> pendingCount()` y `Future<int> rejectedCount()` en el mismo engine (filas `sync_state` 1 y 2 en todas las tablas).
- Algoritmo (spec §5.3, §5.4b):
  1. `serverNowMs()` → guardar `sync.clock_skew_ms = server − nowMs()`.
  2. Push por `syncTableOrder`; en `categories` filas con `parent_id` nulo primero. Lotes de 200. `PushAccepted` → `sync_state = 0` solo si `updated_at` no cambió desde la lectura. `PushDuplicateKey` → resolver con la fila del servidor (`findByNaturalKey`): guardarla localmente, re-apuntar las FK de `syncForeignKeys` de la fila local a la del servidor, marcar la local `deleted_at = now`, `sync_state = 1`. `PushRejected` → `sync_state = 2` + `AppLogger.warn` con tabla y código (sin datos).
  3. Pull por `syncTableOrder`, desde `cursorMs − 5000`, páginas de 500. Por fila: si no existe local → insertar (`sync_state = 0`); si existe con `sync_state = 1` y `updated_at` local mayor → conservar; si no → reemplazar. Si la inserción choca con una clave natural de otra fila local → misma resolución que `PushDuplicateKey`. Tras cada página: commit local y `cursorMs = max(server_updated_at)` en la misma transacción.
  4. Tras bajar `loans` y `loan_installments`: reconciliación — cuotas vivas con `seq` mayor que el plazo del préstamo → tombstone.
  5. `sync.last_success_ms = nowMs()` si todo terminó.
  - `SyncNetworkException` / `SyncAuthException` cortan el ciclo con `completed = false`; nada se pierde.
- Las escrituras locales de los repositorios siguen usando su reloj; la corrección por desfase se aplica en un helper `int stampNow()` (nuevo, en `lib/core/sync/clock.dart`) que lee `sync.clock_skew_ms`. Los repositorios que hoy calculan `now` para `updated_at` pasan a usarlo vía un provider `syncClockProvider` (cambio mecánico; el test de convergencia lo exige).

- [ ] **Step 1: Tests del motor** (con `FakeSyncRemote`, dos `AppDatabase` en memoria = dos dispositivos):
  - `pushes pending rows in dependency order and marks them synced`
  - `a row edited during the push stays pending`
  - `pull pages through more than 500 rows of parents and children` (Review Focus 2)
  - `cursor only advances after the page is stored` (simular fallo tras la página 1 y reintentar; Review Focus 1)
  - `local pending newer edit survives a pull`
  - `duplicate natural key: server row wins and references are repointed` (dos `user_settings`; dos `card_statement_notes` con `account_id`+`statement_on` iguales)
  - `rejected rows do not block the rest and count as rejected`
  - `network or auth failure leaves rows pending and completed=false` (Review Focus 4)
  - `clock skew: a late device's new edit still wins` (dispositivo con reloj −3 h; Review Focus 3)
  - `orphan installments beyond the term are tombstoned after pull`
- [ ] **Step 2: Test de convergencia (criterio del ROADMAP)**: dispositivos A y B sincronizados; ambos editan la misma transacción sin conexión (B después); sync en orden A,B,A y en orden B,A,B → ambas bases y el servidor quedan con la versión de B. Igual con una transacción borrada en A y editada antes en B (tombstone más nuevo gana).
- [ ] **Step 3: Run** — FAIL.
- [ ] **Step 4: Implementar** `SyncEngine`, `SyncReport`, `clock.dart` y el cambio a `syncClockProvider`.
- [ ] **Step 5: Run** `flutter test` completo — PASS.
- [ ] **Step 6: Commit** `feat(sync): push/pull engine with LWW, cursors and natural-key resolution`

---

### Task 7: Primer inicio de sesión de una cuenta (adopción)

**Files:**
- Create: `lib/features/sync/data/account_database_bootstrap.dart`
- Create: `lib/features/sync/presentation/account_setup_page.dart`
- Modify: `lib/core/db/database_provider.dart`, `lib/app/router.dart` (ruta `/setup` fuera del shell)
- Modify: `lib/l10n/app_es.arb`
- Test: `test/features/sync/data/account_database_bootstrap_test.dart`, `test/features/sync/presentation/account_setup_page_test.dart`

**Interfaces:**
- Consumes: `LocalDatabaseStore`, `DeviceRegistry`, `accountDatabaseName` (Task 4); `SyncRemote.accountHasData`, `SyncEngine` (Tasks 5-6).
- Produces:
  - `sealed class SetupOutcome` → `SetupReady()`, `SetupNeedsConnection()`.
  - `class AccountDatabaseBootstrap { Future<SetupOutcome> prepare(String userId); }`:
    - base `finan_<userId>` con datos → `SetupReady`.
    - sin conexión para decidir → `SetupNeedsConnection`.
    - cuenta vacía + base heredada `finan` con datos + `legacyAdoptedBy() == null` → copiar fila a fila (API tipada, todas las tablas incl. `app_meta` salvo claves `sync.*`) a `finan_<userId>`, `user_id = userId`, `sync_state = 1`, `user_settings.id` = v5 del usuario (re-apuntando nada: ninguna FK apunta a `user_settings`), `markLegacyAdopted(userId)`; `SetupReady`.
    - cuenta vacía en otro caso → base nueva con `Seeder(userId: …)`; `SetupReady`.
    - cuenta con datos → base nueva con `Seeder.none()` y `syncOnce()` hasta `completed`; `SetupReady`.
  - `accountSetupProvider` (FutureProvider por `userId`) y la puerta: con sesión y setup no listo, el router redirige a `/setup`, que muestra "Bajando tus datos…" (cargando) o "Necesitas conexión para la primera vez con esta cuenta" + botón "Reintentar".
  - El generador de recurrencias (`recurring_runner.dart`) no corre hasta `SetupReady` y hasta que el primer `syncOnce()` de la sesión termine (`firstPullDoneProvider`, `bool`).
- Textos nuevos (`app_es.arb`): `setupDownloading` "Bajando tus datos…", `setupNeedsConnection` "Necesitas conexión para la primera vez con esta cuenta", `setupRetry` "Reintentar".

- [ ] **Step 1: Tests del bootstrap** — los cinco casos de arriba, más `legacy database already adopted by another account is not adopted again` y `an account with data never gets seeded categories` (ninguna categoría local antes del pull; tras el pull, solo las del servidor).
- [ ] **Step 2: Widget test** de `/setup`: cargando → listo navega a `/`; sin conexión muestra el texto y "Reintentar" vuelve a intentar.
- [ ] **Step 3: Run** — FAIL.
- [ ] **Step 4: Implementar.**
- [ ] **Step 5: Run** `flutter test` — PASS.
- [ ] **Step 6: Commit** `feat(sync): first sign-in adopts local data or downloads the account`

---

### Task 8: Disparadores, estado en pantalla, cerrar sesión y cuenta borrada

**Files:**
- Create: `lib/features/sync/presentation/sync_scheduler.dart`
- Create: `lib/features/sync/providers.dart`
- Create: `lib/features/sync/presentation/sync_status_tile.dart`
- Modify: `lib/features/auth/presentation/account_page.dart` (estado, "Sincronizar ahora", casilla de borrado en el diálogo de cerrar sesión)
- Modify: `lib/features/auth/presentation/delete_account_dialog.dart` (borrar la base local tras borrar la cuenta)
- Modify: `lib/features/auth/domain/auth_repository.dart`, `lib/features/auth/data/gateway_auth_repository.dart` (cuenta inexistente)
- Modify: `lib/app/app.dart` (montar el scheduler bajo la sesión)
- Modify: `lib/l10n/app_es.arb`
- Test: `test/features/sync/presentation/sync_scheduler_test.dart`, `test/features/sync/presentation/sync_status_tile_test.dart`, `test/features/auth/data/gateway_auth_repository_test.dart`, `test/features/auth/presentation/account_flow_test.dart`

**Interfaces:**
- Consumes: `SyncEngine` (Task 6), `sessionUserIdProvider`, `LocalDatabaseStore` (Task 4), `connectivityMonitorProvider`, `onlineProvider`.
- Produces:
  - `syncEngineProvider` (por sesión; `null` sin nube o sin usuario) y `syncStatusProvider` (`Stream<SyncStatus>`; `SyncStatus { DateTime? lastSuccess; int pending; int rejected; bool running; }`).
  - `SyncScheduler`: ciclo al arrancar con sesión, al volver a primer plano, 3 s después del último cambio local en tablas sincronizables (stream de `db.tableUpdates()`), cada 5 min solo en primer plano, al pasar `onlineProvider` a `true`; nada en segundo plano (pausa en `onHide`/`onPause` como el monitor). Backoff exponencial 5 s, 10 s, 20 s… máx. 5 min tras `completed = false`. Al cambiar de usuario, cancela timers y descarta el resultado del ciclo en curso (Review Focus 5).
  - `AuthRepository.watchAccountGone()` → `Stream<String>` con el `userId` cuando el servidor indica que el usuario no existe (`AuthException` con `code` `user_not_found`, o 403 "User from sub claim in JWT does not exist" al renovar o al sincronizar — `SyncAuthException` con ese motivo). Nunca por fallo de red. Reacción: cerrar sesión y `LocalDatabaseStore.delete(accountDatabaseName(userId))`.
  - **Borrar cuenta** (`delete_account_dialog.dart`): tras `deleteAccount()` con éxito → `LocalDatabaseStore.delete(accountDatabaseName(userId))`.
  - Diálogo de cerrar sesión: casilla "Borrar también los datos de este dispositivo" (desmarcada). Marcada y con `pending > 0`: texto de aviso "Tienes N cambios sin subir. Si borras los datos de este dispositivo, se pierden." Tras cerrar sesión, si estaba marcada → `LocalDatabaseStore.delete`.
  - `SyncStatusTile` en Más > Cuenta: "Sincronizado hace X min" / "N cambios por subir" / "N cambios no se pudieron subir" y botón "Sincronizar ahora".
- Textos nuevos: `syncLastSuccess` ("Sincronizado {when}"), `syncPending` ("{count, plural, =1{1 cambio por subir} other{{count} cambios por subir}}"), `syncRejected` ("{count, plural, =1{1 cambio no se pudo subir} other{{count} cambios no se pudieron subir}}"), `syncNow` "Sincronizar ahora", `signOutDeleteLocal` "Borrar también los datos de este dispositivo", `signOutDeleteLocalWarning` ("Tienes {count} cambios sin subir. Si borras los datos de este dispositivo, se pierden.").

- [ ] **Step 1: Tests del scheduler** (reloj fake): debounce de 3 s tras una escritura; periódico de 5 min; nada mientras está en segundo plano; backoff tras fallo; reintento al volver la conexión; `switching account mid-sync writes nothing into the new account's database`.
- [ ] **Step 2: Tests de UI y auth**: tile con los tres estados; "Sincronizar ahora" llama a `syncOnce`; cerrar sesión sin casilla conserva la base; con casilla la borra y avisa si hay pendientes; `account gone deletes the local database`, `deleting the account deletes the local database` y `a network error never deletes the local database`.
- [ ] **Step 3: Run** — FAIL.
- [ ] **Step 4: Implementar.**
- [ ] **Step 5: Run** `flutter test` — PASS.
- [ ] **Step 6: Commit** `feat(sync): scheduler, status, sign-out choice and deleted-account cleanup`

---

### Task 9: Cierre de fase

**Files:**
- Modify: `docs/ROADMAP.md` (parte 2 implementada, rama), `docs/SUPABASE_SETUP.md` (prueba manual de sync entre dos dispositivos y migración `server_now`), `docs/ARCHITECTURE.md` (ajustes finales si la implementación cambió algún detalle)

- [ ] **Step 1: Prueba manual documentada** en `SUPABASE_SETUP.md` §4: crear un gasto en Windows y verlo en Web; editar sin conexión en ambos y comprobar que gana el último; cerrar sesión, entrar con otra cuenta y no ver los datos; volver y verlos sin conexión.
- [ ] **Step 2: Run** `dart run build_runner build`, `flutter analyze` (0 issues), `flutter test`, `flutter build apk --debug`, `flutter build windows --debug`, `flutter build web` — todo verde; reportar la salida real.
- [ ] **Step 3: Revisar asesores de Supabase** (`get_advisors` security) y confirmar que solo aparece el WARN 0029 ya documentado.
- [ ] **Step 4: Commit** `docs: phase 4 part 2 sync implemented`
