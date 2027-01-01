# Arquitectura — Finan

Versión del documento: 1.0 (2026-12-10). Estado: aprobada y en uso; se actualiza con cada cambio de diseño (última revisión: 2026-12-27).

## 0. Estado inicial del repositorio (2026-12-10, histórico)

- Proyecto `flutter create` limpio: `finan_app`, Flutter 3.50.2 stable, Dart `^3.14.2`.
- Plataformas generadas: `android/`, `windows/`, `web/`. (No hay `ios/`, `macos/`, `linux/`; fuera de alcance.)
- Dependencias iniciales: `material_ui` (Material desacoplado del framework), `cupertino_icons`, `flutter_lints`.
- Android: `namespace`/`applicationId` = `com.finanapp.finan_app`, `minSdk = flutter.minSdkVersion`.
- Aún no era repositorio git: `git init` fue la primera tarea de la Fase 1.

**Riesgo a verificar en Fase 1:** algunos paquetes de terceros pueden seguir importando `package:flutter/material.dart`. Antes de fijar cada dependencia se comprueba que compila con el Material desacoplado en las 3 plataformas.

---

## 1. Stack de paquetes

Las versiones exactas se fijan en la Fase 1 con `flutter pub add` (última estable compatible) y quedan bloqueadas en `pubspec.lock`. Columnas: A = Android, W = Windows, Web.

| Propósito | Paquete | A | W | Web | Fase | Notas |
|---|---|---|---|---|---|---|
| DB local | `drift`, `drift_flutter` | ✔ | ✔ | ✔ | 1 | `drift_flutter` abre SQLite nativo en A/W y `sqlite3.wasm` + worker en Web (OPFS o IndexedDB). |
| SQLite nativo | `sqlite3` 3.x (transitivo) | ✔ | ✔ | — | 1 | Los build hooks de `sqlite3` aportan el binario nativo; `sqlite3_flutter_libs` quedó obsoleto (`+eol`) y no se usa. En Android requiere el NDK que pida Flutter. |
| Codegen DB | `drift_dev`, `build_runner` (dev) | | | | 1 | |
| Estado | `flutter_riverpod`, `riverpod_annotation`, `riverpod_generator` (dev) | ✔ | ✔ | ✔ | 1 | Riverpod 3. |
| Modelos | `freezed`, `freezed_annotation`, `json_serializable`, `json_annotation` | ✔ | ✔ | ✔ | 1 | |
| Navegación | `go_router` | ✔ | ✔ | ✔ | 1 | |
| i18n / formato | `intl`, `flutter_localizations` | ✔ | ✔ | ✔ | 1 | Delegados vía `GlobalMaterialLocalizations.delegates` de `material_ui` (no los de `flutter_localizations` directamente). El dinero se formatea con nuestro `MoneyFormatter`. |
| IDs | `uuid` | ✔ | ✔ | ✔ | 1 | UUID v7 (ordenable por tiempo). |
| Fuente | Inter empaquetada en `assets/fonts/` | ✔ | ✔ | ✔ | 1 | Sin `google_fonts` en runtime (offline + privacidad). |
| Gráficos | `fl_chart` | ✔ | ✔ | ✔ | 2 | Puro Dart. |
| CSV | `csv` | ✔ | ✔ | ✔ | 2 | |
| Archivos | `file_picker`, `file_saver` | ✔ | ✔ | ✔ | 2 | Importar/exportar. |
| Cripto | `cryptography` | ✔ | ✔ | ✔ | 4 | Argon2id/PBKDF2 para PIN, AES-GCM para respaldos. |
| Almacén seguro | `flutter_secure_storage` | ✔ | ✔ | ⚠ | 4 (parte 1) | A: Keystore. W: DPAPI/Credential Manager. Web: ver §6.3. Parte 1: guarda la sesión de Supabase en A/W (Web usa el almacenamiento por defecto del SDK). |
| Biometría | `local_auth` | ✔ | ✔ | — | 4 | Huella/rostro en Android; Windows Hello opcional. |
| Nube | `supabase_flutter` | ✔ | ✔ | ✔ | 4 (parte 1: auth; parte 2: sync) | Auth por OTP de correo (tipo de flujo por defecto del paquete, PKCE; sin redirección, ver §5.5) + Postgres + Realtime. |
| Conectividad | `connectivity_plus` | ✔ | ✔ | ✔ | 4 | Solo como pista; la verdad es el resultado de la llamada. |
| Lector de imágenes (OCR) | ML Kit Text Recognition `com.google.mlkit:text-recognition:16.0.1` (Gradle, A); `Windows.Media.Ocr` del sistema (W); Tesseract.js 7.0.0 vendido en `web/ocr/` (Web) | ✔ | ✔ | ✔ | 5 (parte 3) | Sin plugin de Flutter ni paquete de pub: canal propio `finan/ocr` en A/W, `dart:js_interop` en Web. Todo en el dispositivo, sin nube. Ver §7.2. |
| Tests | `flutter_test`, `mocktail` | | | | 1 | DB en memoria con `NativeDatabase.memory()`. |
| Lints | `flutter_lints` + reglas extra | | | | 1 | |

Descartados: `sqflite` (sin Web), `hive`/`isar` (sin SQL relacional ni migraciones robustas), `google_fonts` en runtime, `decimal`/`double` para dinero (usamos `int` + `BigInt`).

---

## 2. Estructura de carpetas

```
lib/
  main.dart                     # Solo llama a bootstrap()
  app/
    bootstrap.dart              # Zonas de error, lectura de --dart-define, ProviderScope
    app.dart                    # MaterialApp.router, temas, localización
    router.dart                 # go_router + shell responsivo
    env.dart                    # Config tipada desde String.fromEnvironment
  core/
    money/                      # Money, Currency (tabla ISO-4217), MoneyParser, MoneyFormatter, FxConverter
    db/                         # AppDatabase (Drift), tablas, migraciones, conexión por plataforma
    sync/                       # Motor de sync (Fase 4)
    supabase/                   # Arranque de la nube, sesión segura, sonda de conexión (Fase 4)
    connectivity/               # ConnectivityMonitor (Fase 4)
    privacy/                    # Modo privacidad y privacidad del dispositivo (Fase 4)
    notifications/              # NoticeHub: avisos del sistema
    navigation/                 # Ayudas de navegación
    theme/                      # Tokens de color, tipografía, espaciado, AppTheme light/dark
    widgets/                    # AmountText, AdaptiveScaffold, EmptyState, etc.
    logging/                    # AppLogger con niveles y redacción
    result/                     # Result<T>, Failure
    utils/                      # Clock (inyectable), IdGenerator, fechas
  features/
    accounts/      {data,domain,presentation}
    categories/    {data,domain,presentation}
    transactions/  {data,domain,presentation}   # ingresos, gastos, transferencias, ajustes
    income_sources/{data,domain,presentation}
    dashboard/     (Fase 2)
    reports/       (Fase 2)
    backup/        (Fase 2)  # export/import CSV/JSON
    goals/         (Fase 3)
    loans/         (Fase 3)
    recurring/     (Fase 3)
    savings/       (Fase 3)  # rendimiento de cuentas de ahorro
    cards/         (Fase 3)  # ciclo de tarjeta y cuotas
    purchases/     (Fase 3)  # compras en línea y couriers
    auth/          (Fase 4)
    sync/          (Fase 4)
    app_lock/      (Fase 4)  # PIN y biometría
    appearance/              # color de la app y tarjetas de Inicio
    update/        (Fase 4)  # aviso de actualización
    settings/      (Fase 1+)
    inbox/         (Fase 5)  # bandeja "Pendientes de revisión"
    insights/      (Fase 5)  # "El asistente notó", local y sin IA
    receipts/                # escanear factura
    feedback/                # reportar un problema
    tutorial/                # guía de primera vez
    counterparties/          # contrapartes
    exchange_rates/          # tasas de cambio
test/                           # Espeja lib/
supabase/
  migrations/                   # SQL versionado (Fase 4)
env/
  example.json                  # Plantilla versionada, sin valores reales
  dev.json                      # Ignorado por git
```

Reglas de dependencia: `presentation → domain ← data`. `domain` no importa nada de `data`, Flutter, Drift ni Supabase. `features/x` no importa `features/y/data`; si necesita algo de otra feature lo consume por su interfaz de dominio o por un provider público.

---

## 3. Modelo de dinero y moneda

### 3.1 Value objects (`core/money`)

```dart
final class Currency {        // tabla estática ISO-4217
  final String code;          // 'DOP', 'USD'
  final int exponent;         // dígitos de la unidad mínima: 2, 0, 3
  final String symbol;
}

final class Money {
  final int minor;            // centavos (o unidad mínima)
  final Currency currency;
  Money operator +(Money o);  // assert misma moneda, si no → error
  Money operator -(Money o);
  Money allocate(...);        // reparto sin perder centavos (cuotas)
}
```

- **Parser**: texto → `int`. Acepta separadores según locale, rechaza más decimales que el exponente, rechaza notación científica. Nunca `double.parse`.
- **Formatter**: separa parte entera/fraccionaria con `~/` y `%`, agrupa la parte entera con `intl`, añade símbolo/código.
- **Límite**: `|minor| ≤ 10^15` (validado en dominio y `CHECK` en servidor) para quedar lejos de 2^53 en Web.

### 3.2 Tasas de cambio

- `fxRateE8`: cuántas unidades **mayores** de la moneda base equivale 1 unidad mayor de la moneda de la transacción, × 10^8. Ej.: 1 USD = 58.75 DOP → `5875000000`.
- Conversión: `base = roundHalfEven(amountMinor × fxRateE8 × 10^(expBase − expTx) / 10^8)` calculado con `BigInt`.
- Al crear una transacción en moneda ≠ base se guarda `fxRateE8` y `baseAmountMinor`. Eso es inmutable: editar la tasa global no toca transacciones existentes. El usuario puede editar la tasa de una transacción concreta (se recalcula solo esa).
- Tabla `exchange_rates` = historial de tasas introducidas por el usuario (o importadas); la UI propone la más reciente como valor por defecto.
- Cambio de moneda base (raro): proceso explícito que recalcula `baseAmountMinor` usando `exchange_rates` históricas, con confirmación y respaldo previo. `amountMinor` original nunca cambia.

---

## 4. Esquema de datos

### 4.1 Columnas comunes de sincronización (todas las tablas sincronizables)

