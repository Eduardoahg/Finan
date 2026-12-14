# Fase 4 · Parte 1 — Servidor Supabase y cuentas · Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Dejar el proyecto Supabase "Finan" con las 23 tablas protegidas por RLS y probado con dos usuarios, y permitir crear cuenta / entrar con código / salir / eliminar cuenta desde la app, sin sincronizar datos.

**Architecture:** SQL versionado en `supabase/migrations/` aplicado al proyecto real con el conector Supabase (MCP `apply_migration`); prueba de aislamiento SQL en `supabase/tests/` ejecutada con `execute_sql`. En el cliente, feature `auth` (domain/data/presentation) sobre una interfaz `AuthGateway` que envuelve `supabase_flutter`, para poder probar sin red. Supabase solo se inicializa si el entorno trae URL y clave.

**Tech Stack:** Flutter 3.50 / Dart 3.14, Riverpod 3 (`riverpod_generator`), go_router, Drift (solo lectura del esquema para la paridad), Postgres 17 (Supabase), `supabase_flutter`, `flutter_secure_storage`.

**Spec:** `docs/superpowers/specs/2026-12-13-phase4-part1-server-accounts-design.md`

## Global Constraints

- Proyecto Supabase: ref `qzwlixitfherrdesthan` ("Finan", `us-east-2`). Migraciones y pruebas por conector MCP (`apply_migration`, `execute_sql`, `get_advisors`). No hay Supabase CLI, Docker ni `psql` en la máquina.
- Paquetes aprobados (y solo estos): `supabase_flutter`, `flutter_secure_storage`, últimas estables compatibles (`flutter pub add`).
- Tablas sincronizables = las 25 de `lib/core/db/tables.dart` menos `recurring_pending_notices` y `app_meta` (23). Nombres snake_case iguales a Drift.
- Columnas comunes (ARCHITECTURE §4.1): `id uuid primary key`, `user_id uuid not null references auth.users(id) on delete cascade`, `created_at bigint not null`, `updated_at bigint not null`, `deleted_at bigint`, `server_updated_at timestamptz not null default now()`. Sin `sync_state` en servidor.
- Tipos: id/FK de texto UUID → `uuid`; `int` → `bigint`; `bool` → `boolean`; fecha local `YYYY-MM-DD` → `date`; resto de texto → `text` con los mismos límites de longitud. CHECK equivalentes a los de Drift + `currency_code ~ '^[A-Z]{3}$'` y `abs(<monto>) <= 1000000000000000` en columnas de dinero. FKs entre filas `on delete restrict`.
- RLS por tabla exactamente como ARCHITECTURE §5.3 (enable + force, select/insert/update con `(select auth.uid()) = user_id`, sin DELETE, `revoke all ... from anon`). Trigger `sync_guard` (§5.2) en cada tabla. `assert_same_owner` en cada tabla con FKs.
- `assert_same_owner`: una función genérica de trigger que recibe pares (columna, tabla) en `TG_ARGV` y usa `EXECUTE format('... %I.%I ...') USING` (identificadores fijos al crear el trigger, valores por `USING`); es la única excepción a "sin SQL dinámico" y nunca recibe texto del usuario.
- `user_settings.user_id` es `unique`.
- Migraciones ya aplicadas no se editan: una corrección es una migración nueva.
- Secretos: nunca `service_role`, contraseñas ni tokens en repo, logs o cliente. `env/example.json` versionado con claves vacías; `env/*.json` reales ignorados.
- Env: `SUPABASE_URL`, `SUPABASE_ANON_KEY` vía `String.fromEnvironment`. Vacíos → Modo Solo Local, sin sección Cuenta ni ruta.
- Login: OTP por correo de 6 dígitos (`signInWithOtp` + `verifyOTP` tipo email). Sin contraseña, sin enlace mágico, sin flujo de redirección (PKCE por defecto del paquete; `detectSessionInUri: false`).
- Sesión: `flutter_secure_storage` en Android/Windows; almacenamiento por defecto en Web. Restaurada antes del primer frame.
- Cerrar sesión conserva datos locales. `user_id` local no se toca en esta parte.
- CLAUDE.md: Result/Failure sin excepciones entre capas, textos en `app_es.arb`, tokens de `lib/core/theme/`, `AppLogger` sin correo/tokens, widgets sin lógica de negocio, `flutter analyze` 0, tests verdes, builds apk/windows/web al final.
- Commits Conventional en inglés con los trailers del proyecto.

