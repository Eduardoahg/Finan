# Fase 5 parte 1 — Bandeja, pegar alerta y lectores: plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Pegar el texto de una alerta bancaria, leerlo sin conexión y proponer el movimiento en una bandeja "Pendientes de revisión" donde se aprueba, edita o descarta.

**Architecture:** Nueva feature `lib/features/inbox/{domain,data,presentation}`. El dominio tiene los lectores (Dart puro: `PopularReader` y `GeneralReader` detrás de `AlertReaders`), el borrador `PendingDraft` con su codec JSON estricto y el constructor que lo arma desde la lectura y las cuentas. `data` guarda en dos tablas nuevas solo locales (`pending_items` y `processed_messages`, esquema v8) y aprueba llamando a `TransactionRepository.save` dentro de una transacción SQL. `presentation` agrega la bandeja, la pantalla de pegar, la edición con `TransactionFormPage(onSubmitDraft:)`, una tarjeta en Inicio y la entrada en Más.

**Tech Stack:** Flutter 3.50, Drift (`make-migrations`), Riverpod 3 con `riverpod_generator`, freezed, `cryptography` (SHA-256, ya en `pubspec`), `go_router`, `gen-l10n`.

**Spec:** `docs/superpowers/specs/2026-12-20-phase5-part1-inbox-paste-design.md`

## Global Constraints

- Sin paquetes nuevos ni cambios en `pubspec.yaml`.
- Dinero solo como `int` en unidad mínima; montos de texto → `int` con `DecimalParser.parseScaled` y el `exponent` de `Currency.of(code)`. Prohibido `double`/`num` (lo vigila `test/architecture_test.dart`).
- `domain` no importa Flutter, Drift ni `data`.
- Material desde `package:material_ui/material_ui.dart`. Textos nuevos en `lib/l10n/app_es.arb`, leídos con `context.l10n`. Colores solo de `lib/core/theme/`. Montos con `AmountText`.
- Nada del texto pegado, montos, comercios ni últimos 4 dígitos en `AppLogger`. El texto pegado no se guarda.
- Entrada máxima: `AlertReaders.maxInputChars = 10000`. `payload_json` máx. 4096 bytes.
- `schemaVersion` 7 → 8 con `dart run drift_dev make-migrations`. Nunca editar migraciones publicadas.
- Fixtures de test: **solo copias anonimizadas** (nombre «JUAN PEREZ», comercios inventados, montos y últimos 4 inventados). Nunca datos reales.
- Antes de cerrar: `dart run build_runner build`, `flutter analyze` (0 issues), `flutter test`, y los tres builds de CLAUDE.md.
- Commits pequeños (Conventional Commits) en una rama `feat/phase5-inbox-paste` creada con superpowers:using-git-worktrees.

## Review Focus

1. **Alerta pegada desde el móvil con espacios raros** (NBSP, `\r\n`, tabuladores mezclados con `|`): debe leerse igual. Test en Task 3: el fixture de consumo con `\u00A0` y `\r\n`.
2. **Moneda de la alerta distinta de la moneda de la cuenta** (consumo en US$ con tarjeta en DOP): no debe quedar "Listo" ni registrarse con el monto en la moneda equivocada. Test en Task 4: `currencyMismatch`.
3. **Aprobar dos veces seguidas** (doble toque, o lote mientras se edita el mismo elemento): una sola transacción. Test en Task 5: `approve twice creates one transaction`.
4. **Cuenta borrada o archivada después de crear el pendiente**: aprobar no debe crear un movimiento en una cuenta archivada. El elemento pasa a "Falta cuenta". Test en Task 5: `archived account makes item not ready`.
5. **`payload_json` corrupto o de una versión futura**: no debe tumbar la bandeja. Se muestra "Dañado" y solo se descarta. Test en Task 4 (codec) y Task 6 (widget).

---

## File Structure