| Columna | Drift | Postgres | Notas |
|---|---|---|---|
| `id` | `text` (UUID v7) PK | `uuid` PK | Generado en cliente; evita colisiones al fusionar dispositivos. |
| `user_id` | `text` nullable | `uuid not null references auth.users` | Local: `null` en Modo Solo Local; se asigna al iniciar sesión. |
| `created_at` | `int` (ms UTC) | `bigint` | |
| `updated_at` | `int` (ms UTC) | `bigint` | Reloj del cliente; base de last-write-wins (LWW). |
| `deleted_at` | `int` nullable | `bigint` nullable | Borrado lógico (tombstone). |
| `server_updated_at` | `int` nullable | `timestamptz not null default now()` | Lo fija un trigger del servidor; cursor de sync incremental. |
| `sync_state` | `int` (solo local) | — | 0 = sincronizado, 1 = pendiente de subir, 2 = rechazado por el servidor (violación de `CHECK` y otros rechazos de la fila; se reintenta cuando la fila cambia). Un rechazo por clave foránea (23503) sigue en 1: el padre suele subir en el ciclo siguiente. |

Todas las consultas de UI filtran `deleted_at IS NULL`. La limpieza física de tombstones locales se hace tras confirmar sync y > 90 días.

### 4.2 Tablas

Tipos indicados en Drift / Postgres. `minor` = `int` / `bigint`. Enums se guardan como `text` con `CHECK`, usando el **nombre del enum Dart** (camelCase: `creditCard`, `piggyBank`, `loanPayable`, `debitCard`, `importCsv`…). Las listas de esta sección usan esos mismos valores.

**`user_settings`** (1 fila por usuario; `id` = id de perfil)
- `base_currency` text(3) · `secondary_currencies` text (JSON array de códigos) · `locale` text · `first_day_of_week` int · `theme_mode` text(`system|light|dark`).
- (v6) Aduana de compras en línea: `customs_threshold_minor` int ≥ 0, por defecto 20000 (umbral libre de impuestos, USD en unidad mínima) · `customs_itbis_bp` int 0–10 000, por defecto 1800 · `customs_duty_bp` int 0–10 000, por defecto 2000.
- (v11) `appearance` text(≤2000) nullable: color de la app y tarjetas de Inicio en JSON (§8.1).
- Preferencias de seguridad del dispositivo (PIN, biometría, auto-lock, privacidad) **no** se sincronizan: viven en almacenamiento seguro local.

**`accounts`**
- `name` text(1–80) · `type` text: `cash|checking|savings|creditCard|investment|piggyBank|loanPayable|loanReceivable`
- `currency_code` text(3) · `opening_balance_minor` minor (con signo; en tarjeta negativo = deuda) · `opening_date` text(YYYY-MM-DD)
- `credit_limit_minor` minor nullable · `statement_day` int 1–31 nullable · `payment_due_day` int 1–31 nullable (solo `credit_card`)
- `institution` text nullable · `last4` text(4) nullable (nunca número completo)
- `color_token` text · `icon` text · `include_in_net_worth` bool · `is_archived` bool · `sort_order` int
- Las cuentas `loan*` se crean automáticamente por el módulo de préstamos y se ocultan del listado general.

**Saldo** (calculado, no almacenado): `opening_balance + Σ income − Σ expense − Σ transfer_out + Σ transfer_in + Σ adjustment`. Con índice por `account_id` y vistas agregadas en Drift. Disponible de tarjeta = `credit_limit + saldo`.

**`categories`**
- `parent_id` text nullable (1 nivel de subcategoría) · `kind` text: `income|expense` · `name` text(1–60) · `icon` · `color_token` · `is_archived` · `sort_order`.
- Semilla inicial en español (Comida › Supermercado/Restaurantes, Transporte, Vivienda, Salud, Servicios, Ocio, Educación…). Editables.

**`income_sources`** (ingresos flexibles)
- `name` text(1–80) (ej. "Alquiler apto. Naco") · `kind` text: `salary|rental|freelance|sales|commission|dividend|interest|refund|gift|other`
- `default_payer_id` → `counterparties` nullable · `default_account_id` → `accounts` nullable · `default_category_id` nullable · `notes` text(≤500) · `is_archived`.

**`counterparties`** (comercios, pagadores, personas)
- `name` text(1–80) · `type` text: `merchant|payer|person|institution` · `notes` nullable.

**`tags`** — `name` text(1–40) · `color_token`.
**`transaction_tags`** — `transaction_id` · `tag_id` (con columnas de sync; borrado lógico de la relación).

**`transactions`**
| Columna | Tipo | Regla |
|---|---|---|
| `kind` | text | `income|expense|transfer|adjustment` |
| `status` | text | `cleared|pending` |
| `occurred_at` | int ms UTC | |
| `occurred_on` | text YYYY-MM-DD | Fecha local; clave de reportes. |
| `account_id` | → accounts | Cuenta origen (o única). |
| `amount_minor` | minor | `> 0` salvo `adjustment` (con signo, ≠ 0). |
| `currency_code` | text(3) | = moneda de `account_id`. |
| `to_account_id` | → accounts nullable | Obligatorio solo en `transfer`, ≠ `account_id`. |
| `to_amount_minor` | minor nullable | Monto recibido en moneda destino (transferencias multimoneda). |
| `to_currency_code` | text(3) nullable | |
| `fx_rate_e8` | int | Tasa moneda tx → base al momento. `100000000` si es la misma. |
| `base_amount_minor` | minor | Monto en moneda base (inmutable). |
| `category_id` | nullable | `income`/`expense`. |
| `income_source_id` | nullable | Solo `income`. |
| `counterparty_id` | nullable | Comercio (gasto) u origen/pagador (ingreso). |
| `payment_method` | text nullable | `cash|debitCard|creditCard|bankTransfer|check|mobile|other` |
| `description` | text(≤120) | |
| `note` | text(≤1000) nullable | |
| `receipt_ref` | text nullable | Ruta local a recibo (solo local en v1). |
| `origin` | text | `manual|recurring|importCsv|importJson|paste|email|ai` |
| `external_ref` | text nullable | Hash para deduplicar importaciones (único por usuario). |
| `recurring_rule_id`, `loan_id` | nullable | Trazabilidad. `loan_id` tiene FK a `loans` desde el esquema v4. |
| `online_purchase_id` | → online_purchases nullable | (v6) Compra en línea a la que pertenece. |
| `purchase_role` | text nullable | (v6) `product|courier|taxes`; no nulo si y solo si `online_purchase_id` lo es. Índice único parcial `idx_tx_purchase_role (online_purchase_id, purchase_role) WHERE deleted_at IS NULL AND online_purchase_id IS NOT NULL`: un rol por compra entre filas vivas. |
| `recurring_due_on` | text nullable | Fecha de la ocurrencia recurrente que lo originó (Fase 3). Único junto a `recurring_rule_id` (incluye borrados): una ocurrencia nunca se registra dos veces. |

Reglas de reportes: ingresos = `kind='income'`; gastos = `kind='expense'`; `transfer` y `adjustment` **excluidos** siempre. Pagar la tarjeta, mover al ahorro, aportar a meta, abonar capital, desembolso de préstamo y cobro de capital prestado son `transfer`.

**`exchange_rates`** — `from_currency` · `to_currency` · `rate_e8` int > 0 · `effective_on` YYYY-MM-DD · `source` text(`manual|import`).

**`savings_profiles`** (v4) — rendimiento de una cuenta `savings` (0 o 1 por cuenta; único `account_id` entre filas no borradas). `account_id` · `institution` (`bank|association|cooperative|other`) · `kind` (`demand|contributions|programmed|christmas|certificate`) · `compounding` (`none|monthly|quarterly|annual|atMaturity`) · `day_count` 360|365 · `withholding_bp` 0–10 000 · `locked_until` nullable · solo certificado (no nulos si y solo si `kind = certificate`): `start_on`, `term_months` 1–600, `maturity_on`, `auto_renew`, `payout` (`reinvest|account`), `payout_account_id` (obligatorio si `payout = account`), `early_penalty_bp` 0–10 000. `CHECK`: `atMaturity` solo con certificado; `christmas` implica `none`.
**`savings_rates`** (v4) — `account_id` · `rate_bp` 0–100 000 · `effective_on` YYYY-MM-DD. Único `(account_id, effective_on)` entre filas no borradas.
**`savings_goals`** (v4) — `name` (1–80) · `target_minor` > 0 · `currency_code` · `account_id` **obligatorio** (toda meta vive en una cuenta; antes era nullable) · `start_on` YYYY-MM-DD · `deadline` nullable (> `start_on`) · `status` (`active|achieved|archived`) · `achieved_on` nullable · `color_token` · `icon` nullable · `notes` nullable.
**`goal_contributions`** (v4) — `goal_id` · `kind` (`deposit|withdrawal|assign|release`) · `transaction_id` (no nulo si y solo si `deposit|withdrawal`; normalmente `transfer`) · `amount_minor` con signo (positivo `deposit|assign`, negativo `withdrawal|release`) · `occurred_on` YYYY-MM-DD. Único `(goal_id, transaction_id)` entre filas no borradas. Progreso = Σ aportes.

**`loans`**
- `name` text(1–80) · `direction` text: `payable` (yo debo) | `receivable` (me deben) · `counterparty_id` · `account_id` (cuenta `loan_*` asociada, creada automáticamente)
- `payment_account_id` nullable: cuenta desde la que se pagan (o a la que llegan) las cuotas. Puede ser de otra moneda que el préstamo; la moneda del préstamo es la de su cuenta `loan_*`, y cada pago registra cuánto salió o entró en la cuenta de pago (tasa implícita).
- `principal_minor` > 0 · `currency_code` · `interest_rate_bp` int 0–1 000 000 (anual; si el usuario la capturó por período, `rate_entry` = `perPeriod` y se guarda convertida a anual) · `rate_entry` text `annual|perPeriod`, por defecto `annual` · `interest_method` text: `none|flat|french|interestOnly`
- `start_on` · `term_count` int nullable (1–600; null = sin plazo, solo con `interest_method` `none` o `interestOnly`; `none` también admite plazo; `interestOnly` no lo admite y exige `interest_rate_bp > 0`) · `frequency` text: `weekly|biweekly|monthly|custom` · `interval_days` int nullable (1–366; no nulo si y solo si `custom`) · `first_due_on` nullable (primera cuota; por defecto `start_on` + un período) · `status` (`active|paid|writtenOff`) · `notes`.
- (v5) `closing_cost_minor` int ≥ 0, por defecto 0 · mora: `late_fee_kind` `none|percent|fixed` (por defecto `none`), `late_fee_bp` int 0–10 000 (> 0 si `percent`), `late_fee_minor` int ≥ 0 (> 0 si `fixed`), `late_grace_days` int 0–60 · penalidad por cancelación anticipada: `prepay_penalty_bp` int 0–10 000, `prepay_penalty_months` int nullable 1–600 · garantía: `collateral_kind` `none|property|vehicle|savings|other` (por defecto `none`), `collateral_note` text nullable ≤ 200.
- (v6) Planes de tarjeta: `card_account_id` → `accounts` nullable (tarjeta de crédito dueña del plan) · `card_plan_kind` text nullable `extraFinancing|installmentPurchase` · `disbursement_account_id` → `accounts` nullable (cuenta que recibe el dinero del financiamiento). `CHECK ((card_account_id IS NULL) = (card_plan_kind IS NULL))` y `CHECK (card_plan_kind IS NULL OR direction = 'payable')`.
- Desembolso: `transfer` de `loan_payable` → banco (o banco → `loan_receivable` al prestar). No es ingreso ni gasto.

