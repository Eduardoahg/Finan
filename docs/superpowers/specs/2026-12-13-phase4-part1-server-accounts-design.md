# Fase 4 · Parte 1 — Servidor Supabase y cuentas de usuario (diseño)

Fecha: 2026-12-13. Estado: aprobado por el usuario (2026-12-13, "Sí, apruébalo").
Fuentes: `docs/ROADMAP.md` (Fase 4), `docs/ARCHITECTURE.md` §4.1, §5, §6.1, §6.3, `CLAUDE.md`.

## 1. Intención

Finan la usarán **varias personas**, cada una con **su propia cuenta**, en **Android, Windows y Web**. Las finanzas de cada persona son **totalmente separadas**: nadie ve ni comparte nada con otro usuario (decisión del usuario, 2026-12-13).

La Fase 4 se parte en cuatro (orden elegido por el usuario, "A"):

1. **Servidor + cuentas** ← este documento.
2. Sincronización (subir datos locales, push/pull, LWW, resolver antes ARCHITECTURE §6.2 punto 5, préstamos importados).
3. Bloqueo local (PIN, biometría, auto-bloqueo, `FLAG_SECURE`, overlay).
4. Endurecimiento (CSP Web, respaldo cifrado, evaluación SQLCipher).

La parte 1 deja el **servidor listo y probado** y permite **crear cuenta, entrar, salir y borrar la cuenta**. **No sincroniza datos** (eso es la parte 2): con sesión iniciada la app sigue trabajando con su base local igual que hoy.

Backend: **Supabase** (elegido por el usuario tras comparar Neon, Firebase, Google Drive y PocketBase). Plan gratuito: el proyecto se pausa solo si ningún dispositivo lo usa en 7 días; los datos locales siguen funcionando y se reactiva desde el panel.

## 2. Objetivos

- O1. Proyecto Supabase gratuito con las **23 tablas sincronizables** de ARCHITECTURE §5.3, mismo esquema que Drift (snake_case, tipos de §4.1), migraciones SQL versionadas y explícitas por tabla en `supabase/migrations/`.
- O2. Validación en servidor: `CHECK` equivalentes a los de Drift (enums, rangos, longitudes, `currency_code ~ '^[A-Z]{3}$'`, `abs(monto) <= 10^15`), trigger `sync_guard` (LWW + inmutables + `server_updated_at`) y trigger `assert_same_owner` en cada FK.
- O3. RLS activo y forzado en todas las tablas: `select/insert/update` solo `auth.uid() = user_id`; **sin política DELETE**; `revoke all ... from anon`.
- O4. **Prueba de aislamiento con dos usuarios**: A no puede leer, insertar, modificar ni enlazar (FK) filas de B, ni cambiar `user_id`/`id`/`created_at`. Es criterio de aceptación de la parte.
- O5. Inicio de sesión **sin contraseña por código de 6 dígitos al correo** (OTP de Supabase Auth) en las tres plataformas.
- O6. Correo saliente por **SMTP de la cuenta Gmail dedicada `finan.app.2026@gmail.com`** (confirmada por el usuario), configurado por el usuario en el panel de Supabase.
- O7. Pantalla **Cuenta** en Ajustes: estado (local / con sesión), correo, cerrar sesión, **eliminar mi cuenta**.
- O8. Sesión guardada de forma segura: Android Keystore y Windows DPAPI vía `flutter_secure_storage`; Web con el almacenamiento por defecto de Supabase (refresh rotativo) y la limitación documentada (ARCHITECTURE §6.3).

## 3. No-objetivos

- Sincronizar datos, subir datos locales, asignar `user_id` a filas locales (parte 2).
- Compartir datos entre usuarios, hogares, roles (el usuario lo descartó: todo separado).
- Inicio con Google u otros proveedores (Google OAuth llega en la Fase 5 por Gmail).
- PIN, biometría, cifrado local (partes 3 y 4). Realtime.

## 4. Anti-objetivos (fracaso aunque "funcione")

- Que un usuario pueda ver o tocar cualquier dato de otro por cualquier vía (API REST, FK adivinando UUID, cambiar `user_id`).
- Que la `service_role` key, la contraseña de aplicación de Gmail o cualquier secreto aparezca en el repositorio, en `env/*.json` versionados, en logs o en el cliente.
- Que la app deje de funcionar sin cuenta o sin red. Modo Solo Local sigue siendo el predeterminado.
- Que cerrar sesión borre datos locales sin preguntar.

## 5. Restricciones