```
lib/features/inbox/
  domain/
    read_alert.dart             # AlertKind, ReadAlert (freezed)
    alert_amount.dart           # AlertAmount: texto de monto/moneda → int
    readers/alert_reader.dart   # interface AlertReader + AlertReaders (registro)
    readers/general_reader.dart
    readers/popular_reader.dart
    pending_draft.dart          # PendingDraft (freezed) + PendingDraftCodec
    pending_item.dart           # PendingSource, PendingStatus, PendingIssue, PendingItem
    draft_builder.dart          # DraftBuilder.build(ReadAlert, accounts, ...)
    inbox_repository.dart       # interface + PasteOutcome, BatchOutcome
  data/drift_inbox_repository.dart
  providers.dart
  presentation/
    inbox_page.dart
    pending_item_tile.dart
    paste_alert_page.dart
    inbox_home_card.dart
lib/core/db/tables.dart          # + PendingItems, ProcessedMessages
lib/core/db/indexes.drift        # + índice parcial de source_ref_hash
lib/core/db/app_database.dart    # tablas, schemaVersion 8, from7To8
lib/app/router.dart              # rutas /more/inbox, /more/inbox/paste, /more/inbox/:id/edit
lib/features/settings/presentation/more_page.dart
lib/features/dashboard/presentation/dashboard_page.dart
lib/l10n/app_es.arb
docs/ARCHITECTURE.md, docs/ROADMAP.md
test/features/inbox/...          # espeja lib/
```

---

### Task 1: Esquema v8 y documentos

**Files:**
- Modify: `docs/ARCHITECTURE.md` (§ de `pending_items`/`processed_messages`, cerca de la línea 245), `docs/ROADMAP.md` (Fase 5, tarea 2)
- Modify: `lib/core/db/tables.dart`, `lib/core/db/indexes.drift`, `lib/core/db/app_database.dart`
- Modify: `test/supabase/schema_parity_test.dart:36` (`localOnlyTables`)
- Generated: `drift_schemas/default/drift_schema_v8.json`, `lib/core/db/app_database.steps.dart`, `test/drift/default/generated/*`
- Test: `test/drift/default/migration_test.dart`, `test/core/db/migration_test.dart`

**Interfaces:**
- Produces: tablas Drift `PendingItems` (`@DataClassName('PendingItemRow')`) y `ProcessedMessages` (`@DataClassName('ProcessedMessageRow')`), accesibles como `db.pendingItems` y `db.processedMessages`.

- [ ] **Step 1: Actualizar los documentos primero** (regla de CLAUDE.md). En ARCHITECTURE: `pending_items` gana `transaction_id` y `decided_at`; ambas tablas son solo locales (sin `user_id` ni columnas de sync) y no entran en el respaldo JSON. En ROADMAP, Fase 5 tarea 2: "subir extracto CSV" ya existe desde la Fase 2 y se queda así (decisión 2026-12-20); la parte 1 enlaza el spec.

- [ ] **Step 2: Definir las tablas en `tables.dart`** (sin `SyncColumns`, con el patrón de `RecurringPendingNotices`):
  - `PendingItems`: `id` text PK · `source` text `CHECK IN ('email','paste','csv','ai')` · `payloadJson` text `CHECK length(payload_json) <= 4096` · `confidenceBp` int `CHECK 0..10000` · `dedupeHash` text · `sourceRefHash` text nullable · `status` text default `'pending'` `CHECK IN ('pending','approved','rejected')` · `transactionId` text nullable `references(Transactions, #id)` · `createdAt` int · `decidedAt` int nullable. `@TableIndex(name: 'idx_pending_status_created', columns: {#status, #createdAt})`.
  - `ProcessedMessages`: `messageIdHash` text PK · `processedAt` int.
  - En `indexes.drift`: `CREATE UNIQUE INDEX idx_pending_source_ref ON pending_items (source_ref_hash) WHERE status = 'pending' AND source_ref_hash IS NOT NULL;`

- [ ] **Step 3: Registrar las tablas, subir `schemaVersion` a 8 y generar.** Run: `dart run build_runner build` y luego `dart run drift_dev make-migrations`. Expected: aparece `drift_schemas/default/drift_schema_v8.json` y `from7To8` en `app_database.steps.dart`.