## Review Focus

1. Código pegado con espacios o guiones ("123 456", "123-456") → se acepta como `123456`; letras o ≠ 6 dígitos → error de validación sin llamar a la red. (Task 5)
2. Correo con mayúsculas o espacios alrededor → se normaliza (trim + minúsculas) antes de enviar y se muestra normalizado. (Task 5)
3. Sin red al pedir o verificar el código → `Failure` con mensaje claro, la pantalla sigue usable, nada se cuelga. (Task 5, Task 7)
4. Reenviar demasiado pronto / límite de envío (HTTP 429) → mensaje de espera y botón "Reenviar" deshabilitado con cuenta atrás de 60 s. (Task 5, Task 7)
5. Sesión guardada inválida al arrancar (cuenta borrada en otro dispositivo, refresh rechazado) → la app arranca en estado local sin error visible. (Task 6)

---

### Task 1: Configuración, paquetes y `SupabaseConfig`

**Files:**
- Modify: `pubspec.yaml` (vía `flutter pub add supabase_flutter flutter_secure_storage`), `lib/app/env.dart`, `env/example.json`
- Create: `lib/core/supabase/supabase_config.dart`
- Test: `test/core/supabase/supabase_config_test.dart`

**Interfaces:**
- Produces: `class SupabaseConfig { const SupabaseConfig({required String url, required String anonKey}); bool get isConfigured; static const SupabaseConfig fromEnvironment; }` — `isConfigured` = ambos no vacíos y `url` empieza por `https://`. `Env.supabaseUrl`, `Env.supabaseAnonKey` (`String.fromEnvironment`, default `''`).

- [ ] **Step 1: Write the failing tests:** `empty url or key is not configured`; `https url and key is configured`; `http url is not configured`.
- [ ] **Step 2:** Run `flutter test test/core/supabase` → FAIL (no existe).
- [ ] **Step 3:** `flutter pub add supabase_flutter flutter_secure_storage`; implementar; `env/example.json` = `{"APP_ENV": "dev", "SUPABASE_URL": "", "SUPABASE_ANON_KEY": ""}`.
- [ ] **Step 4:** Run tests → PASS; `flutter analyze` → 0; `flutter build windows --debug` compila con los plugins nuevos.
- [ ] **Step 5:** Commit `build(auth): add supabase config and approved packages`.

### Task 2: Migración base y tablas núcleo + test de paridad

**Files:**
- Create: `supabase/migrations/20261213000100_sync_functions.sql`, `supabase/migrations/20261213000200_core_tables.sql`, `test/supabase/schema_parity_test.dart`

**Interfaces:**
- Produces: funciones `public.sync_guard()` (§5.2) y `public.assert_same_owner()` (trigger genérico, ver Global Constraints). Tablas núcleo: `user_settings`, `accounts`, `categories`, `counterparties`, `income_sources`, `tags`, `transactions`, `transaction_tags`, `exchange_rates`, `recurring_rules`.
- Produces (test): `schema_parity_test.dart` lee todos los `supabase/migrations/*.sql` como texto y, para cada nombre de una lista `syncTables`, exige `create table public.<t>`, `enable row level security`, `force row level security`, las tres políticas `<t>_select/_insert/_update`, `revoke all on public.<t> from anon`, `create trigger trg_<t>_sync`; y que no exista ninguna `for delete` policy. En esta tarea `syncTables` = las 10 núcleo. Un segundo test compara los nombres de columnas de cada tabla del migration con los de la tabla Drift (`AppDatabase(NativeDatabase.memory()).allTables`, `actualTableName` y `$columns`), excluyendo `sync_state`.

- [ ] **Step 1: Write the failing parity tests** (`core tables have rls, policies and sync trigger`, `core tables match drift columns`).
- [ ] **Step 2:** Run `flutter test test/supabase` → FAIL.
- [ ] **Step 3:** Escribir las dos migraciones (orden de dependencias; CHECK e índices parciales de `indexes.drift` para estas tablas; `assert_same_owner` en cada FK).
- [ ] **Step 4:** Run tests → PASS. Aplicar ambas con MCP `apply_migration` (project `qzwlixitfherrdesthan`, mismo nombre que el archivo) → éxito; `list_tables` muestra las 10 con `rls_enabled: true`.
- [ ] **Step 5:** Commit `feat(supabase): sync functions and core tables with rls`.

### Task 3: Resto de tablas (préstamos, ahorro, metas, tarjetas, compras)