- CLAUDE.md completo (dinero `int`, Result/Failure, capas, ARB, tokens, `AppLogger` sin datos sensibles, no `print`).
- **Paquetes aprobados por el usuario (2026-12-13):** `supabase_flutter` y `flutter_secure_storage` (últimas estables compatibles). Son los únicos de esta parte; cualquier otro requiere nueva aprobación.
- **Proyecto:** ya existe un proyecto Supabase vacío llamado "Finan" (ref `qzwlixitfherrdesthan`, región `us-east-2`, creado 2026-12-10, sin tablas ni migraciones). Se usa ese (confirmado por el usuario, 2026-12-13: "Sí a las tres"), incluido aplicar ahí las migraciones y la prueba de aislamiento con el conector.
- **Herramientas:** en esta máquina no hay Supabase CLI, Docker ni `psql`. Las migraciones se aplican y la prueba de aislamiento se ejecuta con el conector Supabase (MCP: `apply_migration`, `execute_sql`) contra el proyecto real; los archivos SQL del repo son la fuente de verdad y se aplican tal cual.
- Config por `--dart-define-from-file=env/<entorno>.json`: `SUPABASE_URL` y `SUPABASE_ANON_KEY` (clave publicable). `env/example.json` versionado con valores vacíos. Sin esas claves la app funciona en Modo Solo Local y oculta la sección Cuenta.
- La contraseña de aplicación de Gmail **la pone el usuario directamente en el panel de Supabase** (Auth → SMTP). Nunca pasa por el repositorio ni por el asistente.
- Sin `DELETE` desde cliente sobre tablas de datos; la única eliminación es "eliminar mi cuenta" (abajo).

## 6. Enfoques considerados

Orden de la Fase 4 (elegido A):
- **A — Nube primero (elegido):** servidor + cuentas → sync → bloqueo → endurecimiento. Lo que justifica la fase (varias personas, varios dispositivos) llega primero; las dos primeras partes son las más pesadas.
- B — Bloqueo primero: algo útil y pequeño pronto, pero retrasa lo que el usuario pidió.

Backend (elegido Supabase): Neon (no se pausa; Auth + Data API compatibles, pero sin SDK Flutter oficial: más código propio en la sesión), Firebase (no SQL, Windows débil), Google Drive como archivo (simple, pero no sirve para varias cuentas con servidor), PocketBase (servidor propio que mantener). Servicio de sync de terceros (PowerSync) descartado: otro proveedor con sus límites; el motor ya está diseñado (§6.2).

Método de acceso (mi propuesta, aceptada sin objeción): **código OTP de 6 dígitos**. Enlace mágico falla en Windows (deep links de escritorio); contraseña = otro secreto que proteger, recuperar y validar.

## 7. Diseño

### 7.1 Servidor (`supabase/`)

- `supabase/migrations/<timestamp>_<nombre>.sql`, explícitas por tabla, sin SQL dinámico. Orden: funciones comunes (`sync_guard`, `assert_same_owner`), luego tablas en orden de dependencias (settings → accounts → categories → … → transactions → tablas de enlace), cada una con: columnas de §4.1 (`id uuid pk`, `user_id uuid not null references auth.users on delete cascade`, `created_at`, `updated_at`, `deleted_at` `bigint`, `server_updated_at timestamptz not null default now()`), sus columnas y `CHECK`, FKs `on delete restrict`, índices (incluidos los parciales "solo filas vivas" que existen en Drift), trigger `sync_guard`, trigger `assert_same_owner` si tiene FKs, bloque RLS de §5.3.
- `user_settings`: una fila por usuario (`user_id` único).
- Paridad con Drift: el esquema servidor refleja `lib/core/db/tables.dart` + `indexes.drift` del esquema v6. Columnas solo-locales (`sync_state`) no existen en servidor.
- **Eliminar mi cuenta:** función `public.delete_my_account()` `security definer`, `search_path` fijo, ejecutable solo por `authenticated`, que borra `auth.users where id = auth.uid()`; los datos del usuario caen por `on delete cascade` de `user_id`. Es la única ruta de borrado físico y solo afecta al propio usuario. *Mi decisión:* como las FKs entre filas son `on delete restrict`, la función borra primero las filas del usuario tabla por tabla en orden inverso de dependencias y al final la fila de `auth.users`, todo en una transacción; las FKs no se relajan. Probado en la prueba de aislamiento (borrar a A no toca nada de B).
- Seguridad del proyecto: Security Advisor de Supabase sin alertas; confirmación de correo/OTP activada; límites de envío de OTP por defecto de Supabase.

### 7.2 Prueba de aislamiento