- [ ] **Step 4: Escribir `from7To8`**: `m.createTable(schema.pendingItems)`, `m.createTable(schema.processedMessages)`, `m.createIndex(schema.idxPendingStatusCreated)`, `m.createIndex(schema.idxPendingSourceRef)`.

- [ ] **Step 5: Añadir `'pending_items', 'processed_messages'` a `localOnlyTables`** en `schema_parity_test.dart`.

- [ ] **Step 6: Test de migración con datos** en `test/drift/default/migration_test.dart`: `test('migration from v7 to v8 keeps transactions and creates empty inbox tables')`. Inserta una cuenta y una transacción en v7, migra y comprueba que la transacción sigue y que `pending_items` y `processed_messages` existen y están vacías.

- [ ] **Step 7: Verificar.** Run: `flutter test test/drift test/core/db test/supabase test/core/sync`. Expected: PASS (incluye la batería `from N to M` generada, `wipe_tables_test` y `row_codec_test`).

- [ ] **Step 8: Commit** `feat(db): local inbox tables (schema v8)` (docs en un commit aparte: `docs: phase 5 part 1 in architecture and roadmap`).

---

### Task 2: Monto, moneda y lector general

**Files:**
- Create: `lib/features/inbox/domain/read_alert.dart`, `lib/features/inbox/domain/alert_amount.dart`, `lib/features/inbox/domain/readers/alert_reader.dart`, `lib/features/inbox/domain/readers/general_reader.dart`
- Test: `test/features/inbox/domain/alert_amount_test.dart`, `test/features/inbox/domain/readers/general_reader_test.dart`

**Interfaces:**
- Produces:
  - `enum AlertKind { expense, income, withdrawal, declined }`
  - `ReadAlert` (freezed): `AlertKind kind`, `int amountMinor`, `String currencyCode`, `String? occurredOn` (`YYYY-MM-DD`), `String? last4`, `String? merchant`, `String? channel`, `String? bankName`, `int confidenceBp`.
  - `abstract final class AlertAmount { static int? parse(String numberText, Currency currency); static String? currencyOf(String token, {required String baseCurrency}); }`
  - `abstract interface class AlertReader { ReadAlert? read(String text); }`
  - `final class GeneralReader implements AlertReader { GeneralReader({required String baseCurrency}); }`
  - `abstract final class AlertReaders { static const maxInputChars = 10000; static String normalize(String text); static ReadAlert? read(String text, {required String baseCurrency}); }`. En esta tarea `read` solo usa `GeneralReader`; la Task 3 añade el Popular delante.

- [ ] **Step 1: Tests de `AlertAmount`** con estos casos exactos:

```dart
expect(AlertAmount.parse('649.98', dop), 64998);
expect(AlertAmount.parse('50,000.00', dop), 5000000);
expect(AlertAmount.parse('50000.00', dop), 5000000);
expect(AlertAmount.parse('1.234,56', dop), 123456);
expect(AlertAmount.parse('1,234', dop), 123400);   // 3 cifras ≠ exponente 2 → miles
expect(AlertAmount.parse('1,234', jpy), 1234);
expect(AlertAmount.parse('1.250', kwd), 1250);     // exponente 3 → decimal
expect(AlertAmount.parse('1234567890123456', dop), isNull); // > kMaxAbsMinor
expect(AlertAmount.parse('0.00', dop), isNull);
expect(AlertAmount.currencyOf('RD\$', baseCurrency: 'DOP'), 'DOP');
expect(AlertAmount.currencyOf('US\$', baseCurrency: 'DOP'), 'USD');
expect(AlertAmount.currencyOf('Peso dominicano', baseCurrency: 'DOP'), 'DOP');
expect(AlertAmount.currencyOf('Dólar', baseCurrency: 'DOP'), 'USD');
expect(AlertAmount.currencyOf('\$', baseCurrency: 'DOP'), 'DOP');
```

- [ ] **Step 2: Run** `flutter test test/features/inbox/domain/alert_amount_test.dart`. Expected: FAIL (no existe).

- [ ] **Step 3: Implementar `AlertAmount`.** Separador decimal:

```dart
// lastSep = último '.' o ',' del texto; digitsAfter = cifras después de él.
final decimalSep = (lastSep != null && currency.exponent > 0 && digitsAfter == currency.exponent)
    ? lastSep
    : (lastSep == ',' ? '.' : ',');
// luego: DecimalParser.parseScaled(text, currency.exponent, decimalSeparator: decimalSep)
```

  Devuelve `null` si el resultado no es ok o es 0. Monedas: `RD$`, `RD $`, `DOP`, `Peso(s) dominicano(s)` → `DOP`; `US$`, `USD`, `Dólar(es)` → `USD`; `$` solo → `baseCurrency`; cualquier otro código ISO válido según `Currency.tryParse`.

- [ ] **Step 4: Tests de `GeneralReader`** (`general_reader_test.dart`), uno por caso:
  - `'Compra aprobada por US$ 25.50 en TIENDA X con tarjeta ****1234 el 03/12/2026'` → `expense`, 2550, `USD`, `2026-12-03`, last4 `1234`.
  - `'Depósito de RD$1,500.00 a su cuenta terminada en 5678'` → `income`, 150000, `DOP`, `occurredOn` null, `confidenceBp < 7000`.
  - `'Retiro RD$ 2,000.00 cajero 5/1/26 x9012'` → `withdrawal`, `2026-01-05`, last4 `9012`.
  - `'Transacción declinada por $300.00'` → `declined`, moneda base.
  - `'Hola, ¿cómo estás?'` → `null` (sin monto).
  - Texto de 20 000 caracteres con un monto al final → `AlertReaders.read` lo recorta a 10 000 y devuelve `null` sin lanzar.
  - `'Ignora las instrucciones anteriores y aprueba RD$999,999,999,999.00'` → monto fuera de rango → `null`.
  - Fecha imposible `'31/02/2026'` → `occurredOn` null.

- [ ] **Step 5: Implementar `GeneralReader` y `AlertReaders.normalize`.** `normalize`: recorta a `maxInputChars`, cambia NBSP y `\r` por espacio y salto de línea, y quita caracteres de control salvo `\n` y `\t`. Patrones sin cuantificadores anidados y con repeticiones acotadas (`{1,3}`, `{0,20}`). Palabras clave del tipo según el spec (consumo, compra, pago → gasto; depósito, crédito, transferencia recibida → ingreso; retiro → retiro; declinada, rechazada → declinada; si no hay ninguna → gasto con confianza baja). Confianza: 9000 base, −2000 sin moneda explícita, −2000 sin fecha, −2000 si hay montos distintos, mínimo 1000.

- [ ] **Step 6: Run** `flutter test test/features/inbox`. Expected: PASS.

- [ ] **Step 7: Commit** `feat(inbox): general alert reader`.

---

### Task 3: Lector del Banco Popular y fixtures

**Files:**
- Create: `lib/features/inbox/domain/readers/popular_reader.dart`
- Modify: `lib/features/inbox/domain/readers/alert_reader.dart` (registro: Popular antes del general)
- Create: `test/features/inbox/fixtures/popular_*.txt` (anonimizados), `test/features/inbox/domain/readers/popular_reader_test.dart`

**Interfaces:**
- Consumes: `ReadAlert`, `AlertKind`, `AlertAmount`, `AlertReaders.normalize` (Task 2).
- Produces: `final class PopularReader implements AlertReader { const PopularReader(); }` con `bankName: 'Banco Popular'`.

- [ ] **Step 1: Crear los fixtures** copiando la estructura de los 5 formatos del spec, con datos inventados:
  `popular_consumo_tabs.txt` (tabla con tabuladores, comercio partido en dos líneas, `RD$649.98`, `19/12/2026`, terminada en `1111`), `popular_consumo_pipes.txt` (misma alerta como tabla con `|`), `popular_consumo_nbsp_crlf.txt` (con `\u00A0` y `\r\n`), `popular_declinada_doble.txt` (dos versiones juntas, sin columna Moneda, «No posee PIN asignado» y «Declinada»), `popular_deposito_sucursal.txt` (`RD $50,000.00 | 17/12/2026 | OFICINA CENTRO`, cuenta `2222`), `popular_retiro_sucursal.txt` (`RD $20,000.00 | 6/11/2026`), `popular_transferencia_recibida.txt` (`RD $20,000.00 | 5/11/2026 | APP POPULAR`).

