# Fase 5 parte 2 — Leer notificaciones de Android: plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** En Android, Finan lee las notificaciones de las apps que el usuario elija y las manda a "Pendientes de revisión": borrador si el lector las entiende, «No la entendí» con su texto si parecen un movimiento y no se entienden.

**Architecture:** Un `NotificationListenerService` propio en Kotlin filtra por app, descarta OTP, enmascara números largos y guarda en una cola privada (archivo). Dart vacía la cola por el canal `finan/notifications` al iniciar y al volver a primer plano (`NotificationRunner`, mismo patrón que `RecurringRunner`), la pasa por `AlertReaders` y la guarda con `InboxRepository.addFromNotification`. Drift v8 → v9 amplía `pending_items`.

**Tech Stack:** Flutter 3.50, Dart ^3.14, Kotlin (sin dependencias nuevas), Drift (`make-migrations`), Riverpod 3 + `riverpod_generator`, freezed, `cryptography` (SHA-256), `go_router`, `gen-l10n`.

**Spec:** `docs/superpowers/specs/2026-12-21-phase5-part2-android-notifications-design.md`

## Global Constraints

- Sin paquetes nuevos (ni Dart ni Gradle). Kotlin solo con el SDK de Android y el embedding de Flutter.
- Dinero en `int` + `Money`; nada de `double`. Textos nuevos en `lib/l10n/app_es.arb`. Tokens de `lib/core/theme/`. Montos con `AmountText`.
- Nada de texto de notificaciones, montos, paquetes ni nombres de apps en `AppLogger` ni en `android.util.Log`.
- El texto de una notificación es no confiable: recorte a **2 000** caracteres, regex acotadas sin cuantificadores anidados.
- OTP: se descarta si contiene (sin tildes, sin importar mayúsculas, como palabra) `codigo|clave|otp|token|contrasena|pin|verificacion|code|passcode|password`.
- Enmascarado: toda secuencia de **8 o más** dígitos (con separadores sueltos de espacio, guion, punto o barra `[ \-./]`; las fechas como 17/12/2026 también se enmascaran, aceptado por el usuario 2026-12-21) se reemplaza por `••••` + últimos 4 dígitos.
- Pista de dinero (sin tildes, minúsculas): `$` o las palabras `rd|dop|usd|pesos?|dolares?|monto|consumo|compra|debito|credito|transferencia|deposito|retiro`.
- Cola nativa: máx. **200** entradas y **30 días**; se borran las más viejas.
- `schemaVersion` 8 → 9 con `dart run drift_dev make-migrations`. Nunca editar migraciones publicadas.
- Transacciones aprobadas: `origin = paste`, `externalRef = '<source>|<pendingId>'` (`notification|…` para notificaciones).
- La opción solo existe en Android (`!kIsWeb && defaultTargetPlatform == TargetPlatform.android`).
- Commits pequeños, Conventional Commits en inglés, sin `env/*.json`.
- Terminar con `dart run build_runner build`, `flutter analyze` (0 issues), `flutter test` en verde y los 3 builds (`flutter build apk --debug`, `flutter build windows --debug`, `flutter build web --no-web-resources-cdn`).

## Review Focus

1. Número de tarjeta con espacios o guiones (`4111 1111 1111 1111`, `4111-1111-…`) → enmascarado igual que uno corrido.
2. Android vuelve a publicar la misma notificación (misma clave, otro `postTime`, mismo texto) → un solo pendiente.
3. La app se cierra entre guardar en la base y `ack` → al reabrir no se duplica ni se pierde nada.
4. «No la entendí» descartado → el texto ya no está en la base (y no se ofrece deshacer que lo traería vacío).
5. Notificación con la palabra «PIN» en una compra declinada del Popular («No posee PIN asignado») → se descarta (aceptado: las declinadas no se registran).

Cada línea tiene su test en la tarea dueña (Tareas 2, 3 y 4).