Script SQL versionado (`supabase/tests/`), ejecutado contra el proyecto real con el conector (no hay entorno local), que, dentro de una transacción con `rollback`, simula dos usuarios autenticados (claims JWT de A y de B) y comprueba en **cada tabla**: B no ve filas de A; B no puede insertar con `user_id` de A; B no puede actualizar filas de A; B no puede crear una fila propia con FK a una fila de A (`assert_same_owner`); nadie puede cambiar `id/user_id/created_at`; `anon` no lee nada; `DELETE` es rechazado; `sync_guard` descarta un `updated_at` más viejo. Además, test Dart de paridad que verifica que cada tabla sincronizable de Drift tiene su `create table`, RLS forzado, las tres políticas y su trigger `sync_guard` en las migraciones.

### 7.3 Cliente (`lib/features/auth/`, `lib/core/supabase/`)

- `core/supabase`: inicialización de Supabase solo si `SUPABASE_URL`/`SUPABASE_ANON_KEY` están definidos; almacenamiento de sesión con `flutter_secure_storage` en Android/Windows, por defecto en Web. La sesión guardada se restaura al iniciar, antes del primer frame (inicialización en `main`). *Mi decisión (precisada):* el login por OTP no usa redirección y el cliente nunca acepta una sesión desde una URL (`detectSessionInUri: false`); el tipo de flujo es el del paquete por defecto (PKCE). Donde este documento o el plan dicen "sin PKCE" se entiende "sin flujo de redirección".
- `features/auth/domain`: `AuthState` (local | codeSent(email) | signedIn(email, userId)), interfaz `AuthRepository`: `requestCode(email)`, `verifyCode(email, code)`, `signOut()`, `deleteAccount()`, `watchState()` → `Result`. Validación de correo y de código (6 dígitos) en dominio.
- `features/auth/data`: implementación con Supabase Auth (`signInWithOtp`, `verifyOTP` tipo email, `signOut`, RPC `delete_my_account`). Errores de red/límite de envío/código inválido o vencido → `Failure` con mensaje del ARB; nada de excepciones entre capas. `AppLogger` sin correo ni tokens.
- `features/auth/presentation`: sección **Cuenta** en Ajustes (`/more/account`, la ruta y la entrada solo existen si hay claves configuradas): sin sesión → "Crear cuenta o entrar" → pantalla correo → pantalla código (reenviar con espera); con sesión → correo, "Cerrar sesión", "Eliminar mi cuenta" (confirmación escribiendo una palabra, explica que borra la cuenta y los datos del servidor y que los datos locales se conservan). Textos al ARB, tokens, responsivo.
- **Cerrar sesión:** cierra la sesión y **conserva los datos locales** (en la parte 1 no hay datos en servidor que bajar). La opción "borrar datos de este dispositivo" llega con la parte 2.
- `user_id` de filas locales **no se toca** en esta parte.

### 7.4 Configuración y documentación

- `env/example.json` con `SUPABASE_URL` y `SUPABASE_ANON_KEY` vacíos; `env/dev.json` local con los valores del proyecto (no versionado).
- `docs/SUPABASE_SETUP.md` (pasos manuales del usuario en el panel; *mi decisión*): proyecto, aplicar migraciones, configurar SMTP Gmail (cuenta dedicada + contraseña de aplicación con verificación en dos pasos, remitente, límites ~500/día), editar la plantilla "Magic Link" para que muestre `{{ .Token }}` (el código) en vez del enlace, verificar longitud del código = 6, URL permitidas, correr la prueba de aislamiento.
- ARCHITECTURE §5–6 y ROADMAP actualizados con las decisiones de este documento (Supabase confirmado, OTP por código, Gmail SMTP, eliminar cuenta, partición en 4 partes).

Orden: el usuario configura SMTP Gmail y la plantilla antes de las pruebas de aceptación en dispositivos.

## 8. Criterios de aceptación

- Prueba de aislamiento verde en el proyecto real (todas las tablas) y test de paridad verde.
- Security Advisor sin alertas.
- En Android, Windows y Web: pedir código, entrar, ver correo, cerrar sesión, volver a entrar, eliminar cuenta (la cuenta deja de existir en Auth).
- Sin claves en el entorno: la app arranca en Modo Solo Local sin sección Cuenta y todo lo existente funciona.
- Ningún secreto en el repo (`git grep` de `service_role`, contraseñas) ni en logs.
- `flutter analyze` 0, `flutter test` verde, builds apk/windows/web.

## 9. Lo que queda al constructor

Nombres de archivos de migración y su partición; mecánica exacta de la prueba SQL (claims JWT simulados vía `set_config` + `set local role`, o pgTAP si está disponible); formato del test de paridad; diseño visual de las pantallas dentro de los tokens; mensajes del ARB.