**Files:**
- Create: `supabase/migrations/20261213000300_loans_tables.sql` (`loans`, `loan_installments`, `loan_payments`, `loan_rate_changes`, `loan_insurances`, `loan_guarantees`), `supabase/migrations/20261213000400_savings_cards_purchases.sql` (`savings_profiles`, `savings_rates`, `savings_goals`, `goal_contributions`, `couriers`, `online_purchases`, `card_statement_notes`)
- Modify: `test/supabase/schema_parity_test.dart` (`syncTables` = todas las tablas Drift salvo `recurring_pending_notices` y `app_meta`; test `exactly 23 sync tables`)
- Modify: `transactions` necesita FKs a `loans`/`online_purchases`: se agregan con `alter table ... add constraint` en estas migraciones.

**Interfaces:**
- Consumes: `sync_guard`, `assert_same_owner` (Task 2).

- [ ] **Step 1:** Ampliar `syncTables` y añadir `exactly 23 sync tables` → Run → FAIL.
- [ ] **Step 2:** Escribir las migraciones (incluidos el CHECK `est_total_minor = est_product_minor + est_courier_minor + est_taxes_minor` de `online_purchases` y los índices parciales vivos de `indexes.drift`, p. ej. `idx_tx_purchase_role`).
- [ ] **Step 3:** Run tests → PASS. `apply_migration` de ambas → éxito; `list_tables` muestra 23 tablas, todas con RLS.
- [ ] **Step 4:** Commit `feat(supabase): loans, savings, goals, cards and purchases tables`.

### Task 4: Eliminar cuenta + prueba de aislamiento con dos usuarios

**Files:**
- Create: `supabase/migrations/20261213000500_delete_my_account.sql`, `supabase/tests/isolation_test.sql`, `supabase/tests/README.md` (cómo ejecutarla con el conector y salida esperada)

**Interfaces:**
- Produces: `public.delete_my_account() returns void language plpgsql security definer set search_path = ''` — borra las filas de `auth.uid()` en las 23 tablas en orden inverso de dependencias y al final `auth.users where id = auth.uid()`; `revoke execute ... from public, anon; grant execute ... to authenticated`. RPC usado por Task 5: `delete_my_account`.
- Produces: `isolation_test.sql` — una sola transacción que termina en `rollback`; crea usuarios A y B en `auth.users`; simula cada uno con `set local role authenticated` + `select set_config('request.jwt.claims', '{"sub":"<uuid>","role":"authenticated"}', true)`; falla con `raise exception '<tabla>: <caso>'` y, si todo pasa, termina con `select 'ISOLATION OK'`.

- [ ] **Step 1: Write the isolation test** con estos casos, para **cada** tabla sincronizable: B no ve filas de A (`count = 0`); B no puede insertar con `user_id` de A; `update` de B sobre fila de A afecta 0 filas; `delete` está denegado para `authenticated`; `anon` ve 0 filas. Casos sueltos: B no puede crear una transacción propia con `account_id` de A (`assert_same_owner`); `update` que cambia `user_id`/`id`/`created_at` los deja como estaban; `update` con `updated_at` menor no cambia la fila (`sync_guard`); `delete_my_account()` como A borra todo lo de A (incluida `auth.users`) y deja intactas las filas de B.
- [ ] **Step 2:** Ejecutar con MCP `execute_sql` **antes** de aplicar la migración 0500 → FAIL (no existe `delete_my_account`).
- [ ] **Step 3:** Escribir la migración y aplicarla con `apply_migration`.
- [ ] **Step 4:** Ejecutar el test → `ISOLATION OK`. `get_advisors` (security) → sin alertas (o cada alerta resuelta con una migración nueva y el test re-ejecutado). Copiar ambas salidas en el reporte.
- [ ] **Step 5:** Commit `feat(supabase): delete my account and two-user isolation test`.

### Task 5: Dominio y repositorio de autenticación

**Files:**
- Create: `lib/features/auth/domain/auth_state.dart`, `lib/features/auth/domain/auth_repository.dart`, `lib/features/auth/domain/auth_input.dart`, `lib/features/auth/data/auth_gateway.dart`, `lib/features/auth/data/supabase_auth_gateway.dart`, `lib/features/auth/data/gateway_auth_repository.dart`
- Modify: `lib/core/result/result.dart` (nuevas `NetworkFailure`, `RateLimitFailure`, `AuthFailure`)
- Test: `test/features/auth/domain/auth_input_test.dart`, `test/features/auth/data/gateway_auth_repository_test.dart`