---

### Task 1: Esquema v9, modelo y documentos

**Files:**
- Modify: `lib/core/db/tables.dart` (`PendingItems`)
- Modify: `lib/core/db/app_database.dart` (`schemaVersion`, `from8To9`)
- Generated: `drift_schemas/default/drift_schema_v9.json`, `lib/core/db/app_database.steps.dart`, `test/drift/default/generated/*`
- Modify: `lib/features/inbox/domain/pending_item.dart`
- Modify: `lib/features/inbox/data/drift_inbox_repository.dart` (`_toItem`)
- Modify: `docs/ROADMAP.md` (Fase 5), `docs/ARCHITECTURE.md` (§4 `pending_items`, §7 nuevo §7.x Notificaciones de Android)
- Test: `test/drift/default/migration_test.dart`, `test/features/inbox/data/drift_inbox_repository_test.dart`

**Interfaces:**
- Produces:
  - Columna `source` con `CHECK` `email|paste|csv|ai|notification`.
  - Columnas `rawText` (text nullable, `CHECK length <= 2000`) y `sourceLabel` (text nullable, `CHECK length <= 60`).
  - `enum PendingSource { email, paste, csv, ai, notification }`.
  - `PendingIssue.unreadable` (nuevo valor).
  - `PendingItem` gana `String? rawText` y `String? sourceLabel`. Con `rawText != null`, `issues == [PendingIssue.unreadable]` y `draft == null`.

- [ ] **Step 1: Tests que fallan.** En `migration_test.dart`, el bucle de versiones ya cubre `to 9`; añade `test('v8 to v9 keeps pending items and accepts notification source', …)`: crea v8 con un `pending_items` `paste`, migra, comprueba que la fila sigue igual con `raw_text`/`source_label` nulos e inserta una con `source = 'notification'` sin error. En el test del repositorio: `test('an item with raw text is unreadable', …)` inserta directo una fila `source: 'notification', payloadJson: '', rawText: 'x'` y espera `issues == [PendingIssue.unreadable]`, `rawText == 'x'`.
- [ ] **Step 2: Corre y confirma que fallan.** Run: `flutter test test/features/inbox/data/drift_inbox_repository_test.dart` → FAIL (columna/enum inexistente).
- [ ] **Step 3: Cambia la tabla, sube `schemaVersion` a 9 y genera.** Run: `dart run build_runner build` y `dart run drift_dev make-migrations`. Expected: `drift_schema_v9.json` y `from8To9` en los steps.
- [ ] **Step 4: Escribe `from8To9`.** `await m.alterTable(TableMigration(schema.pendingItems, newColumns: [schema.pendingItems.rawText, schema.pendingItems.sourceLabel]));` y vuelve a crear `idxPendingStatusCreated` e `idxPendingSourceRef` si la reconstrucción los quita (compruébalo en el test).
- [ ] **Step 5: Actualiza `PendingItem` y `_toItem`.** `_toItem` lee `rawText`/`sourceLabel`; si `rawText != null`, `draft: null` e `issues: const [PendingIssue.unreadable]` sin llamar a `issuesOf`.
- [ ] **Step 6: Documentos.** ROADMAP Fase 5: tarea nueva "Notificaciones de Android (incluye SMS sin `READ_SMS`), opcional y apagada por defecto" y orden de partes 2 = notificaciones, 3 = Gmail, 4 = IA. ARCHITECTURE §4: `source` con `notification`, `raw_text`, `source_label`, v9. §7: sección de notificaciones (servicio, cola, canal, filtros, privacidad) resumiendo el spec.
- [ ] **Step 7: Corre los tests.** Run: `flutter test test/drift test/features/inbox` → PASS.
- [ ] **Step 8: Commit.** `feat(db): schema v9 widens pending items for notifications` (incluye docs: `docs: add Android notifications to Phase 5`, en commit aparte).

### Task 2: Filtro de texto en Dart