**`loan_installments`** — `loan_id` · `seq` int ≥ 1 · `due_on` · `principal_minor` · `interest_minor` · `fee_minor` (≥ 0) · `insurance_minor` int ≥ 0, por defecto 0 (v5) · `paid_minor` int ≥ 0, por defecto 0 (monto ya pagado de esa cuota, en la moneda del préstamo) · `status` (`due|partial|paid|skipped`) · `auto_post_skipped` bool, por defecto false (v6). Generado con `Money.allocate` sin perder centavos. Índice único `(loan_id, seq)`.
**`loan_payments`** — `loan_id` · `installment_id` nullable · `paid_on` YYYY-MM-DD · `kind` (`installment|extra|disbursement|writeOff|closingCost`) · `principal_tx_id` (transfer banco ↔ cuenta del préstamo) · `interest_tx_id` nullable (`expense` si debo / `income` si me deben) · `fee_tx_id` nullable · `insurance_tx_id` nullable → `transactions` (v5) · `principal_minor`, `interest_minor`, `fee_minor`, `insurance_minor` int ≥ 0, por defecto 0 (lo aplicado por el pago, en la moneda del préstamo; permite revertirlo exacto aunque las transacciones estén en la moneda de la cuenta de pago). Capital restante = saldo de la cuenta `loan*`. Las transacciones llevan `loan_id` (índice `idx_tx_loan`). La FK `transactions.loan_id → loans.id` existe desde el esquema v4 (la migración limpió los `loan_id` huérfanos); además el repositorio solo escribe ids reales y la importación de respaldo rechaza todo el archivo si un `loan_id` no nombra un préstamo del respaldo ni de la DB. Un pago puede fecharse en cualquier día desde `start_on` del préstamo; "Deshacer último pago" revierte el último pago **registrado** (`created_at`, luego `id`), no el de fecha más reciente, y cada pago o reversión actualiza `updated_at` del préstamo.

**`loan_rate_changes`** (v5) — `loan_id` · `effective_on` YYYY-MM-DD · `rate_bp` int 0–1 000 000 (anual). Índice único parcial `idx_loan_rate_change_day (loan_id, effective_on) WHERE deleted_at IS NULL`.
**`loan_insurances`** (v5) — `loan_id` · `kind` (`life|fire|vehicle|other`) · `label` text nullable ≤ 60 · `amount_minor` > 0 (por cuota, en la moneda del préstamo) · `effective_on` · `ends_on` nullable, con `CHECK (ends_on IS NULL OR ends_on > effective_on)`. Índice `idx_loan_insurances_loan (loan_id)`.
**`loan_guarantees`** (v5) — `loan_id` · `account_id` → `accounts` (cuenta de ahorro en garantía) · `amount_minor` > 0. Índice único parcial `idx_loan_guarantee_account (loan_id, account_id) WHERE deleted_at IS NULL` e índice `idx_loan_guarantees_account (account_id)`.

**`couriers`** (v6) — `name` text(1–60) · `currency_code` text(3) · `per_lb_minor` int ≥ 0 (tarifa por libra) · `fixed_fee_minor` int ≥ 0 (cargo fijo).
**`online_purchases`** (v6) — `name` text(1–80) · `status` (`ordered|received|cancelled`, por defecto `ordered`) · `ordered_on` YYYY-MM-DD · `courier_id` → `couriers` nullable · `base_currency` text(3) · `price_usd_minor` ≥ 0 · `shipping_usd_minor` ≥ 0 · `weight_tenths_lb` ≥ 0 · `duty_bp` 0–10 000 · `itbis_bp` 0–10 000 · `threshold_usd_minor` ≥ 0 · `fx_rate_e8` > 0 (USD → moneda base) · estimados en moneda base, todos ≥ 0: `est_product_minor`, `est_courier_minor`, `est_taxes_minor`, `est_total_minor` · `product_loan_id` → `loans` nullable (plan de cuotas del producto) · `note` text(≤500) nullable. `CHECK (est_total_minor = est_product_minor + est_courier_minor + est_taxes_minor)`.
**`card_statement_notes`** (v6) — `account_id` → `accounts` · `statement_on` YYYY-MM-DD · `min_payment_minor` int ≥ 0. Índice único parcial `idx_card_statement_note (account_id, statement_on) WHERE deleted_at IS NULL`.

**`recurring_rules`**
- Plantilla: mismos campos de negocio que `transactions` (`kind`, cuentas, monto, moneda, categoría, fuente, contraparte, descripción).
- Regla: `frequency` (`daily|weekly|monthly|yearly`) · `interval` int ≥ 1 · `by_month_day` int nullable (−1 = último día) · `start_on` · `end_on` nullable · `max_occurrences` nullable · `occurrence_count` int ≥ 0 · `next_due_on` nullable (null = regla terminada) · `mode` (`autoPost|ask`) · `status` (`active|paused|ended`) · `notice_minute` int nullable 0–1439 (hora del aviso, minutos desde medianoche local; null = 09:00; esquema v10).
- Avisos del sistema: el día de cada ocurrencia, a la hora de la regla, para `autoPost` y `ask` (se programan por adelantado las próximas 5 por regla; el hub reparte 64 en total entre todas las fuentes), más los recordatorios de 15/25/30/45 días de "Por confirmar". La hora no cambia cuándo se registra el movimiento. En Android son alarmas exactas si el usuario da el permiso (`SCHEDULE_EXACT_ALARM`); sin él son inexactas y pueden llegar hasta una hora tarde. La pantalla Recurrencias dice si los avisos están bloqueados o pueden llegar tarde.
- El generador corre al abrir la app (y al volver a primer plano) y crea las ocurrencias vencidas de las reglas `autoPost`. Es idempotente porque cada ocurrencia se inserta en la misma transacción SQL que avanza `next_due_on`.
- Modo `ask` (decisión Fase 3, 2026-12-10): **no** usa `pending_items`. El generador no crea nada; las fechas vencidas se calculan desde `next_due_on` y se muestran en "Por confirmar" (Registrar / Editar / Saltar). Registrar o saltar avanza `next_due_on`. `pending_items` sigue siendo de la Fase 5 (pegado, notificaciones y capturas).

**Tablas solo locales (no se sincronizan)**
- `pending_items` (v8; v9 amplía `source` y añade `raw_text`/`source_label`, bandeja de revisión, **solo local**: sin `user_id` ni columnas de sync, no va al respaldo JSON): `source` (`email|paste|csv|ai|notification`) · `payload_json` (borrador validado, máx. 4096 bytes; versión 2 desde la 0.9.2, con `categoryId` opcional: la categoría sugerida; la versión 1 se sigue leyendo) · `confidence_bp` int 0–10 000 · `dedupe_hash` · `source_ref_hash` nullable (único entre `pending`) · `status` (`pending|approved|rejected`) · `transaction_id` nullable → `transactions` · `created_at` · `decided_at` nullable · `raw_text` nullable (máx. 2 000; solo notificaciones «No la entendí», se borra al decidir) · `source_label` nullable (máx. 60; nombre de la app). Al aprobar se crea la transacción real en una sola transacción SQL. Aprobados y descartados se borran a los 30 días. Diseño: `docs/superpowers/specs/2026-12-20-phase5-part1-inbox-paste-design.md`.
- `processed_messages` (v8, solo local): `message_id_hash` (SHA-256), `processed_at`. Evita reprocesar mensajes; no guarda el cuerpo. Se crea vacía en la parte 1. La parte 2 (notificaciones) guarda ahí dos marcas por notificación: `package|key|postTime` (una misma entrega no se procesa dos veces) y `content|package|key|texto` (una re-publicación con otra hora no crea otro pendiente tras aprobar o descartar). Se conservan siempre.
- `app_meta`: versión de semilla, flags de migración y, de la sync, `sync.clock_skew_ms` (servidor − local), `sync.stamp_hwm_ms` (sello `updated_at` más alto visto, ver §6.2), `sync.last_success_ms` y `sync.first_pull_pending` (la primera descarga de la cuenta no terminó). `adopted_legacy` marca la base que recibió la copia de `finan` (§6.1).
- `sync_cursors` (solo local, no se sincroniza; esquema local v7): `table_name` text PK, `cursor_us` int + `cursor_id` text (default `''`): posición keyset `(server_updated_at en µs UTC, id)` de la última fila recibida de esa tabla. Un upsert en lote sella todas las filas con el mismo `now()`, así que el `id` desempata; el pull pide primero las filas con el mismo sello e `id` mayor y luego las de sello posterior.

### 4.3 Índices clave
`transactions(account_id, occurred_on)`, `transactions(to_account_id)`, `transactions(kind, occurred_on)`, `transactions(category_id)`, único `transactions(user_id, external_ref)` donde no es nulo, `*(sync_state)`, `*(server_updated_at)` en servidor.

---

## 5. Supabase (Fase 4)

Estado: la parte 1 (servidor y cuentas) está fusionada en main (2026-12-13). La parte 2 (sincronización) está fusionada en main (2026-12-20); la prueba manual con dos dispositivos (`docs/SUPABASE_SETUP.md` §4) está documentada, no ejecutada.

### 5.0 Proyecto y configuración
- Proyecto Supabase "Finan", ref `qzwlixitfherrdesthan`, región `us-east-2`. El ref no es secreto.
- No hay Supabase CLI, Docker ni `psql` en la máquina de desarrollo: las migraciones de `supabase/migrations/` se aplicaron y probaron con el conector MCP de Supabase (`apply_migration`, `execute_sql`, `get_advisors`). Una migración ya aplicada nunca se edita; una corrección es una migración nueva.
- Migraciones: `sync_functions` (`sync_guard`, `assert_same_owner`), `core_tables`, `core_tables_hardening`, `loans_tables`, `savings_cards_purchases`, `delete_my_account`, `lock_rls_auto_enable`, `server_now` (parte 2), `bug_reports` (reportes anónimos, 2026-12-22; ver `docs/superpowers/specs/2026-12-22-bug-report-design.md`).
- Versiones en el servidor (aplicadas por MCP, así que difieren de la marca de tiempo del archivo; se corresponden por nombre):

  | Nombre | Archivo local | Versión en el servidor |
  |---|---|---|
  | `sync_functions` | `20261213000100` | `20261213195120` |
  | `core_tables` | `20261213000200` | `20261213195325` |
  | `core_tables_hardening` | `20261213000250` | `20261213201829` |
  | `loans_tables` | `20261213000300` | `20261213205805` |
  | `savings_cards_purchases` | `20261213000400` | `20261213210355` |
  | `delete_my_account` | `20261213000500` | `20261213211748` |
  | `lock_rls_auto_enable` | `20261213000510` | `20261213211914` |