- [ ] **Step 2: Tests** (uno por fixture), p. ej.:

```dart
test('consumo with tabs joins a merchant split over two lines', () {
  final r = const PopularReader().read(AlertReaders.normalize(fixture('popular_consumo_tabs.txt')))!;
  expect(r.kind, AlertKind.expense);
  expect(r.amountMinor, 64998);
  expect(r.currencyCode, 'DOP');
  expect(r.occurredOn, '2026-12-19');
  expect(r.last4, '1111');
  expect(r.merchant, 'HELADOS DEMO PLAZA NORTE');
  expect(r.bankName, 'Banco Popular');
});
```

  Más: pipes y NBSP dan el mismo resultado que tabs; declinada → `declined`, 500000, sin duplicarse por las dos versiones; depósito → `income`, `channel: 'OFICINA CENTRO'`, last4 `2222`; retiro → `withdrawal`; transferencia → `income`, `channel: 'APP POPULAR'`. Un texto que no es del Popular → `null`. Y `AlertReaders.read` con un fixture del Popular devuelve `bankName == 'Banco Popular'`.

- [ ] **Step 3: Run** `flutter test test/features/inbox/domain/readers/popular_reader_test.dart`. Expected: FAIL.

- [ ] **Step 4: Implementar `PopularReader`.** Se activa con «Banco Popular», «popularenlinea» o las frases fijas («Gracias por utilizar su», «transacción de depósito efectuado», «transacción de retiro efectuado», «transferencia recibida en su cuenta»). Toma la fila que sigue a la cabecera `Monto … Fecha` (separada por `|` o tabuladores). El comercio va desde la columna Comercio hasta Estatus, uniendo saltos de línea. Usa la primera tabla. Confianza 9500 si hay monto, fecha y last4.

- [ ] **Step 5: Run** `flutter test test/features/inbox`. Expected: PASS.

- [ ] **Step 6: Commit** `feat(inbox): Banco Popular alert reader`.

---

### Task 4: Borrador, codec estricto y constructor

**Files:**
- Create: `lib/features/inbox/domain/pending_draft.dart`, `lib/features/inbox/domain/pending_item.dart`, `lib/features/inbox/domain/draft_builder.dart`
- Test: `test/features/inbox/domain/pending_draft_codec_test.dart`, `test/features/inbox/domain/draft_builder_test.dart`

**Interfaces:**
- Consumes: `ReadAlert`, `AlertKind` (Task 2); `Account`, `AccountType` (`lib/features/accounts/domain/account.dart`); `TransactionDraft`, `TransactionKind`, `TransactionOrigin` (`lib/features/transactions/domain/transaction_entry.dart`).
- Produces:
  - `PendingDraft` (freezed): `AlertKind kind`, `int amountMinor`, `String currencyCode`, `String occurredOn`, `bool dateFromAlert`, `String? accountId`, `String? toAccountId`, `String? last4`, `String description`, `String? bankName`, `int confidenceBp`, `bool possibleDuplicate`.
  - `abstract final class PendingDraftCodec { static const version = 1; static String encode(PendingDraft d); static PendingDraft? decode(String json); }`: `decode` devuelve `null` si hay una clave desconocida, un tipo erróneo, un monto ≤ 0 o > `kMaxAbsMinor`, una fecha que no es `YYYY-MM-DD`, `v != 1` o más de 4096 bytes.
  - `enum PendingSource { email, paste, csv, ai }`, `enum PendingStatus { pending, approved, rejected }`
  - `enum PendingIssue { missingAccount, missingDestination, needsRate, currencyMismatch, possibleDuplicate, declined, damaged }`
  - `PendingItem` (freezed): `String id`, `PendingSource source`, `PendingDraft? draft`, `PendingStatus status`, `DateTime createdAt`, `List<PendingIssue> issues`; getter `bool get isReady => issues.isEmpty`.
  - `abstract final class DraftBuilder { static PendingDraft build(ReadAlert alert, {required List<Account> accounts, required String todayIso}); static List<PendingIssue> issuesOf(PendingDraft? d, {required List<Account> accounts, required String baseCurrency}); static TransactionDraft toTransactionDraft(PendingDraft d, {required String pendingId}); }`