**Files:**
- Create: `lib/features/inbox/domain/notification_text_filter.dart`
- Create: `test/features/inbox/fixtures/notification_filter_cases.json`
- Test: `test/features/inbox/domain/notification_text_filter_test.dart`

**Interfaces:**
- Produces:
```dart
abstract final class NotificationTextFilter {
  static const maxChars = 2000;
  static bool looksLikeVerificationCode(String text);
  static String maskLongNumbers(String text);
  /// Cut to [maxChars], then mask.
  static String prepare(String text);
  static bool hasMoneyHint(String text);
}
```
- El JSON es la fuente común de casos para Dart y Kotlin: lista de `{ "text", "otp": bool, "masked": string, "moneyHint": bool }`.

- [ ] **Step 1: Casos y test que fallan.** El JSON incluye al menos: `"Tu código es 482913"` (otp), `"Clave de acceso: 1234"` (otp), `"No posee PIN asignado"` (otp), `"Consumo RD$649.98 tarjeta 4111111111111111"` → masked `"Consumo RD$649.98 tarjeta ••••1111"`, `"4111 1111 1111 1111"` → `"••••1111"`, `"4111-1111-1111-1111"` → `"••••1111"`, `"Cuenta 1234567"` (7 dígitos, sin cambio), `"Fecha 17/12/2026"` (sin cambio), `"Hola, ¿vienes mañana?"` (sin pista), `"Depósito recibido"` (pista), `"USD 20.00"` (pista), `"Pagaste $15"` (pista). El test carga el JSON (`File('test/features/inbox/fixtures/notification_filter_cases.json')`) y comprueba las tres funciones por caso, más `prepare('a' * 2500).length == 2000`.
- [ ] **Step 2: Corre y confirma que falla.** Run: `flutter test test/features/inbox/domain/notification_text_filter_test.dart` → FAIL.
- [ ] **Step 3: Implementa.** Quitar tildes con una tabla fija `áéíóúüñ → aeiouun` antes de buscar palabras. Enmascarado con `RegExp(r'\d(?:[ \-]?\d){7,40}')`: conserva los últimos 4 dígitos del tramo.
- [ ] **Step 4: Corre.** → PASS.
- [ ] **Step 5: Commit.** `feat(inbox): notification text filter`

### Task 3: El repositorio acepta notificaciones

**Files:**
- Create: `lib/features/inbox/domain/captured_notification.dart`
- Modify: `lib/features/inbox/domain/inbox_repository.dart`
- Modify: `lib/features/inbox/domain/draft_builder.dart` (`toTransactionDraft`)
- Modify: `lib/features/inbox/data/drift_inbox_repository.dart`
- Test: `test/features/inbox/data/drift_inbox_repository_test.dart`, `test/features/inbox/domain/draft_builder_test.dart`

**Interfaces:**
- Consumes: Task 1 (columnas, `PendingIssue.unreadable`), Task 2 (`NotificationTextFilter`).
- Produces:
```dart
final class CapturedNotification {
  const CapturedNotification({required this.id, required this.packageName,
    required this.appLabel, required this.postedAtMs, required this.notificationKey,
    required this.text});
  final String id; final String packageName; final String appLabel;
  final int postedAtMs; final String notificationKey; final String text;
  static CapturedNotification? fromMap(Map<Object?, Object?> map); // null si falta o sobra tipo
}

sealed class NotificationOutcome { const NotificationOutcome(); }
final class NotificationAdded extends NotificationOutcome { const NotificationAdded(this.id); final String id; }
final class NotificationUnreadable extends NotificationOutcome { const NotificationUnreadable(this.id); final String id; }
final class NotificationIgnored extends NotificationOutcome { const NotificationIgnored(); }
final class NotificationAlreadySeen extends NotificationOutcome { const NotificationAlreadySeen(); }

// InboxRepository
Future<Result<NotificationOutcome>> addFromNotification(CapturedNotification n);

// DraftBuilder
static TransactionDraft toTransactionDraft(PendingDraft draft,
    {required String pendingId, PendingSource source = PendingSource.paste});
// externalRef: '${source.name}|$pendingId', origin: paste
```