| `server_now` | `20261215000100` | aplicada el 2026-12-19; la versión del servidor se ve en el panel (se corresponde por nombre) |
| `bug_reports` | `20261222000100` | `20261222040530` (aplicada el 2026-12-22; prueba `supabase/tests/bug_report_test.sql` en verde; los avisos de Supabase sobre RLS sin políticas y función `security definer` ejecutable por `anon` son a propósito) |
| `recurring_notice_minute` | `20261227000100` | `20261227021154` (aplicada el 2026-12-26, antes de publicar la 0.9.5; una versión anterior no borra la hora guardada) |
| `server_limits` | `20261227000200` | `20261227051203` (aplicada el 2026-12-27; prueba `supabase/tests/limits_test.sql` en verde) |
| `bug_report_daily_cap` | `20261227000300` | `20261227164821` (aplicada el 2026-12-27; pruebas `supabase/tests/limits_test.sql` y `supabase/tests/bug_report_test.sql` en verde) |
| `user_settings_appearance` | `20261227000400` | `20261227215223` (aplicada el 2026-12-27, antes de publicar la 0.9.11; una versión anterior no borra el aspecto guardado) |

  Si se adopta la CLI de Supabase más adelante, hay que alinear el historial con `supabase migration repair`.
- Cliente: `SUPABASE_URL` y `SUPABASE_ANON_KEY` vía `--dart-define-from-file=env/dev.json` (`env/*.json` ignorados; `env/example.json` versionado con claves vacías). Con alguno vacío (`cloudEnabled == false`), la app arranca en Modo Solo Local, sin puerta de entrada, sin aviso de conexión, sin sección Cuenta ni rutas `/welcome`; ese modo queda solo para desarrollo y tests. Pasos de configuración: `docs/SUPABASE_SETUP.md`.

### 5.1 Principios
- Mismo esquema que Drift, columnas en `snake_case`, tipos de §4. Migraciones SQL versionadas en `supabase/migrations/` (explícitas por tabla). Únicas excepciones de SQL dinámico: las funciones genéricas `assert_same_owner` (§5.3) y `limit_rows_per_user`; sus identificadores quedan fijos al crear cada trigger y nunca recibe texto del usuario.
- Validación servidor con `CHECK` (enums, `amount_minor > 0`, `currency_code ~ '^[A-Z]{3}$'`, longitudes de texto, `abs(amount) <= 10^15`).
- Límites por cuenta (`server_limits`): cada tabla sincronizable admite un máximo de filas, contando las borradas (100 000 movimientos, 200 000 etiquetas de movimientos, entre 2000 y 50 000 en el resto). Al pasarse, el servidor responde 23514 `row_limit_reached`: la fila queda rechazada y visible en el estado de sincronización, y lo ya guardado se puede seguir editando. Los reportes de problemas se guardan 45 días y se aceptan 60 por hora y 100 cada 24 horas como máximo (`bug_report_daily_cap`), así que nunca pasan de 4500.
- FKs con `on delete restrict` (el cliente nunca borra físicamente).
- Cliente usa solo la clave **anon/publishable**. Es pública por diseño; la protección real es RLS.

### 5.2 Trigger de sync y LWW (aplicado a cada tabla)

```sql
create or replace function public.sync_guard()
returns trigger language plpgsql security invoker as $$
begin
  if tg_op = 'UPDATE' then
    -- Last-write-wins: ignora escrituras más antiguas que la versión del servidor
    if new.updated_at < old.updated_at then
      return null;
    end if;
    -- Inmutables
    new.id := old.id;
    new.user_id := old.user_id;
    new.created_at := old.created_at;
  end if;
  new.server_updated_at := now();
  return new;
end $$;

create trigger trg_transactions_sync before insert or update on public.transactions
  for each row execute function public.sync_guard();
```

### 5.3 RLS (patrón idéntico en todas las tablas sincronizables)

```sql
alter table public.transactions enable row level security;
alter table public.transactions force row level security;

create policy transactions_select on public.transactions
  for select to authenticated using ((select auth.uid()) = user_id);
create policy transactions_insert on public.transactions
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy transactions_update on public.transactions
  for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);
-- Sin política DELETE: el borrado es lógico (deleted_at).

revoke all on public.transactions from anon;
```

Endurecimiento adicional (migración `core_tables_hardening` y siguientes): `authenticated` no tiene DELETE, TRUNCATE, REFERENCES ni TRIGGER sobre las 23 tablas, y todos los índices únicos empiezan por `user_id`.

Tablas que reciben este bloque explícito: `user_settings`, `accounts`, `categories`, `income_sources`, `counterparties`, `tags`, `transaction_tags`, `transactions`, `exchange_rates`, `savings_profiles`, `savings_rates`, `savings_goals`, `goal_contributions`, `loans`, `loan_installments`, `loan_payments`, `loan_rate_changes`, `loan_insurances`, `loan_guarantees`, `recurring_rules`, `couriers`, `online_purchases`, `card_statement_notes`.

Integridad entre usuarios: un trigger `assert_same_owner` verifica que cada FK (`account_id`, `to_account_id`, `category_id`, …) apunta a una fila con el mismo `user_id`, para que nadie enlace filas ajenas adivinando UUIDs. Es una función genérica de trigger: recibe pares (columna, tabla) en `TG_ARGV` y usa `EXECUTE format('... %I.%I ...') USING` (identificadores fijos al crear el trigger, valores por `USING`).

Verificación: `supabase/tests/isolation_test.sql` (dos usuarios simulados con `set local role authenticated` y claims JWT; ver `supabase/tests/README.md`) comprueba que A no puede leer/escribir filas de B en las 23 tablas, que `anon` no ve nada y que `delete_my_account()` borra solo lo de A. Un test Dart (`test/supabase/schema_parity_test.dart`) comprueba la paridad entre las migraciones y `lib/core/db/tables.dart`.

### 5.5 Cuentas: OTP, Gmail y `delete_my_account`
- **Login**: OTP de 6 dígitos por correo (`signInWithOtp` + `verifyOTP` tipo email). Sin contraseña y sin enlace mágico. El login no tiene flujo de redirección: el cliente nunca acepta una sesión desde una URL (`detectSessionInUri: false`). El tipo de flujo de auth es el del paquete por defecto (PKCE); no se cambia. Si más adelante hubiera un flujo con redirección, usará PKCE.
- **Plantillas**: como se llama `signInWithOtp` con `shouldCreateUser: true`, un correo nuevo recibe la plantilla "Confirm signup" y uno ya registrado la "Magic Link"; ambas deben mostrar `{{ .Token }}` (ver `docs/SUPABASE_SETUP.md` §3).
- **Correo**: el SMTP integrado de Supabase tiene un límite muy bajo; se configura SMTP personalizado de Gmail (host `smtp.gmail.com`, puerto 465, ~500 correos/día) y las plantillas «Magic Link» y «Confirm signup» con `{{ .Token }}`, longitud de código 6. La contraseña de aplicación la escribe el usuario en el panel; nunca va en el repo. Detalle en `docs/SUPABASE_SETUP.md`.
- **Sesión**: `flutter_secure_storage` en Android/Windows, almacenamiento por defecto del SDK en Web; se restaura antes del primer frame. Una sesión guardada ilegible o rechazada deja la app en estado local sin error visible.
- **Cerrar sesión** conserva los datos locales. El `user_id` local no se toca en la parte 1. Al cerrar sesión o borrar la cuenta, la puerta lleva a Bienvenida.
- **Puerta de entrada** (solo con `cloudEnabled == true`): el router redirige toda ruta a `/welcome` si no hay sesión, y `/welcome…` a `/` si la hay. El estado se lee síncrono de `AuthRepository.current` (el primer frame ya decide bien) y el router se refresca con cada cambio de `authStateProvider`. Con sesión guardada la app entra directo a Inicio aunque no haya conexión; el primer uso requiere internet e iniciar sesión.
- **Rutas** (fuera del shell, sin barra de navegación): `/welcome` (logo, "Iniciar sesión", "Crear cuenta"), `/welcome/sign-in`, `/welcome/sign-up` y `/welcome/code` (6 dígitos, reutilizada para ambos modos; reenviar usa el mismo modo). El correo y el modo viajan en `extra` de go_router, nunca en la URL; sin `extra` se vuelve a `/welcome`. Ya no existen `/more/account/email` ni `/more/account/code`. Más > Cuenta solo muestra el correo, "Cerrar sesión" y "Borrar cuenta".
- **Espera entre códigos**: el servidor deja pedir uno por correo cada 60 s. `requestCode` recuerda el último: pedirlo otra vez antes de tiempo (salir de la pantalla y volver a poner el correo) lleva al código ya enviado, con lo que falte de la cuenta atrás, en vez de a «Demasiados intentos». Si la app lo olvidó al reiniciar, vale la espera que diga el servidor. Un código ya usado no se ofrece otra vez.
- **Iniciar sesión vs. crear cuenta**: iniciar sesión envía el OTP con `shouldCreateUser: false`; si el correo no tiene cuenta se muestra "No encontramos una cuenta con ese correo" con botón "Crear cuenta" (lleva a crear cuenta con el correo ya escrito). Crear cuenta usa `shouldCreateUser: true`; si el correo ya existía, el código igual deja entrar. Riesgo aceptado: ese mensaje revela si un correo está registrado (enumeración); se acepta por usabilidad y el límite de envíos de Supabase lo frena. Sin conexión, el envío falla con `NetworkFailure`.
- **Aviso sin conexión**: `ConnectivityMonitor` (core, Dart puro + `Timer`) ejecuta una sonda inyectada al arrancar, cada 60 s con conexión, cada 15 s sin ella y bajo demanda (`checkNow`, al volver la app a primer plano); emite `bool` solo al cambiar. La sonda de Supabase es `from('accounts').select('id').limit(1)` con límite de 5 s: cualquier respuesta del servidor (incluso un `PostgrestException`, p. ej. sin sesión) cuenta como conexión; error de transporte o tiempo agotado, como sin conexión. No se usa `connectivity_plus`. `OfflineBanner` va arriba de toda la app (también en Bienvenida), solo con nube configurada, en color de alerta (ámbar) con icono `cloud_off` y el texto "Sin conexión. Tus datos se guardan en este dispositivo y se subirán cuando vuelva la conexión." La subida la hace el motor de sincronización (§6.2).
- **Logo**: `assets/branding/logo_app.png` (768 px) se muestra en Bienvenida; en tema oscuro, `logo_app_dark.png`. El icono de app (Android, Windows y Web) se genera desde `assets/branding/`. Los colores que se pueden elegir están en §8.1.
- **`delete_my_account()`**: función `SECURITY DEFINER` (`search_path` fijo) que borra en orden de dependencias todas las filas del `auth.uid()` en las 23 tablas y luego el usuario de `auth.users`. `EXECUTE` solo para `authenticated`; sin `sub` en el JWT lanza 42501.
  - El advisor de Supabase emite el WARN 0029 (función `SECURITY DEFINER` ejecutable por `authenticated`). **Es intencional**: la cuenta se borra desde el cliente autenticado y no hay otra vía (sin `service_role` en el cliente). No "arreglarlo".
  - Al añadir una tabla sincronizable: nueva migración que reemplace `delete_my_account`, actualizar los arrays del test de aislamiento y el test de paridad.