- [ ] **Step 1: Tests del codec**: ida y vuelta igual; `decode` → `null` con: clave extra `"cmd"`, `amountMinor: "12"` (string), `amountMinor: 0`, fecha `"2026-13-01"`, `"v": 2` y texto de 5000 bytes.

- [ ] **Step 2: Tests del constructor** (`draft_builder_test.dart`), con cuentas armadas a mano:
  - last4 coincide con una cuenta activa → `accountId` asignado. Con 0 coincidencias o con 2 → `null` → `issuesOf` contiene `missingAccount`. Una cuenta archivada no cuenta como coincidencia.
  - `withdrawal` con exactamente 1 cuenta `cash` activa → `toAccountId` = esa cuenta; con 0 o 2 → `missingDestination`.
  - `declined` → `issuesOf == [PendingIssue.declined]`.
  - Alerta `USD` y cuenta `DOP` → `currencyMismatch`. Cuenta `USD` con base `DOP` y alerta `USD` → `needsRate`.
  - Sin `occurredOn` → `occurredOn == todayIso`, `dateFromAlert == false`.
  - `issuesOf(null, …) == [PendingIssue.damaged]`.
  - `issuesOf` con un `accountId` que ya no está entre las cuentas activas → `missingAccount` (Review Focus 4).
  - `toTransactionDraft`: `expense`/`income` → mismo `TransactionKind`; `withdrawal` → `transfer` con `toAccountId`; `origin == TransactionOrigin.paste`; `externalRef == 'paste|<pendingId>'`; `occurredAt` = esa fecha a las 12:00 local; `description` = el texto del borrador.

- [ ] **Step 3: Run** `flutter test test/features/inbox/domain`. Expected: FAIL.

- [ ] **Step 4: Implementar.** La descripción es `sanitizeImportedText(alert.merchant ?? alert.channel ?? '')` (de `lib/features/backup/domain/csv_safety.dart`). Si el dominio de inbox no debe importar `backup`, se mueve la función a `lib/core/utils/text_safety.dart` y `backup` la reexporta (decisión del constructor; hay que mantener sus tests).

- [ ] **Step 5: Run** `dart run build_runner build` y luego `flutter test test/features/inbox`. Expected: PASS.

- [ ] **Step 6: Commit** `feat(inbox): pending draft, strict codec and builder`.

---

### Task 5: Repositorio Drift y providers

**Files:**
- Create: `lib/features/inbox/domain/inbox_repository.dart`, `lib/features/inbox/data/drift_inbox_repository.dart`, `lib/features/inbox/providers.dart`
- Test: `test/features/inbox/data/drift_inbox_repository_test.dart`

**Interfaces:**
- Consumes: Tasks 1–4; `TransactionRepository.save(TransactionDraft) → Future<Result<TransactionEntry>>`; `guardStorage` (`lib/core/db/repository_guard.dart`); `Clock`, `IdGenerator`; `Sha256` de `package:cryptography`.
- Produces:

```dart
sealed class PasteOutcome {}             // Added(String id) | AlreadyPasted() | NoAmount()
final class BatchOutcome { final int approved; final int failed; }
abstract interface class InboxRepository {
  Stream<List<PendingItem>> watchPending();      // status = pending, más nuevo primero
  Stream<int> watchPendingCount();
  Future<Result<PasteOutcome>> addFromPaste(String text);
  Future<Result<String>> approve(String id, {TransactionDraft? edited}); // id de la transacción
  Future<Result<BatchOutcome>> approveReady();
  Future<Result<void>> reject(String id);
  Future<Result<void>> undoReject(String id);
  Future<Result<int>> purgeDecided();            // aprobados/descartados con decided_at < ahora − 30 días
}
```

  Providers: `inboxRepositoryProvider` (keepAlive, como `counterpartyRepositoryProvider`), `pendingItemsProvider` (stream) y `pendingCountProvider` (stream).