**Interfaces:**
- Produces: `sealed class AuthState` (freezed): `AuthState.local()`, `AuthState.codeSent(String email)`, `AuthState.signedIn({required String email, required String userId})`.
- Produces: `String? normalizeEmail(String input)` (trim + minúsculas; null si no válido); `String? normalizeOtp(String input)` (quita espacios y guiones; null si no son exactamente 6 dígitos).
- Produces: `abstract interface class AuthRepository { Stream<AuthState> watchState(); Future<Result<void>> requestCode(String email); Future<Result<void>> verifyCode(String email, String code); Future<Result<void>> signOut(); Future<Result<void>> deleteAccount(); }`. Correo/código inválidos → `ValidationFailure({'email' | 'code': ...})` sin llamar al gateway.
- Produces: `abstract interface class AuthGateway { Stream<({String email, String userId})?> watchUser(); Future<void> sendOtp(String email); Future<void> verifyOtp(String email, String token); Future<void> signOut(); Future<void> callDeleteMyAccount(); }` — `SupabaseAuthGateway` lo implementa con `signInWithOtp(email:, shouldCreateUser: true)`, `verifyOTP(type: OtpType.email)`, `signOut()`, `rpc('delete_my_account')` seguido de `signOut()`.
- Mapeo de errores en `GatewayAuthRepository`: sin red (`SocketException`/`ClientException`/timeout) → `NetworkFailure`; `AuthException` con status 429 → `RateLimitFailure`; código inválido o vencido → `AuthFailure('El código no es válido o venció')`; otro → `AuthFailure` genérico. Mensajes en español aquí, como el resto de Failures del proyecto.

- [ ] **Step 1: Write the failing tests:** `normalizeOtp accepts "123 456" and "123-456"`; `normalizeOtp rejects "12345a" and "1234567"`; `normalizeEmail trims and lowercases`; `invalid email returns ValidationFailure without calling the gateway`; `requestCode maps no network to NetworkFailure`; `requestCode maps 429 to RateLimitFailure`; `verifyCode maps invalid token to AuthFailure`; `watchState emits local then signedIn after verify`; `deleteAccount calls rpc then signs out` (con un `FakeAuthGateway` en memoria).
- [ ] **Step 2:** Run `flutter test test/features/auth` → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** Run → PASS; `flutter analyze` 0.
- [ ] **Step 5:** Commit `feat(auth): auth domain and repository over a supabase gateway`.

### Task 6: Arranque, almacenamiento seguro de sesión y providers

**Files:**
- Create: `lib/core/supabase/supabase_bootstrap.dart`, `lib/core/supabase/secure_session_storage.dart`, `lib/features/auth/providers.dart`
- Modify: `lib/app/bootstrap.dart` (`await` de la inicialización antes de `runApp`; `bootstrap` pasa a `Future<void>`), `lib/main.dart`
- Test: `test/core/supabase/secure_session_storage_test.dart`, `test/features/auth/providers_test.dart`

**Interfaces:**
- Consumes: `SupabaseConfig` (Task 1), `AuthRepository`/`AuthGateway` (Task 5).
- Produces: `Future<bool> initSupabase(SupabaseConfig config)` — si `!config.isConfigured` devuelve `false` sin tocar la red; si no, `Supabase.initialize(url, anonKey, authOptions: FlutterAuthClientOptions(localStorage: kIsWeb ? null : SecureSessionStorage(...)))`; cualquier error al recuperar la sesión se registra con `AppLogger.warning` (sin datos) y la app sigue en local.
- Produces: `class SecureSessionStorage extends LocalStorage` sobre una interfaz `KeyValueStore` (`read/write/delete`) con implementación `flutter_secure_storage`; clave `finan.supabase.session`.
- Produces providers (`riverpod_generator`): `supabaseConfigProvider` (SupabaseConfig), `cloudEnabledProvider` (bool, override en bootstrap con el resultado de `initSupabase`), `authRepositoryProvider` (AuthRepository; lanza `StateError` si se lee con la nube desactivada), `authStateProvider` (Stream<AuthState>).