- `rls_auto_enable()` (helper de event trigger preexistente del proyecto) tenía `EXECUTE` para public/anon/authenticated; la migración `lock_rls_auto_enable` lo revocó.
- **Notas de la parte 1 para sync**: (1) *Resuelto en la parte 2:* las cuotas de préstamo tienen `id` determinista (UUID v5 de `"installment:<loanId>:<seq>"`); regenerar el calendario actualiza en su lugar y marca tombstone las cuotas sobrantes, así el único `(user_id, loan_id, seq)` del servidor no choca y no hace falta índice parcial. La migración local v7 re-clava las cuotas existentes (y `loan_payments.installment_id`); una cuota borrada que compartía `seq` con una viva recibe `id` v5 de `"installment-retired:<id viejo>"`; (2) `sync_guard` fija `server_updated_at = now()` (inicio de la transacción), así que el pull necesita la ventana de seguridad de §6.2; (3) la PK global funciona como oráculo de existencia (un insert con UUID ajeno falla distinto); riesgo bajo con UUIDv7.

### 5.4 Límites de la capa gratuita (a tener en cuenta)
500 MB de DB, 2 proyectos activos, el proyecto se **pausa tras 7 días sin actividad** (se reactiva desde el panel; los datos locales siguen funcionando), Realtime con cuota de conexiones/mensajes. El diseño no depende de Realtime para ser correcto.

---

## 6. Motor de sincronización y seguridad local

### 6.1 Modos
Parte 1 (servidor y cuentas): puerta de entrada (Bienvenida, ver §5.5), inicio/cierre de sesión y borrado de cuenta. Parte 2 (sync): base local por cuenta, adopción de datos y motor de sync (abajo). Bloqueo y privacidad (parte 3): §6.4. Endurecimiento (parte 4): §6.4, §6.5 y §9. Las cuatro partes están publicadas.

- **Modo Solo Local** (sin cuenta): `user_id = null`, sin red. Con la nube configurada ya no es accesible para el usuario (la puerta exige iniciar sesión); queda solo para desarrollo y tests, sin claves en `env/*.json`.
- **Activar nube**: el usuario inicia sesión → se ofrece "subir mis datos locales a esta cuenta". Se asigna `user_id` a todas las filas, `sync_state = 1`, y se hace el primer push. Si la cuenta ya tiene datos de otro dispositivo, los UUID permiten fusionar sin colisiones; duplicados semánticos (misma cuenta creada en 2 equipos) se muestran para fusión manual.
- **Base por cuenta (parte 2)**: cada cuenta tiene su propia base local `finan_<userId>`; cerrar sesión no mezcla datos entre cuentas y al volver se abre sin conexión. Sin nube configurada se usa `finan`. Si la nube está configurada pero no pudo arrancar, la app no abre ninguna base: muestra una pantalla para reintentar (`AppStart`). El arranque no necesita al servidor: sin conexión y con sesión guardada (aunque el token haya vencido) se entra con normalidad.
- **Adopción en el primer inicio de sesión de un dispositivo**: cuenta vacía en la nube sube lo que el dispositivo tiene (la base heredada `finan` se copia a `finan_<userId>`, una sola vez); cuenta con datos baja lo de la nube sin seed (las categorías llegan de la nube, no se duplican); si el dispositivo tenía datos en `finan` sin adoptar, se quedan ahí y se dice en una línea al terminar la descarga. Sin conexión no se puede decidir: se pide conexión.
- **Cerrar sesión**: el diálogo ofrece la casilla "Borrar también los datos de este dispositivo", desmarcada en Android y Windows (se conserva la base de la cuenta) y marcada en la Web desde el 2026-12-31 (el navegador puede ser de un equipo compartido y los datos quedan sin cifrar), con aviso si hay cambios sin subir o rechazados por el servidor (o si no se pudieron contar). Un borrado local que falla se avisa, se anota en el dispositivo y se reintenta al abrir la app; si la cuenta vuelve a entrar antes, se cancela. (Parte 1: solo conserva.)
- **Borrado de la base original `finan`** (decisión del usuario, 2026-12-20): se borra junto con `finan_<userId>` solo en dos casos, cerrar sesión con la casilla marcada y eliminar la cuenta desde este dispositivo, y solo si la adoptó esa misma cuenta (la marca se escribe cuando la copia ya está completa). No se borra si nadie la adoptó, si la adoptó otra cuenta o en "cuenta borrada desde otro dispositivo". Si no se puede leer quién la adoptó, no se borra nada y se avisa. La marca de adopción se conserva, así nadie adopta una `finan` vacía. Un borrado fallido se recuerda y se reintenta igual que el de la base de la cuenta.
- **Avisos del sistema**: al terminar la sesión (cerrarla, eliminar la cuenta o cuenta inexistente) se cancelan todos los avisos programados; los de la cuenta siguiente se programan cuando corre su generador.
- **Cuenta borrada desde otro dispositivo**: si el servidor indica que el usuario ya no existe (la sesión no se puede renovar por usuario inexistente), la app cierra la sesión y borra `finan_<userId>` del dispositivo. El SDK descarta la sesión sin decir el motivo cuando el servidor rechaza la renovación, así que la app pregunta entonces por el usuario (`getUser` con el último token): solo `user_not_found` borra. Un fallo de red, un token vencido o `refresh_token_not_found` nunca disparan el borrado.
- **Límites conocidos**: (1) si la cuenta se borra en otro dispositivo mientras este estuvo apagado más que la vida del token de acceso (~1 h), el servidor solo devuelve códigos ambiguos y la base local se conserva; (2) un dispositivo cuyo almacén seguro no se puede leer no termina la preparación de la cuenta: puede reintentar o cerrar sesión.

### 6.2 Ciclo de sync (incremental, idempotente)
1. **Push**: por tabla en orden de dependencias (settings → accounts → categories → … → transactions → tablas de enlace), lotes de ≤ 200 filas con `sync_state = 1`, `upsert` por `id`. El trigger LWW descarta escrituras más viejas. Tras éxito, `sync_state = 0` solo si `updated_at` local no cambió durante el envío.
2. **Pull** (por tabla, padres antes que hijos): paginación keyset por `(server_updated_at, id)` ascendente, páginas de 500. El ciclo arranca en `(cursor_us − 5 s, '')`: la ventana de solape (solo en el punto de partida de cada ciclo) cubre transacciones concurrentes que hicieron commit tarde en el servidor. Las páginas siguientes continúan desde el `(server_updated_at, id)` exacto de la última fila recibida; una tabla termina cuando una página trae menos de 500 filas. Upsert local aplicando LWW por `updated_at`; filas locales con `sync_state = 1` y `updated_at` mayor se conservan y se vuelven a subir. Las filas bajadas se guardan con `sync_state = 0` y su `server_updated_at` (ms), directo en la base (sin pasar por repositorios, así no se marcan pendientes).
   - **Hijos antes que su padre**: cada página se escribe en una transacción con `PRAGMA defer_foreign_keys = ON` (un padre de la misma página basta). Una fila cuyo padre aún no está en la base local (padre en una página posterior, p. ej. una categoría madre editada después que su hija, o un padre creado en el servidor después de bajar su tabla) se retiene en memoria y se reintenta con cada página siguiente de la tabla. El cursor nunca pasa una fila retenida: si la tabla termina con filas retenidas, el ciclo siguiente las vuelve a leer. No se pierde ninguna.
   - Tras bajar `loan_installments`: las cuotas vivas con `seq` mayor que `term_count` de su préstamo quedan tombstone (pendientes de subir).
   - Tras bajar `loan_payments`: el pago automático de una cuota de tarjeta se anula (tombstone, con sus movimientos) si otro dispositivo también la pagó a mano y entre los dos pasan del total de la cuota, si el usuario deshizo ese cobro, o si se borró el plan. Los pagos hechos a mano nunca se tocan.
3. Actualizar `sync_cursors` con el `(server_updated_at, id)` de la última fila ya guardada, en la misma transacción que la página; un fallo nunca deja el cursor por delante de filas no guardadas.
   - **Claves naturales (gana el servidor)**: si el push recibe violación de unicidad (23505) o el pull trae una fila que choca con una local de otro `id` por clave natural, la fila local se marca tombstone, sus referencias se re-apuntan a la del servidor y se guarda la del servidor. En las claves cuyo índice único del servidor incluye tombstones (`user_settings`, ocurrencia de recurrencia, `(loan_id, seq)` de cuotas) la perdedora nunca llegó al servidor y un tombstone con la misma clave no podría guardarse ni subirse: si la fila del servidor aún no está en local, la perdedora toma su `id` (re-clave, sin borrar) y se sobrescribe con la versión del servidor; si ya está, la perdedora queda como tombstone solo local (`sync_state = 0`) con sus columnas de clave anulables vaciadas. Excepción: el enlace de un gasto a una compra en línea (`linkNaturalKeys`); un gasto que el servidor ya conoce solo pierde el enlace, nunca se borra. Una perdedora ya sincronizada no se sube: su versión nueva del servidor viene en camino. Es un camino esperado, no un error (`sync_state = 2` queda solo para rechazos de validación). Cada petición tiene un límite de 60 s, que cuenta como fallo de red. Donde la fila nace de una regla, los `id` son deterministas (UUID v5 en `core/utils/deterministic_ids.dart`): ocurrencias de recurrencias, cuotas, pagos automáticos de cuotas de tarjeta y sus movimientos, `user_settings`, y las categorías de la semilla y las que crea la app.
   - **Lo que genera la app nunca pisa al usuario** (`GeneratedStamp`): ocurrencias, pagos automáticos y cuotas de préstamos a solo interés no se sellan con "ahora", sino con el inicio de su fecha de vencimiento (en la primera zona horaria, UTC+14) o con el sello de la regla o préstamo de origen, el menor de los dos. Avanzar una regla o tocar un préstamo suma 1 a su propio sello. Un dispositivo atrasado que genera tarde pierde así contra cualquier edición, deshacer o borrado. Un pago automático que el usuario deshizo no se repite, salvo que después edite el plan: la edición lo marca (el pago borrado deja de nombrar sus movimientos) y el siguiente usa el próximo `id` de la serie de esa cuota. "Registrar" a mano es una edición del usuario y lleva el sello normal. Al volver a primer plano, los generadores esperan a que termine el ciclo de sync de ese momento (30 s como máximo; sin conexión generan igual).