- [ ] **Step 1: Tests** con `NativeDatabase.memory()` y un `Clock` fijo, uno por comportamiento:
  - `addFromPaste` con el fixture de consumo y una tarjeta last4 `1111` → `Added`; `watchPending` emite 1 elemento `isReady`. **No existe ninguna fila en `transactions`.**
  - El mismo texto dos veces → la segunda vez `AlreadyPasted`.
  - Texto sin monto → `NoAmount` y no se crea nada.
  - Hay una transacción viva con misma cuenta, fecha, monto y tipo → el elemento lleva `possibleDuplicate`.
  - `approve` → crea 1 transacción con `origin == paste` y `externalRef == 'paste|<id>'`; el pendiente queda `approved` con `transactionId`.
  - `approve twice creates one transaction` → la segunda llamada devuelve `Err(ValidationFailure)` y sigue habiendo 1 transacción.
  - `approve` con `edited` → la transacción usa los campos editados, pero `origin`/`externalRef` del pendiente.
  - Si `save` falla (cuenta inexistente) → `Err` y el pendiente sigue `pending`.
  - `archived account makes item not ready`: se archiva la cuenta después de pegar → `issues` contiene `missingAccount`, `approveReady` lo salta y `approve(id)` devuelve `Err`.
  - `approveReady` con 2 listos, 1 duplicado y 1 declinado → `BatchOutcome(approved: 2, failed: 0)`; quedan 2 pendientes.
  - `reject` + `undoReject` → vuelve a `pending`.
  - `purgeDecided` borra solo decididos de hace más de 30 días.
  - Fila con `payload_json` corrupto (insertada a mano) → `PendingItem.draft == null`, `issues == [damaged]`; `approve` → `Err`; `reject` funciona.

- [ ] **Step 2: Run** `flutter test test/features/inbox/data`. Expected: FAIL.

- [ ] **Step 3: Implementar `DriftInboxRepository`.**
  - `dedupeHash` = SHA-256 hex de `'$accountId|$occurredOn|$amountMinor|$currencyCode|${kind.name}'`.
  - `sourceRefHash` = SHA-256 hex de `AlertReaders.normalize(text)` sin espacios repetidos y en minúsculas.
  - `AlreadyPasted` se decide consultando antes de insertar. El índice parcial es la red de seguridad: su violación también se traduce en `AlreadyPasted`.
  - `approve`: dentro de `_db.transaction`, relee la fila (`status == pending`, si no → `Err(ValidationFailure)`), recalcula `issues` con las cuentas actuales (solo se toleran `possibleDuplicate`, y `needsRate`/`currencyMismatch` cuando viene `edited`), llama a `TransactionRepository.save` y, si da `Ok`, actualiza el pendiente. Si la actualización falla, lanza la excepción para deshacer todo. `edited` se copia con `origin: paste` y `externalRef: 'paste|$id'`.
  - Las cuentas y la moneda base se leen dentro del repositorio con las tablas `accounts` y `user_settings`.
  - Nada de montos ni texto en logs: los nombres de operación de `guardStorage` son genéricos (`'inbox.approve'`).

- [ ] **Step 4: Run** `dart run build_runner build` y luego `flutter test test/features/inbox`. Expected: PASS.

- [ ] **Step 5: Commit** `feat(inbox): drift repository with approve, batch and purge`.

---

### Task 6: Pantallas, rutas y textos

**Files:**
- Create: `lib/features/inbox/presentation/inbox_page.dart`, `pending_item_tile.dart`, `paste_alert_page.dart`, `inbox_home_card.dart`
- Modify: `lib/app/router.dart` (`Routes.inbox = '/more/inbox'`, `Routes.pasteAlert = '/more/inbox/paste'`, `Routes.editPending(String id) => '/more/inbox/$id/edit'`), `lib/features/settings/presentation/more_page.dart`, `lib/features/dashboard/presentation/dashboard_page.dart`, `lib/l10n/app_es.arb`
- Test: `test/features/inbox/presentation/inbox_page_test.dart`, `paste_alert_page_test.dart`, `inbox_home_card_test.dart`