- [ ] **Step 1: Tests que fallan** (en el test del repositorio, con fixtures del Popular ya existentes como texto):
  - `test('a readable notification becomes a draft with notification source and no transaction', …)`: `source == PendingSource.notification`, `rawText == null`, sin transacciones.
  - `test('no date in the text uses the notification date', …)`: texto `"Consumo RD$100.00 terminada en 0423"` con `postedAtMs` del 2026-12-19 local → `draft.occurredOn == '2026-12-19'`.
  - `test('unreadable text with a money hint is kept with its text', …)`: `"Consumo aprobado por 649.98 en HELADOS"` → `NotificationUnreadable`, `rawText` igual al texto preparado, `sourceLabel == 'Popular'`.
  - `test('text without a money hint is ignored', …)` → `NotificationIgnored`, sin filas.
  - `test('a verification code is ignored even if it reaches Dart', …)` → `NotificationIgnored`.
  - `test('the same notification twice is already seen', …)` → segunda vez `NotificationAlreadySeen`.
  - `test('a repost with another post time and the same text adds nothing', …)` (Review Focus 2).
  - `test('long numbers are masked before storing', …)`: `rawText` no contiene `4111111111111111`.
  - `test('approving an unreadable item needs the form and clears its text', …)`: `approve(id)` sin `edited` → `Err(ValidationFailure)`; con `edited` → `Ok`, `rawText == null`, transacción con `externalRef == 'notification|<id>'`.
  - `test('approving a readable notification uses a notification external ref', …)`.
  - `test('rejecting an unreadable item clears its text', …)` (Review Focus 4).
  - En `draft_builder_test.dart`: `toTransactionDraft(..., source: PendingSource.notification).externalRef == 'notification|p1'`.
- [ ] **Step 2: Corre y confirma que fallan.** → FAIL.
- [ ] **Step 3: Implementa `addFromNotification`.** Orden: `message_id_hash = sha256('$packageName|$notificationKey|$postedAtMs')`; si existe en `processed_messages` → `AlreadySeen`. `text = NotificationTextFilter.prepare(n.text)`; si `looksLikeVerificationCode` → registrar hash e `Ignored`. Leer con `AlertReaders.read`; con alerta → mismo camino que `addFromPaste` (refactoriza la parte común a un `_insertDraft(alert, text, source, todayIso, createdAtMs, sourceLabel)`), con `todayIso = LocalDates.format(DateTime.fromMillisecondsSinceEpoch(postedAtMs))` y `createdAt = postedAtMs`. Sin alerta y `hasMoneyHint` → fila con `payloadJson: ''`, `confidenceBp: 0`, `dedupeHash: refHash`, `sourceRefHash: refHash`, `rawText`, `sourceLabel: appLabel` cortado a 60. Sin pista → `Ignored`. El insert del pendiente y el de `processed_messages` van en la misma transacción SQL. Un `source_ref_hash` ya pendiente → registrar hash y `AlreadySeen`.
- [ ] **Step 4: Ajusta `approve` y `reject`.** `approve`: si `row.rawText != null` exige `edited` (si no, `ValidationFailure({'pending': 'Llena este movimiento antes de aprobarlo'})`); el `externalRef` sale de `row.source`; al aprobar y al rechazar se escribe `rawText: const Value(null)`.
- [ ] **Step 5: Corre.** Run: `flutter test test/features/inbox` → PASS.
- [ ] **Step 6: Commit.** `feat(inbox): add pending items from captured notifications`

### Task 4: Canal Dart, ingestor y runner