4. **Disparadores (definitivos)**: al abrir la app con sesión, al volver a primer plano, 3 s después del último cambio local (debounce), cada 30 s solo en primer plano, al recuperar el foco la ventana y cuando `ConnectivityMonitor` pasa a "con conexión" (30 s y foco desde el 2026-12-31: con 5 min, lo hecho en otro equipo tardaba en verse). Nunca en segundo plano; Realtime no se usa. Backoff exponencial ante error (máx. 5 min). Un solo ciclo a la vez.
5. **Conflictos**: LWW por fila con `updated_at` (cliente). Tombstone gana si su `updated_at` es mayor. Para mitigar relojes desfasados se guarda `clock_skew` = hora servidor − hora local (obtenido en cada ciclo con la función RPC `server_now()`, que devuelve ms y solo es ejecutable por `authenticated`) y se corrige `updated_at` al escribir: `Clock.nowUtcMs()` (el reloj de todos los repositorios) suma el desfase de `clockSkewProvider`. El motor mide el desfase en el punto medio del viaje de ida y vuelta (`servidor − (t0 + t1) / 2`). Los sellos son **monótonos**: `max(dispositivo + desfase, último sello + 1)`, así que un desfase nuevo, un cambio manual de hora o NTP nunca producen un `updated_at` menor que una edición anterior (que `sync_guard` descartaría). Los sellos recibidos en el pull también suben la marca: editar una fila de un dispositivo con el reloj adelantado siempre la supera. La marca más alta (`sync.stamp_hwm_ms`) se guarda en `app_meta` antes de cada lote de subida y al final del ciclo; desfase y marca se restauran en el `beforeOpen` de la base de la cuenta, antes de cualquier sentencia, sin pisar un desfase ya medido. `Clock.now()` (fechas locales) no se corrige.
   - **Escritura descartada por vieja**: el upsert pide `select('id')`; una fila enviada que no vuelve fue descartada por `sync_guard` (`PushStale`). El motor trae la fila del servidor (`fetchById`) y la guarda como sincronizada: el dispositivo converge al ganador LWW del servidor aunque esa versión ya esté detrás del cursor.
   - Préstamos importados de un respaldo (§9, R30): cuando el préstamo del respaldo gana, sus cuotas, pagos y movimientos con `loan_id` se escriben conservando el `updated_at` que traen, que puede ser **anterior** al de las filas locales (o del servidor) que reemplazan; las filas locales perdedoras quedan como tombstones con `updated_at` = hora de la importación. Con LWW por fila en el servidor, esas filas forzadas perderían frente a versiones más nuevas ya subidas y el préstamo quedaría mezclado. La Fase 4 debe tenerlo en cuenta (p. ej. re-sellar `updated_at` de las filas forzadas al importar, o resolver el préstamo como un agregado por el `updated_at` de su fila `loans`) antes de activar la sincronización.
6. Los saldos nunca se sincronizan: se derivan de las transacciones, así que no hay conflictos de saldo.

### 6.3 Almacenamiento seguro por plataforma
- **Android**: `flutter_secure_storage` (Keystore). Sesión Supabase persistida a través de un `LocalStorage` personalizado que usa secure storage.
- **Windows**: `flutter_secure_storage` (DPAPI, ligado al usuario de Windows).
- **Firma de release (Android)**: `android/app/build.gradle.kts` lee `android/key.properties` (en `.gitignore`), que apunta a un keystore guardado fuera del repositorio. El keystore debe respaldarse y nunca versionarse; sin `key.properties`, las builds release caen a las claves de debug.
- **Web**: no existe almacén seguro real en el navegador. Medidas: la sesión Supabase usa el almacenamiento por defecto del SDK (flujo PKCE por defecto del paquete, sin aceptar sesión desde la URL) y refresh tokens rotativos. Se documenta al usuario.

### 6.4 Bloqueo y privacidad
- Diseño completo: `docs/superpowers/specs/2026-12-20-phase4-part3-app-lock-design.md`. Código en `lib/features/app_lock/` y `lib/core/privacy/`.
- PIN opcional de 6 dígitos, por cuenta y dispositivo, en un solo registro de `flutter_secure_storage`. Hash Argon2id (8 MiB, 2 pasadas, sal de 16 bytes), con sus parámetros guardados al lado. Protege la pantalla, no los archivos.
- Cinco fallos seguidos sin espera; después 30 s, 1 min, 5 min, 15 min y 1 h. El intento se guarda antes de comprobar el PIN; si no se puede guardar, no se comprueba. Adelantar el reloj salta la espera: aceptado.
- `AppLockGate` envuelve toda la app en el `builder` de `MaterialApp.router`. El registro se lee en `bootstrap`, antes del primer fotograma. Si no se puede leer, la app queda bloqueada. Una segunda clave (`finan.app_lock.on`) recuerda que hay un PIN: en Android el plugin borra un valor que no puede descifrar y responde vacío, y sin esa marca un PIN dañado parecería «sin PIN». Si el dispositivo pierde todas las claves a la vez, se pierde también la sesión y hay que entrar con el código del correo.
- Con PIN puesto, eliminar la cuenta y exportar datos (los dos respaldos y el CSV) lo piden otra vez (`confirmCurrentPin`). Sin PIN no se pide nada más.
- PIN olvidado: código al correo de la cuenta en sesión (`requestIdentityCode` / `confirmIdentity`, que no cambian el estado de la sesión). Cerrar sesión o eliminar la cuenta borra el PIN.
- Biometría (`local_auth`) solo en Android, como atajo al PIN. Sin Windows Hello.
- Auto-bloqueo al salir (al momento, 1, 5 o 15 min) y, en Windows y Web, tras 5 min sin uso. En Windows y Web el contenido se tapa al perder el foco (se puede apagar).
- Android: vista previa en recientes oculta siempre (`MainActivity.kt`). En Android 13+ «Impedir capturas» activa `FLAG_SECURE`; en versiones anteriores siempre está activo.
- Modo privacidad: un toque oculta todos los montos (`AmountText` muestra `••••`) y se recuerda por dispositivo. Con él o con el PIN activos, los avisos del sistema van sin montos.
- La DB local no se cifra (decisión de Eduardo, 2026-12-20): Android ya aísla los datos de cada app y una clave perdida haría perder lo no sincronizado. Si se retoma, `sqlite3` ya trae SQLite3 Multiple Ciphers y `sqlite3mc.wasm` para Web, sin paquetes nuevos.
- Android excluye todos los datos de la copia automática y del traspaso entre teléfonos (`allowBackup="false"`, `res/xml/data_extraction_rules.xml`). Los datos pasan a otro teléfono con la cuenta o con un respaldo.

### 6.5 Superficie Web
- CSP en `web/index.html`: `default-src 'self'`; scripts solo propios más `'wasm-unsafe-eval'` (sin `'unsafe-eval'` ni scripts incrustados); estilos incrustados permitidos (Flutter); `connect-src` el propio sitio, el proyecto propio de Supabase (`https://` y `wss://qzwlixitfherrdesthan.supabase.co`, no `*.supabase.co`: otro proyecto serviría para sacar datos; si cambia `SUPABASE_URL`, se cambia también aquí) y `fonts.gstatic.com`, de donde Flutter baja los signos que Inter no tiene. Verificada en Chrome el 2026-12-20 sin violaciones.
- Compilar con `flutter build web --no-web-resources-cdn`: el motor gráfico se sirve desde el propio sitio. Las cabeceras del sitio publicado están en `web/_headers`: nadie puede incrustar la página ni leer sus archivos desde otro sitio, solo HTTPS, sin `Referer`, y sin cámara, micrófono ni ubicación.
- **Borrar los datos del navegador** (al cerrar sesión o eliminar la cuenta): primero se vacían las tablas con `PRAGMA secure_delete` y `VACUUM`, para que no quede texto legible en el archivo, y después se elimina la base si está en OPFS (lo normal). Si no se puede, o si está en IndexedDB, lo que queda es una base vacía: en IndexedDB el navegador retiene la eliminación mientras otra pestaña la tenga abierta. Una eliminación empezada siempre se espera, para que nunca termine sobre una base que la cuenta volvió a abrir. Comprobado en Chrome el 2026-12-31 con las dos formas de guardar.
- Flutter renderiza en canvas; aun así: prohibido `HtmlElementView` con contenido de usuario, prohibido `innerHTML`, enlaces externos solo `https:` validados.
- OPFS de `sqlite3.wasm` requiere cabeceras COOP/COEP; sin ellas `drift` cae a IndexedDB (funciona, algo más lento). Hosting gratuito recomendado: Cloudflare Pages (permite `_headers`).

### 6.6 Errores y logs
- `AppLogger` con niveles; en release solo `warning`+ y sin datos sensibles (redactor que elimina montos, emails, tokens, números largos).
- `FlutterError.onError` y `PlatformDispatcher.instance.onError` capturan y muestran mensajes genéricos al usuario. Nunca se muestra un stack trace en UI.

---

## 7. Captura de movimientos (Fase 5)

### 7.1 Flujo general

```
 Fuentes                  Extracción                       Validación              Destino
 ─────────                ───────────                      ──────────              ───────
 Compartir (A)    ┐
 Captura (A/W/Web)┤
 Pegar texto      ├──► Parser local (regex/reglas) ────► Validador de esquema ──► pending_items
 Notificación (A) ┘                                          (Dart, estricto)        (bandeja)
                                                                                         │
                                                                                         ▼
                                                              Usuario aprueba / edita / descarta
                                                                                         │
                                                                                         ▼
                                                                                   transactions
```

Ningún camino escribe en `transactions` sin pasar por la bandeja y una acción explícita del usuario.