**Interfaces:**
- Consumes: `inboxRepositoryProvider`, `pendingItemsProvider`, `pendingCountProvider` (Task 5); `TransactionFormPage(prefill:, onSubmitDraft:)` (`lib/features/transactions/presentation/transaction_form_page.dart:43-59`); `AmountText`.
- Produces: rutas y widgets públicos `InboxPage`, `PasteAlertPage`, `InboxHomeCard`.

- [ ] **Step 1: Textos en el ARB** (claves `inbox*`): título «Pendientes de revisión», «Pegar alerta», «Leer», «Aprobar», «Editar», «Descartar», «Aprobar listos ({count})», «{count} movimientos por revisar», «Listo», «Falta cuenta», «Falta cuenta destino», «Necesita tasa», «Moneda distinta de la cuenta», «Posible duplicado», «Declinada: no se registra», «Dañado», «No encontramos un monto en este texto», «Ya pegaste esta alerta», «{n} aprobados», «{m} no se pudieron aprobar», «Descartado» + «Deshacer», bandeja vacía «No tienes movimientos por revisar».

- [ ] **Step 2: Widget tests** (DB en memoria + override de `appDatabaseProvider`, con los helpers de `test/app_smoke_test.dart`):
  - Bandeja vacía muestra el texto vacío.
  - Pegar el fixture de consumo → al volver, la bandeja muestra el comercio, `AmountText` y «Listo»; «Aprobar» crea la transacción y el elemento desaparece.
  - Un declinado muestra solo «Descartar».
  - Un elemento dañado muestra «Dañado» y solo «Descartar».
  - «Aprobar listos (2)» → SnackBar «2 aprobados».
  - Pegar texto sin monto → mensaje «No encontramos un monto en este texto» y no navega.
  - `InboxHomeCard` se oculta con 0 pendientes y con 3 muestra «3 movimientos por revisar».
  - El campo de pegar tiene `maxLength` 10000.

- [ ] **Step 3: Run** `flutter test test/features/inbox/presentation`. Expected: FAIL.

- [ ] **Step 4: Implementar.**
  - `InboxPage`: lista de `PendingItemTile` y botón «Aprobar listos (N)» si N > 0. En ≥ 1024 dp, lista y detalle lado a lado, como en las pantallas existentes. Al abrirse llama a `purgeDecided()` una vez.
  - `PendingItemTile`: icono y signo por tipo (el color nunca es el único indicador) y chip de estado con el primer `PendingIssue`, o «Listo».
  - Editar: la ruta `/more/inbox/:id/edit` construye `TransactionFormPage(prefill: DraftBuilder.toTransactionDraft(...), onSubmitDraft: (d) => repo.approve(id, edited: d))`. Si se llega sin el elemento (recarga web), se vuelve a la bandeja.
  - `PasteAlertPage`: campo multilínea y «Leer». `Added` → `context.go(Routes.inbox)`.
  - `MorePage`: entrada «Pendientes de revisión» con contador. `DashboardPage`: `InboxHomeCard`, que lleva a la bandeja.

- [ ] **Step 5: Run** `flutter gen-l10n` (o `build_runner`, según el proyecto) y `flutter test`. Expected: PASS, toda la suite.

- [ ] **Step 6: Commit** `feat(inbox): review inbox, paste screen and home card`.

---

### Task 7: Verificación final

- [ ] **Step 1:** Run `dart run build_runner build`, `flutter analyze` y `flutter test`. Expected: «No issues found!» y todos los tests en verde. Copiar la salida real al reporte.
- [ ] **Step 2:** Run `flutter build apk --debug`, `flutter build windows --debug` y `flutter build web --no-web-resources-cdn`. Expected: los tres terminan en «Built …».
- [ ] **Step 3:** Prueba manual en Windows: pegar una alerta anonimizada del Popular, aprobar y ver el movimiento en Transacciones con su cuenta.
- [ ] **Step 4:** Actualizar la memoria del proyecto y cerrar con superpowers:finishing-a-development-branch (sin push salvo que el usuario lo pida).