**Files:**
- Create: `lib/features/inbox/data/notification_capture_channel.dart`
- Create: `lib/features/inbox/domain/notification_ingestor.dart`
- Create: `lib/features/inbox/presentation/notification_runner.dart`
- Modify: `lib/features/inbox/providers.dart`, `lib/app/app.dart`
- Test: `test/features/inbox/domain/notification_ingestor_test.dart`

**Interfaces:**
- Consumes: Task 3 (`CapturedNotification`, `addFromNotification`).
- Produces:
```dart
final class LaunchableApp { const LaunchableApp({required this.packageName, required this.label, this.iconPng}); final String packageName; final String label; final Uint8List? iconPng; }
final class CaptureStatus { const CaptureStatus({required this.accessGranted, required this.enabled, required this.packages}); final bool accessGranted; final bool enabled; final Set<String> packages; }

abstract interface class NotificationCapture {
  bool get supported;                       // solo Android
  Future<CaptureStatus> status();
  Future<void> openAccessSettings();
  Future<List<LaunchableApp>> listLaunchableApps();
  Future<void> setConfig({required bool enabled, required Set<String> packages});
  Future<List<CapturedNotification>> drain();
  Future<void> ack(List<String> ids);
  Future<void> clear();
}
class MethodChannelNotificationCapture implements NotificationCapture // canal 'finan/notifications'

class NotificationIngestor {
  NotificationIngestor(this._capture, this._inbox);
  /// Number of entries stored or skipped; acks only what the inbox accepted.
  Future<int> run();
}

@Riverpod(keepAlive: true) NotificationCapture notificationCapture(Ref ref);
@riverpod NotificationIngestor notificationIngestor(Ref ref);
```
- Nombres de métodos del canal (Task 5 los implementa igual): `status`, `openAccessSettings`, `listLaunchableApps`, `setConfig` (`{enabled: bool, packages: List<String>}`), `drain`, `ack` (`List<String>`), `clear`. `status` devuelve `{accessGranted, enabled, packages}`; `drain` devuelve una lista de mapas con las claves de `CapturedNotification` (`id, packageName, appLabel, postedAtMs, notificationKey, text`).

- [ ] **Step 1: Tests que fallan** con un `FakeNotificationCapture` y un `InboxRepository` real sobre `NativeDatabase.memory()`:
  - `test('drains, stores and acks every entry', …)`.
  - `test('an entry the inbox fails on is not acked', …)`: repositorio que devuelve `Err` → ese id no está en `ack`.
  - `test('running twice after a crash before ack adds nothing new', …)`: `drain` devuelve lo mismo dos veces y el primer `ack` lanza → un solo pendiente (Review Focus 3).
  - `test('unsupported platform does nothing', …)`: `supported == false` → `run() == 0` sin llamar a `drain`.
  - `test('a malformed map is acked and skipped', …)`: `fromMap` → null.
- [ ] **Step 2: Corre y confirma que fallan.** → FAIL.
- [ ] **Step 3: Implementa** el canal (cada llamada en `try/on Object`, `AppLogger.warning` sin datos, valores por defecto seguros), el ingestor y `NotificationRunner` (copia la estructura de `RecurringRunner`: al primer frame y en `resumed`, sin esperar sync; corre bajo `AppLockGate` como el resto, porque solo escribe en la base local). Móntalo en `app.dart` dentro de `RecurringRunner`.
- [ ] **Step 4: Corre.** → PASS.
- [ ] **Step 5: Commit.** `feat(inbox): drain captured notifications into the inbox`

### Task 5: Servicio nativo en Kotlin

**Files (en `android/app/src/main/kotlin/com/finanapp/finan_app/`):**
- Create: `NotificationFilter.kt` (objeto Kotlin puro, sin APIs de Android)
- Create: `NotificationQueue.kt` (archivo `filesDir/notification_queue.jsonl`)
- Create: `NotificationCaptureService.kt` (`NotificationListenerService`)
- Create: `NotificationsChannel.kt` (`MethodChannel` `finan/notifications`)
- Modify: `MainActivity.kt` (crear y liberar `NotificationsChannel`, como `ApkInstaller`)
- Modify: `android/app/src/main/AndroidManifest.xml`