### 7.2 Compartir y capturas (parte 3)
- **Compartir (Android)**: otra app comparte texto o una imagen a Finan (`ShareReceiverActivity`, sin interfaz) y llega a «Pegar alerta» por `extra` de go_router, nunca por la URL, cuando la app ya está lista y desbloqueada.
- **Captura (Android, Windows, Web)**: botón «Leer de una captura» en «Pegar alerta». La imagen se lee en el dispositivo (ML Kit, `Windows.Media.Ocr`, Tesseract.js) y el texto reemplaza al del campo; la persona lo revisa y toca «Leer». Nada crea un pendiente sin ese toque.
- **Tabla de una captura** (parte 4): los dos caminos de capturas (botón y compartir) usan `readLines`, y `AlertImageText` arma con la posición de las líneas la tabla de movimientos del Popular: una línea de encabezados y una por movimiento, separadas con `|`, con las celdas partidas unidas. Necesita sus cinco encabezados (`Monto`, `Moneda`, `Fecha`, `Comercio`, `Estatus`). Sin ellos, el texto queda como se leyó; pasa, por ejemplo, si el lector los junta en una línea (posible en Web). También queda igual si una línea de la tabla cruza columnas, aunque antes se separan la fecha o el estatus que vengan pegados. La tabla termina en una frase de cierre. Después de un movimiento, también la terminan un hueco de más de tres alturas de encabezado, una línea sobre tres o más encabezados y un segundo encabezado (dos o más de sus palabras a la misma altura). En Web la imagen se reduce a 2400 px de largo sin bajar el lado corto de 1080 px, con tope de 15 500 px.
- Ni la imagen ni el texto se guardan en base, archivos ni logs. Límite de imagen: 10 MB; el texto se recorta a 10 000 caracteres.
- **Escanear factura (gasto nuevo)**: el mismo lector, con `readLines` (líneas con posición), llena monto, fecha y comercio en el formulario; nada se guarda sin tocar «Guardar». En Android la foto se toma con la app de cámara (`finan/camera`, sin permiso `CAMERA`) y se borra al leerla. Diseño: `docs/superpowers/specs/2026-12-22-receipt-scan-design.md`.
- **Gmail con OAuth, descartado (2026-12-22)**: `gmail.readonly` es un scope *restringido* de Google. Gratis solo funciona con la app en modo "Testing" (hasta 100 usuarios; los tokens caducan cada 7 días y hay que reconectar), y publicarla exige verificación de Google y una auditoría de seguridad de pago. Compartir y capturas dan el mismo resultado sin cuenta de Google ni costo. Detalle y alternativas en `docs/superpowers/specs/2026-12-22-phase5-part3-share-and-screenshot-design.md`.

### 7.3 Parser local determinista
- Interfaz `BankAlertParser { bool canParse(Source s); ParsedDraft? parse(String text); }`.
- Un parser por banco/formato (reglas + regex con anclas, sin backtracking catastrófico; tamaño máximo de entrada 20 KB).
- Extrae: monto (como texto → `MoneyParser`), moneda, fecha, comercio, últimos 4 dígitos (para mapear a cuenta) y tipo (consumo/abono).
- Últimos 4 dígitos (parte 4): «terminada 4321», «ending in 4321», `*4321`, `...4321`, `x4321`, «cuenta 4321» o «tarjeta 4321». Si aparecen dos terminaciones distintas, queda vacío.
- Fechas: `AAAA-MM-DD`, `D/M/AAAA`, `D/M/AA` y meses escritos en español o inglés, con año.
- Comercio en el lector general: el nombre en mayúsculas después de `en` se lee como antes; `Comercio:`, `at` y «pago de servicio» son nuevos. Desde la 0.9.3 también se lee un nombre con iniciales en mayúscula después de `en` («en Tienda Ejemplo»), si en su frase hay antes una compra, un pago o un monto, y la alerta no es un ingreso ni un retiro. Una lista corta descarta lugares, bancos, canales, monedas y meses. Ante la duda, o si va todo en minúsculas, queda vacío.
- Balance (0.9.3): un monto es balance si «balance», «saldo» o «disponible» está a menos de 30 caracteres antes, salvo que solo esté en la frase anterior y la del monto nombre un movimiento; en los montos escritos «500 pesos» o «500.00 DOP», además, su frase no puede nombrar un movimiento. Más lejos, solo si el texto lo dice claramente («el balance de su cuenta … es RD$…», «tiene RD$… disponibles») y no nombra ningún movimiento de una lista fija. Perder un movimiento es peor que tomar un balance por gasto, así que cualquier otra redacción se conserva como movimiento. Un texto que solo trae balances no es una alerta.
- Tests con fixtures **sintéticos** (nunca correos reales) en `test/fixtures/bank_alerts/`.
- Importador CSV con asistente de mapeo de columnas y deduplicación por `external_ref = sha256(fecha|monto|descripción|cuenta)`.

### 7.4 IA
- **Sin IA en la nube** (decisión definitiva del usuario, 2026-12-26): ni proveedores, ni claves de la persona, ni textos o montos enviados fuera del dispositivo para interpretarlos.
- Los valores `ai` de `transactions.origin` y `pending_items.source` se quedan en el esquema (migraciones ya publicadas) y no se usan.
- La IA que trae Chrome de escritorio se probó el 2026-12-27 y se descartó (decisión del usuario): completó 22 de 22 datos, pero inventó 8 comercios. Detalle: `docs/superpowers/specs/2026-12-26-phase5-part4-local-reading-design.md`.

### 7.5 Texto no confiable
1. El texto de una alerta, notificación o captura es **dato no confiable**: nunca es una instrucción ni ejecuta acciones.
2. Tamaño máximo de entrada y regex planas y acotadas.
3. **Validación estricta en Dart** del borrador (`PendingDraftCodec`): solo claves permitidas, tipos exactos, montos en rango y fechas reales. Si algo falla, el borrador se descarta sin registrar su contenido.
4. El resultado va a `pending_items` con su nivel de confianza. Solo aprobar crea una transacción.
   - **Categoría sugerida (0.9.2)**: solo en gastos con comercio (nunca por el nombre del canal). Se compara con la descripción y la contraparte de los gastos anteriores con categoría activa, sin distinguir mayúsculas ni espacios repetidos. Con uno o dos gastos de ese comercio se propone la categoría del más reciente (desde la 0.9.3), así una corrección cuenta enseguida; con más, la que aparece en al menos 2 de los 3 más recientes. Se guarda en el borrador y, si al mostrar o aprobar ya no es una categoría de gasto activa, cuenta como ninguna. Lo elegido en «Editar» manda, también «Sin categoría».
   - **Retiros**: son una transferencia del banco a una cuenta de efectivo, nunca un gasto. El destino es la única cuenta de efectivo activa en esa moneda o, si hay varias, la principal: la cuenta de efectivo con `sort_order = 1`, que se sincroniza como el resto de la cuenta. Dos principales a la vez cuentan como ninguna. Se calcula al mostrar y al aprobar, así que crear o elegir la cartera completa los retiros que esperaban. Sin cartera, la bandeja ofrece crearla; nunca aprueba sola. Si la alerta no trae los últimos 4 dígitos, el origen es la única «Cuenta bancaria» en esa moneda.
5. Los textos se muestran como texto plano (sin Markdown con enlaces ni HTML).

### 7.6 Asistente financiero
Resúmenes mensuales, detección de "fugas" (suscripciones olvidadas, gastos hormiga, subidas de precio) calculadas en el dispositivo con reglas, sin IA.

### 7.7 Notificaciones de Android (parte 2, opcional, apagada por defecto)
Diseño completo: `docs/superpowers/specs/2026-12-21-phase5-part2-android-notifications-design.md`.
- **Servicio nativo**: `NotificationListenerService` (Kotlin). Lee solo las apps elegidas por el usuario (sin `QUERY_ALL_PACKAGES`; sin `READ_SMS`: los SMS llegan como notificación de la app de mensajes). Ignora `ongoing`, resúmenes de grupo y las de Finan.
- **Filtros y privacidad**: descarta códigos de verificación (OTP), enmascara secuencias de 8+ dígitos (separadores espacio, guion, punto o barra; incluye fechas como 17/12/2026) dejando los últimos 4, recorta a 2 000 caracteres. Nada de texto, montos ni nombres de apps en logs.
- **Cola**: archivo privado de la app, tope 200 entradas y 30 días. Preferencias en `SharedPreferences` privadas.
- **Canal** `finan/notifications`: `status`, `openAccessSettings`, `listLaunchableApps`, `setConfig`, `drain`, `ack`, `clear`. `ack` solo después de guardar en la base.
- **Dart**: al iniciar y al volver a primer plano, `drain` → deduplicar por `processed_messages` → `AlertReaders.read` → borrador (`source = notification`) o «No la entendí» (`raw_text`, `PendingIssue.unreadable`, solo descartable o llenar a mano) o ignorar si no hay pista de dinero. Nunca crea transacciones: solo aprobar las crea.

---

## 8. Diseño visual

### 8.1 Tokens de color (iniciales; contraste verificado con herramienta en Fase 1)

| Token | Claro | Oscuro | Uso |
|---|---|---|---|
| `background` | `#F6F4EF` (hueso) | `#15191C` (carbón) | Fondo de app |
| `surface` | `#FCFBF8` | `#1C2125` | Tarjetas, hojas |
| `surfaceMuted` | `#EEEAE2` | `#252B30` | Campos, chips |
| `outline` | `#D8D2C7` | `#363E44` | Bordes de 1 px |
| `textPrimary` | `#1E2421` | `#E9E6E0` | |
| `textSecondary` | `#59605B` | `#A4AAA6` | |
| `income` | `#1E7355` | `#63C29C` | Ingresos (no cambia con el acento) |
| `accent` / `primary` | `#1E7355` | `#63C29C` | Botones, selección y foco; se elige en Apariencia |
| `expense` | `#B0503A` | `#E9967F` | Gastos |
| `savings` / `transfer` | `#3B587D` | `#93AED0` | Ahorros, transferencias |
| `warning` / `loan` | `#94600F` | `#E5B562` | Alertas, préstamos |
| `error` | `#A8322A` | `#F0A39B` | Errores de validación (distinto de gasto) |

**Apariencia** (pedido del usuario, 2026-12-27; `lib/features/appearance/`, Más > Configuración > Apariencia):
- **Color de la app**: 8 acentos (`FinanColors.accents`), cada uno con 4.5:1 como texto y como botón en claro y oscuro (test). Terracota y ámbar no se ofrecen porque significan gasto y alerta. Los colores con significado no cambian con el acento.
- **Categorías, cuentas y metas**: 20 colores (`FinanColors.paletteTokens`), con 3:1 como mínimo sobre las tarjetas, y 54 íconos (`AppIcons`). En la base se guarda el nombre; una versión anterior muestra un color desconocido como azul pizarra y un ícono desconocido como etiqueta.
- **Inicio**: qué tarjetas se ven y en qué orden (`HomeSection`). Desde 1024 dp Inicio es un tablero: resúmenes arriba (patrimonio, ingresos, gastos y por pagar en 7 días), gráfica de 6 meses y tabla en la columna ancha, y lo demás al lado. El orden vale dentro de cada columna, y una tarjeta oculta se lleva su resumen y su gráfica (`month`: ingresos, gastos y gráfica; `week`: por pagar).
- **Dónde se guarda** (desde la 0.9.11): el acento y las tarjetas van en `user_settings.appearance` (JSON, 2000 caracteres como máximo), así que se sincronizan y van en el respaldo, igual que el tema claro u oscuro. El JSON es dato no confiable: `Appearance.tryDecode` descarta lo que no entiende. Gana el último cambio, con la fila completa de ajustes.
- La clave `finan.appearance` del dispositivo es solo una copia para que el primer cuadro ya salga con el aspecto elegido. Si la cuenta no tiene aspecto guardado, se ve el del dispositivo y no se sube hasta el primer cambio, para que un equipo recién actualizado no pise a los demás.
- **Cuentas y metas**: ícono a elegir (`icon`; vacío = el del tipo de cuenta o la bandera). La clave antigua `christmas` se muestra como `party`.
- **Subcategorías**: color e ícono propios. Sin ícono y con el color inicial (`slate`), como se guardaban antes, se ven como su categoría (`shownCategory`). Al cambiar el color o el ícono de una categoría, la siguen las subcategorías que tenían el mismo.