- [ ] **Step 1: Write the failing tests:** `storage persists, reads and removes the session` (fake `KeyValueStore`); `initSupabase returns false and does nothing when not configured`; `authStateProvider maps gateway user to signedIn and null to local`; `a rejected stored session ends in local state` (fake gateway que emite error y luego null).
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implementar; `bootstrap` sobreescribe `cloudEnabledProvider`.
- [ ] **Step 4:** Run tests → PASS; `flutter test` completo verde (el smoke test sigue arrancando sin claves).
- [ ] **Step 5:** Commit `feat(auth): init supabase only when configured and keep the session in secure storage`.

### Task 7: Pantallas de cuenta

**Files:**
- Create: `lib/features/auth/presentation/account_page.dart`, `sign_in_email_page.dart`, `sign_in_code_page.dart`, `delete_account_dialog.dart`
- Modify: `lib/app/router.dart` (`Routes.account = '/more/account'`, `Routes.signInEmail = '/more/account/email'`, `Routes.signInCode = '/more/account/code'`; rutas registradas solo si `cloudEnabledProvider`), `lib/features/settings/presentation/more_page.dart` (entrada "Cuenta" solo si `cloudEnabledProvider`), `lib/l10n/app_es.arb`
- Test: `test/features/auth/presentation/account_flow_test.dart`

**Interfaces:**
- Consumes: `authStateProvider`, `authRepositoryProvider`, `cloudEnabledProvider` (Task 6).
- UI: Cuenta local → texto "Tus datos están solo en este dispositivo" + botón "Crear cuenta o entrar". Correo → campo + "Enviarme el código". Código → campo de 6 dígitos (teclado numérico, acepta pegado con espacios/guiones), "Entrar", "Reenviar código" con cuenta atrás de 60 s, "Cambiar correo". Con sesión → correo, "Cerrar sesión" (confirma; dice que los datos de este dispositivo se conservan), "Eliminar mi cuenta" → diálogo que exige escribir `ELIMINAR` y explica que borra la cuenta y los datos del servidor y conserva los del dispositivo. Errores (`Failure.message`) en línea bajo el campo o en SnackBar; indicador de progreso mientras espera.

- [ ] **Step 1: Write the failing widget tests** (repositorio fake, `cloudEnabledProvider` override): `more page hides Cuenta when cloud is disabled`; `request code then verify signs in and shows the email`; `pasted "123 456" is accepted`; `network failure shows the message and keeps the form`; `resend is disabled for 60 seconds after sending`; `delete requires typing ELIMINAR and returns to local state`; `sign out keeps local data` (una cuenta local creada antes sigue en la lista de cuentas tras salir).
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implementar (textos al ARB, tokens, responsivo como el resto de `/more`).
- [ ] **Step 4:** Run `flutter test test/features/auth` → PASS; `flutter analyze` 0.
- [ ] **Step 5:** Commit `feat(auth): account screens with email code sign-in, sign-out and delete`.

### Task 8: Documentación y cierre

**Files:**
- Create: `docs/SUPABASE_SETUP.md`
- Modify: `docs/ARCHITECTURE.md` (§1 paquetes con fase real, §5 proyecto/OTP/Gmail/`delete_my_account`/`assert_same_owner` genérico, §6.1 parte 1 sin sync), `docs/ROADMAP.md` (Fase 4 partida en 4 partes; parte 1 implementada en su rama, sin fusionar)

- [ ] **Step 1:** `docs/SUPABASE_SETUP.md`: claves en `env/dev.json` (de dónde salen URL y clave publicable; nunca `service_role`); SMTP Gmail con `finan.app.2026@gmail.com` (verificación en dos pasos, contraseña de aplicación, host `smtp.gmail.com`, puerto 465, remitente, ~500/día); plantilla "Magic Link" con `{{ .Token }}` y longitud de código 6; cómo re-ejecutar `supabase/tests/isolation_test.sql`.
- [ ] **Step 2:** `git grep -nE "service_role|eyJ[A-Za-z0-9_-]{20,}"` → sin resultados fuera de docs que lo mencionan como prohibido.
- [ ] **Step 3:** `dart run build_runner build` (restaurar solo ruido de formato/EOL), `flutter analyze` → "No issues found!", `flutter test` → todo verde.
- [ ] **Step 4:** `flutter build apk --debug`, `flutter build windows --debug`, `flutter build web` → los tres "Built".
- [ ] **Step 5:** Commit `docs: supabase setup and mark phase 4 part 1 as implemented`.

La prueba manual en dispositivos (pedir código, entrar, salir, eliminar en Android/Windows/Web) la hace el usuario tras configurar SMTP y plantilla; queda listada en `SUPABASE_SETUP.md`.