**Interfaces:**
- Consumes: nombres de métodos y claves del canal (Task 4); reglas de Global Constraints.
- Produces: comportamiento del canal idéntico a lo descrito en Task 4.

- [ ] **Step 1: `NotificationFilter`.** `fun isVerificationCode(text: String): Boolean`, `fun mask(text: String): String`, `fun prepare(text: String): String` con **exactamente** las mismas listas de palabras, regex (`\d(?:[ \-]?\d){7,40}`), tabla de tildes y tope 2 000 que `NotificationTextFilter`. Comentario arriba: "Mirror of lib/features/inbox/domain/notification_text_filter.dart; cases in test/features/inbox/fixtures/notification_filter_cases.json".
- [ ] **Step 2: `NotificationQueue`.** `append(entry)`, `read(): List<Entry>`, `remove(ids)`, `clear()`. Escritura atómica (escribir `*.tmp` y `renameTo`), métodos `@Synchronized`. Al `append`, borrar entradas con más de 30 días y dejar como máximo 200 (las más nuevas). Ids con `UUID.randomUUID()`.
- [ ] **Step 3: `NotificationCaptureService`.** `onNotificationPosted(sbn)`: retorna si `enabled` es falso o `sbn.packageName` no está en la lista (`SharedPreferences` `finan_notifications`: `enabled`, `packages`), si es de `packageName` propio, si `notification.flags` tiene `FLAG_ONGOING_EVENT` o `FLAG_GROUP_SUMMARY`. Texto = `EXTRA_TITLE`, `EXTRA_TEXT`, `EXTRA_BIG_TEXT` unidos con `\n` (sin repetir si `bigText` contiene a `text`). Si `isVerificationCode` → retorna. Guarda `prepare(texto)`, `packageName`, etiqueta de `packageManager.getApplicationLabel`, `sbn.postTime`, `sbn.key`. Sin `Log` con contenido.
- [ ] **Step 4: `NotificationsChannel`.** `status` (acceso con `NotificationManagerCompat.getEnabledListenerPackages(context).contains(packageName)` — si `androidx.core` no está ya en el classpath de la app, usar `Settings.Secure.getString(contentResolver, "enabled_notification_listeners")` y buscar el componente), `openAccessSettings` (`Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS` con `FLAG_ACTIVITY_NEW_TASK`), `listLaunchableApps` (intent `MAIN`/`LAUNCHER`, ordenadas por etiqueta, ícono a PNG 96×96, en un hilo de fondo y respuesta en el hilo principal), `setConfig` (`commit()`, y si `enabled == false` vacía la cola), `drain`, `ack`, `clear`.
- [ ] **Step 5: Manifest.** `<service android:name=".NotificationCaptureService" android:exported="true" android:label="Finan" android:permission="android.permission.BIND_NOTIFICATION_LISTENER_SERVICE"><intent-filter><action android:name="android.service.notification.NotificationListenerService"/></intent-filter></service>` y en `<queries>` un `<intent>` con `MAIN` + categoría `LAUNCHER`.
- [ ] **Step 6: Compila.** Run: `flutter build apk --debug` → `✓ Built build/app/outputs/flutter-apk/app-debug.apk`.
- [ ] **Step 7: Revisa a mano la paridad** de `NotificationFilter` con los casos del JSON (lectura línea por línea; no hay tests JVM porque añadir JUnit es una dependencia nueva sin aprobar). Anótalo en el ledger.
- [ ] **Step 8: Commit.** `feat(android): capture notifications from chosen apps`

### Task 6: Pantallas