Superficies planas con borde de 1 px y elevación mínima (0–1). Radios 12/16. Sin degradados.

### 8.2 Tipografía
Inter empaquetada. Escala: Display 32, Title 22/18, Body 15/14, Label 13/12. Todos los estilos de monto (`amountLarge`, `amountMedium`, `amountSmall`) con `FontFeature.tabularFigures()` y alineación a la derecha en listas y tablas.

### 8.3 Layout adaptativo
- Compacto (< 600 dp, Android): `NavigationBar` con 5 destinos (Inicio, Movimientos, Cuentas, Reportes, Más; "Planes" se suma en Fase 3), FAB "Nuevo movimiento", hojas inferiores para formularios, gestos de deslizar en filas (editar/borrar con deshacer).
- Navegación por pestañas (`lib/app/shell.dart`): tocar cualquier pestaña de la barra inferior o del riel abre esa pestaña siempre en su página de inicio (no se conserva pila por pestaña); salir de la app y volver conserva la pantalla actual.
- Medio (600–1023 dp): `NavigationRail`.
- Expandido (≥ 1024 dp, Windows/Web): barra lateral con siete secciones (Inicio, Movimientos, Cuentas, Reportes, Préstamos, Metas y Más), con ocultar montos y el estado de la sincronización siempre a la vista; lista y detalle lado a lado en Cuentas, Préstamos y Metas; formularios en una ventana centrada (`FormWindowPage`) que se cierra con su botón o `Esc`, no con un clic fuera; las rutas son las mismas que en el teléfono; tablas con columnas ordenables, atajos de teclado (`Ctrl+N` nuevo movimiento; `/` buscar en Movimientos, salvo mientras se escribe en un campo). En Movimientos: tabla paginada con columnas ordenables a partir de 1024 dp y panel de detalle a la derecha a partir de 1280 dp.

### 8.4 Formulario de movimiento
- **Transferencia vs. gasto**: el segmento "Transferencia" se muestra como **"Entre mis cuentas"** (solo en el formulario; el enum y los listados no cambian). Al elegirlo aparece el aviso "¿Le pagaste a alguien por transferencia? Regístralo como gasto." con el botón "Registrar como gasto", que cambia a Gasto con método "Transferencia bancaria" y conserva monto y cuenta origen. En Gasto con ese método, la contraparte se llama "Pagado a (opcional)" y bajo Descripción sale la ayuda "Por seguridad, anota solo los últimos 4 dígitos de la cuenta a la que transferiste."
- **Selector de categorías**: `CategoryPickerField` (icono, color y nombre de la elegida, o "Sin categoría") abre `showCategoryPicker`: hoja inferior (< 600 dp) o diálogo (≥ 600 dp) con buscador (sin distinguir mayúsculas ni tildes; filtra principales y subcategorías), hasta 6 recientes del tipo (de los últimos movimientos no borrados), cuadrícula de categorías principales (con subcategorías se despliegan como chips; el primero, "<Nombre> (general)", elige la principal) y "Sin categoría" al final. Cerrar sin elegir no cambia la selección. Solo en el formulario de movimiento; las reglas recurrentes conservan su desplegable.

---

### 8.5 Movimiento

- Duraciones y curva solo desde `Motion` (`lib/core/theme/motion.dart`): 180 ms al cambiar de pestaña, 260 ms para páginas y tarjetas, 600 ms para barras y montos. Sin rebotes ni efectos en bucle.
- Piezas: `Entrance` (aparece una vez), `Growing` y `GrowingProgressBar` (barras y gráfica mensual), `CountingAmount` (saldos), `TabFade` (pestañas) y `FadeRisePageTransitionsBuilder` (páginas en Windows y Linux; Android, iOS y macOS conservan la suya).
- `CountingAmount` interpola en enteros con `BigInt` y muestra el primer valor tal cual: abrir una pantalla nunca enseña un saldo falso.
- El reloj de una entrada arranca después de los primeros cuadros (`Motion.afterFirstFrames`): son los lentos, y si no la animación termina antes de verse. Las pestañas parten de semitransparente, nunca de vacío.
- Si el sistema pide quitar animaciones, las piezas propias muestran el resultado final. Los lectores de pantalla no leen los montos intermedios. Todo se puede tocar desde el primer cuadro.

## 9. Respaldo e importación (Fase 2)
- **JSON** (`JsonBackupService`): sobre versionado `{ "format": "finan-backup", "schemaVersion": n, "appVersion", "exportedAt", "baseCurrency", "tables": { … } }` con todas las filas de las tablas sincronizables, incluidos los registros borrados (tombstones). El `toJson()` de Drift garantiza que los nombres de campo coinciden con el esquema.
  - Validación: formato, versión, tamaño (≤ 20 MB, ≤ 500 000 filas), cada fila con `id` y `updatedAt`, monedas soportadas. Los `CHECK` y claves foráneas de la DB son la última barrera: cualquier violación aborta todo.
  - **Dueño de las filas**: un respaldo de otra cuenta se importa con `id` nuevos. Un respaldo sin dueño (hecho antes de las cuentas) también, salvo que la cuenta ya tenga filas con esos `id` (es su propio respaldo). Los `id` nuevos se derivan de la cuenta y del `id` original: importar dos veces el mismo archivo no duplica nada.
  - Todo ocurre en una única transacción. La vista previa (dry-run) ejecuta la importación real y la revierte con una excepción centinela, así el resumen coincide exactamente con lo que se aplicaría.
  - Modo **restaurar** (dispositivo sin cuentas, movimientos ni fuentes): borra la semilla y deja la DB idéntica al respaldo.
  - Modo **fusionar**: upsert por `id` con LWW (`updatedAt` mayor gana; empate conserva lo local). Excepción, préstamos presentes en ambos lados: gana el préstamo completo del lado cuya fila `loans` gana LWW; ese lado aporta todas sus cuotas, pagos y movimientos con `loan_id` (editar los términos regenera las cuotas con ids nuevos y el índice único `(loan_id, seq)` impide mezclarlas). Si gana el respaldo, los pagos y movimientos locales del préstamo quedan como tombstones, se desligan de las cuotas y las cuotas locales se borran antes de escribir las entrantes. Las categorías entrantes se reasignan a las locales con mismo tipo + nombre + padre para no duplicar la semilla. Se rechaza si la moneda base difiere.
  - Orden: preferencias → cuentas → categorías (raíces primero) → contrapartes → fuentes → etiquetas → tasas → movimientos → enlaces de etiquetas. Las filas importadas quedan con `syncState = 1` (pendientes de subir en Fase 4).
  - **Respaldo cifrado** (Fase 4): sobre JSON `{ "format": "finan-backup-encrypted", "version": 1, "kdf", "cipher", "data" }` con el respaldo anterior dentro, sin cambios. AES-256-GCM; clave Argon2id (19 MiB, 2 iteraciones, 1 hilo) desde una contraseña de 10 caracteres o más que Finan no guarda. La cabecera va autenticada y se acota antes de usarse (≤ 64 MiB, ≤ 10 iteraciones, ≤ 4 hilos). Archivo cifrado ≤ 28 MB. Las versiones 0.0.8 y anteriores no lo abren. Diseño: `docs/superpowers/specs/2026-12-20-phase4-part4-hardening-design.md`.
- **CSV exportación** (`CsvService`): una fila por movimiento vivo, encabezados en español, montos decimales formateados desde `int` sin separador de miles, UTF-8 con BOM y CRLF (Excel). Toda celda que empiece por `= + - @ \t \r` se prefija con `'`, salvo números puros como `-12.50`.
- **CSV importación** (extractos bancarios): delimitador autodetectado, UTF-8 o Latin-1; el usuario asigna columnas (fecha, descripción, monto con signo o débito/crédito), formato de fecha (AAAA-MM-DD, DD/MM/AAAA, MM/DD/AAAA), separador decimal e inversión de signo. Montos como `(45.00)`, `RD$ -1,234.50` o `1.234,50` se parsean a `int` sin `double`. Descripciones saneadas (sin caracteres de control, ≤ 120). Máx. 20 000 filas. Deduplicación por `externalRef = csv|cuenta|fecha|monto|descripción#n` (n = ocurrencia dentro del archivo, para que dos compras idénticas el mismo día no se pierdan). Cada línea pasa por el mismo validador que la captura manual; origen `importCsv`. Vista previa obligatoria antes de guardar.

## 9.1 Reportes y gráficos (Fase 2)
- Consultas SQL estáticas y parametrizadas sobre `base_amount_minor`; transferencias y ajustes excluidos por tipo.
- Verde (ingreso) y terracota (gasto) no se distinguen bien con protanopia (ΔE 4.4 medido), así que el color nunca es la única señal: el gráfico mensual es de barras espejo (ingresos sobre la línea cero, gastos debajo) con leyenda, tooltip con los tres valores y vista de tabla. Desgloses por categoría y fuente: barras horizontales de un solo tono con etiqueta, porcentaje y monto. Un solo eje.
- `fl_chart` recibe `double` solo como geometría; todas las etiquetas se formatean desde los enteros (`compactAmount`, `MoneyFormatter`).

## 9.2 Textos (l10n)
- `gen-l10n` con `l10n.yaml`; plantilla `lib/l10n/app_es.arb`; acceso con `context.l10n` (`lib/l10n/l10n.dart`). Los archivos generados viven en `lib/l10n/` y no se editan a mano. El dominio no contiene textos de UI (p. ej. `ReportPeriod` sin etiquetas).

## 10. Estrategia de pruebas
- Unitarias: `Money`, parser/formatter, `FxConverter` (redondeo half-even, exponentes 0/2/3), cálculo de saldos, amortización de préstamos, generador de recurrencias, validador de borradores, parsers bancarios.
- Integración: Drift en memoria (repositorios, migraciones con `drift_dev schema`), motor de sync contra un fake de Supabase.
- Widget/golden: componentes clave en claro/oscuro y en los 3 anchos.
- Servidor: script de pruebas RLS con dos usuarios.