**Files:**
- Create: `lib/features/inbox/presentation/notification_settings_page.dart`
- Modify: `lib/app/router.dart` (`Routes.inboxNotifications = '/more/inbox/notifications'`, bajo la rama `inbox`)
- Modify: `lib/features/inbox/presentation/inbox_page.dart` (acción "Leer notificaciones" solo si `notificationCapture.supported`)
- Modify: `lib/features/inbox/presentation/pending_item_tile.dart` (variante «No la entendí»)
- Modify: `lib/features/inbox/presentation/pending_edit_page.dart` (prefill para ilegibles)
- Modify: `lib/features/transactions/presentation/transaction_form_page.dart` (parámetro opcional `Widget? header`, se pinta arriba de los campos)
- Modify: `lib/l10n/app_es.arb` (claves `inboxNotif*`)
- Test: `test/features/inbox/presentation/notification_settings_page_test.dart`, `test/features/inbox/presentation/inbox_page_test.dart`

**Interfaces:**
- Consumes: Task 4 (`notificationCaptureProvider`, `CaptureStatus`, `LaunchableApp`), Task 1 (`PendingItem.rawText`, `sourceLabel`, `PendingIssue.unreadable`).

- [ ] **Step 1: Tests de widgets que fallan** (con `FakeNotificationCapture` sobrescrito en el provider):
  - `testWidgets('settings without access shows the give access button', …)`.
  - `testWidgets('with access, ticking an app saves the config', …)`: marca "Popular" → `setConfig(enabled: true, packages: {'com.example.popular'})`.
  - `testWidgets('turning it off clears the queue and offers Android settings', …)`.
  - `testWidgets('the inbox hides the notifications entry when unsupported', …)`.
  - `testWidgets('an unreadable item shows its text, fill by hand and discard, and no undo', …)` (Review Focus 4).
  - `testWidgets('privacy mode hides the unreadable text', …)`.
  - `testWidgets('fill by hand opens the form with the notification date and the text on top', …)`.
- [ ] **Step 2: Corre y confirma que fallan.** → FAIL.
- [ ] **Step 3: Implementa.** Pantalla de ajustes según el esquema del spec (interruptor, estado del acceso, lista con buscador, botón "Abrir ajustes de Android"); refresca `status()` al volver a primer plano (`AppLifecycleListener`). Tarjeta ilegible: ícono de duda, "No la entendí · <sourceLabel>", fecha/hora de `createdAt`, texto en 3 líneas como máximo con elipsis, oculto con el modo privacidad igual que `AmountText`; botones "Llenar a mano" y "Descartar" sin deshacer. `PendingEditPage` con `draft == null && rawText != null`: prefill `TransactionDraft(kind: expense, accountId: <primera cuenta activa>, amountMinor: 0, occurredAt: <fecha local de createdAt a las 12:00>, description: '', origin: paste, externalRef: 'notification|<id>')` y `header` con el texto. Todos los textos al ARB.
- [ ] **Step 4: Corre.** Run: `flutter test test/features/inbox test/features/transactions` → PASS.
- [ ] **Step 5: Commit.** `feat(inbox): notification settings and unreadable items`

### Task 7: Verificación final

- [ ] **Step 1:** `dart run build_runner build` → sin errores.
- [ ] **Step 2:** `flutter analyze` → `No issues found!`
- [ ] **Step 3:** `flutter test` → todos en verde; anota el total.
- [ ] **Step 4:** `flutter build apk --debug`, `flutter build windows --debug`, `flutter build web --no-web-resources-cdn` → los tres compilan.
- [ ] **Step 5: Prueba manual (la hace el usuario en su teléfono):** instalar el APK, Más > Pendientes > Leer notificaciones, dar acceso, marcar "Popular", hacer una compra, abrir Finan y ver el pendiente (borrador o «No la entendí»). Si sale «No la entendí», pasar ese texto anonimizado para escribir el lector del Popular en una parte posterior.
- [ ] **Step 6:** Actualizar la memoria del proyecto con el resultado.
