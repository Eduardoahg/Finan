# Fase 3 · Parte 1 — Recurrencias: diseño

Fecha: 2026-12-10. Fuente: `docs/ROADMAP.md` Fase 3 (tareas 1, 5 y parte de 6) y `docs/ARCHITECTURE.md` §4.2 `recurring_rules`.

## Intención

La Fase 3 es planificación y compromisos financieros. Se divide en tres partes con su propio commit, en este orden (decisión del usuario): **recurrencias → préstamos → metas**. Este documento cubre solo recurrencias.

El usuario quiere, además de lo del roadmap, **gráficas que uno pueda elegir** y **funciones poco comunes que no traen otras apps**. Para recurrencias aprobó esta lista:

1. Saldo proyectado a 90 días por cuenta, marcando el día en que quedaría en negativo.
2. Costo real anual de suscripciones, en moneda base.
3. Detector de cambio de precio ("subió 12 %").
4. Selector de gráfica: la misma información de "Próximos" como línea de saldo, calendario de calor o barras por categoría.

## Objetivos

- Reglas recurrentes (alquiler, suscripciones, nómina, cuotas manuales) con frecuencia, intervalo, día del mes, fin por fecha o por número de ocurrencias.
- Dos modos: `autoPost` (se registra solo) y `ask` (aparece en "Por confirmar").
- Generador idempotente al abrir la app y al volver a primer plano.
- Vista "Próximos" con "Por confirmar", lista de próximos 90 días, selector de gráfica y alertas ámbar.
- Las cuatro funciones de la lista anterior.

## No objetivos

- `pending_items` / bandeja de revisión (sigue en Fase 5).
- Préstamos, metas y sus alertas (partes 2 y 3 de esta fase).
- Alerta "tarjeta por vencer": se hace junto con préstamos (parte 2), donde se reúnen las alertas de vencimientos.
- Notificaciones del sistema para otras cosas que no sean "Por confirmar" (préstamos y metas las decidirán en sus partes).
- Frecuencias "custom" o reglas tipo RRULE completas.

## Anti-objetivos (sería un fracaso aunque funcione)

- Que el generador duplique movimientos (dos aperturas, dos pestañas web, reloj que cambia).
- Que una recurrencia en moneda extranjera invente una tasa.
- Que la proyección o el costo anual use `double` para dinero o redondee distinto a `Money`.
- Que una regla `ask` registre algo sin que el usuario lo confirme.

## Restricciones

- Reglas de `CLAUDE.md`: dinero en `int` minor + ISO, tasas `fxRateE8`, half-even con `BigInt`, `AmountText`, tokens de tema, textos en ARB, `Result`, dominio Dart puro.
- Sin paquetes nuevos. Gráficas con `fl_chart` (ya instalado); el calendario de calor es un widget propio.
- `double` solo como geometría de gráfica (mismo criterio que `monthly_flow_chart.dart`), nunca para etiquetas ni cálculos.
- Cambio de esquema: `schemaVersion` 1 → 2, migración y test de migración.

## Enfoques considerados (modo "preguntar")

- **A. Sin bandeja (elegido).** Las reglas `ask` no crean nada; sus fechas vencidas se calculan desde `next_due_on` y se muestran en "Por confirmar". Registrar o saltar avanza `next_due_on`. Sin tabla extra; Fase 5 intacta.
- **B. Bandeja mínima ahora.** Crear `pending_items` local ya, usada solo por recurrencias. Descartado: adelanta trabajo de la Fase 5 sin aportar nada que A no dé.

El usuario eligió A. `ARCHITECTURE.md` ya está actualizado con esta decisión.

## Diseño

### Datos (migración v2)

Tabla `recurring_rules` (con `SyncColumns`):

| Columna | Tipo | Notas |
|---|---|---|
| `name` | text 1–80 | "Netflix", "Alquiler". |
| `kind` | text | `income|expense|transfer` (sin `adjustment`). |
| `account_id` | FK accounts | |
| `to_account_id` | FK nullable | Solo `transfer`. |
| `amount_minor` | int > 0 | En `currency_code`. |
| `currency_code` | text(3) | Debe coincidir con la moneda de `account_id`. |
| `to_amount_minor` | int nullable > 0 | Solo transfer entre monedas distintas. |
| `category_id`, `income_source_id`, `counterparty_id` | nullable | Mismas reglas que `transactions`. |
| `payment_method`, `description`, `note` | | Igual que `transactions`. |
| `frequency` | text | `daily|weekly|monthly|yearly`. |
| `interval` | int ≥ 1 | Cada N periodos. |
| `by_month_day` | int nullable | 1–31 o −1 (último día). Solo `monthly`/`yearly`. |
| `start_on` | text YYYY-MM-DD | Primera ocurrencia (define día de semana y mes). |
| `end_on` | text nullable | Inclusive. |
| `max_occurrences` | int nullable ≥ 1 | |
| `occurrence_count` | int ≥ 0 | Registradas + saltadas. |
| `next_due_on` | text nullable | Null = terminada. |
| `mode` | text | `autoPost|ask`. |
| `status` | text | `active|paused|ended`. |

`CHECK` en SQL espejando los de `transactions` (transfer ⇔ `to_account_id`, fuente solo en ingreso, etc.). Índice por `(status, next_due_on)`.

En `transactions` se agrega una columna nullable `recurring_due_on` (text YYYY-MM-DD): la fecha de la ocurrencia que originó el movimiento, independiente de `occurred_on` (que el usuario puede editar). Índice **único** `(recurring_rule_id, recurring_due_on)` donde ambos no son null, sin filtrar `deleted_at`: una ocurrencia borrada nunca se vuelve a crear. Es la garantía dura contra duplicados (también entre dispositivos tras la Fase 4); el avance atómico de `next_due_on` es la garantía de flujo. *(Decisión del implementador tras la revisión.)*

### Dominio (`lib/features/recurring/domain`)

- `RecurringRule` (freezed) + `RecurringRuleDraft` + `RecurringRuleValidator` → `Result`.
- `Schedule` (Dart puro): dado regla y fecha, da la siguiente ocurrencia y las ocurrencias en un rango. Reglas:
  - `monthly` con día 29–31 en un mes más corto → último día de ese mes. `−1` = último día siempre.
  - `yearly` con 29-feb → 28-feb en años no bisiestos.
  - `weekly` usa el día de semana de `start_on`.
  - Respeta `end_on` y `max_occurrences`.
- **Qué cuenta como "salida"** *(decisión del implementador)*: solo reglas `expense`. Las transferencias nunca son gasto: se muestran en la lista de próximos y mueven el saldo proyectado, pero no suman en "salidas", en el calendario de calor ni en "Por categoría". Montos sin tasa válida se excluyen de los totales en base y se indican aparte ("2 sin tasa").
- `ProjectionCalculator`: punto de partida = saldo de la cuenta **sin** las transacciones ya guardadas con fecha futura (el saldo actual de `accounts` las incluye); esas se aplican en su fecha. Las `pending` cuentan igual que las `cleared`. Las ocurrencias vencidas de "Por confirmar" y las bloqueadas se aplican **hoy**. Después, ocurrencias de todas las reglas `active` (ambos modos) en los próximos 90 días → serie diaria por cuenta en `int` minor y primer día negativo. Transferencias restan en origen y suman `to_amount_minor` (o `amount_minor` si es la misma moneda) en destino. Tarjetas de crédito y cuentas `loan*` no generan alerta de negativo (su saldo negativo es normal).
- `AnnualCostCalculator`: para cada regla `expense` activa, suma exacta de las ocurrencias de los próximos 365 días (contadas con `Schedule`, no aproximadas). Convierte a base con la última tasa conocida, half-even. Si no hay tasa, muestra el monto en su moneda y lo marca "sin tasa".
- `PriceChangeDetector`: compara el monto de la última transacción registrada de una regla con el `amount_minor` de la regla. Variación en puntos básicos `int`. Se muestra con signo, icono y texto ("subió 12 %"), no solo color.

### Generador

- Corre al abrir la app y en `AppLifecycleState.resumed` (cambio de día con la app abierta).
- Para cada regla `active` + `autoPost` con `next_due_on ≤ hoy`: en **una transacción SQL** inserta la transacción (`origin='recurring'`, `recurring_rule_id`, `occurred_on = fecha de la ocurrencia`), suma `occurrence_count` y avanza `next_due_on` (o pone `ended`). Relee la regla dentro de la transacción para que dos ejecuciones simultáneas no dupliquen.
- Tope de 60 ocurrencias por regla y ejecución (p. ej. regla diaria tras meses sin abrir); el resto sale en la siguiente ejecución.
- Moneda distinta a la base: usa la tasa más reciente con `effective_on ≤ fecha de la ocurrencia`, y solo si tiene ≤ 30 días de antigüedad respecto a esa fecha. Si no hay tasa válida, o es transfer entre monedas sin `to_amount_minor`, **no registra** y la ocurrencia aparece en "Por confirmar" con el motivo ("sin tasa" / "tasa desactualizada"). El generador **no** escribe filas nuevas en `exchange_rates` (no llama a `_rememberRate`).
- Usa la misma validación que `TransactionRepository.save` (no duplicar reglas de negocio).
- Cualquier otro fallo de validación (cuenta archivada o borrada, categoría borrada, moneda de cuenta distinta a la de la regla): la ocurrencia queda **bloqueada** y aparece en "Por confirmar" con el motivo; la regla no avanza ni se pausa. Se reintenta en cada ejecución sin generar avisos repetidos (un solo ítem por ocurrencia). Se registra en `AppLogger` sin montos ni nombres.
- Borrar una regla (borrado lógico) no toca sus transacciones ya registradas.

### Ciclo de vida de una regla *(decisiones del implementador tras la revisión)*

- **Alta**: `start_on` por defecto = hoy. Si el usuario elige una fecha pasada con `autoPost`, el formulario avisa "Se registrarán N movimientos atrasados" y pide confirmar; con `ask` esas fechas aparecen en "Por confirmar".
- **"Hacer recurrente"**: la transacción de origen cuenta como ocurrencia 1. Se le asignan `recurring_rule_id` y `recurring_due_on = occurred_on` (y así el detector de precio tiene base desde el día uno). `start_on` = su fecha, `occurrence_count = 1`, `next_due_on` = la siguiente ocurrencia. Nunca se duplica.
- **Editar el calendario** (`frequency`, `interval`, `by_month_day`, `start_on`, `end_on`, `max_occurrences`): `occurrence_count` se conserva; `next_due_on` se recalcula como la primera ocurrencia del nuevo calendario posterior a la última ocurrencia registrada o saltada (o ≥ `start_on` si no hay ninguna). Editar monto, cuentas o categoría solo afecta ocurrencias futuras.
- **Reanudar tras pausa** *(decisión del usuario)*: las ocurrencias vencidas durante la pausa van a "Por confirmar" y siguen el ciclo de avisos y vencimiento (abajo).
- **Reactivar una regla `ended`**: sí, si al editar `end_on`/`max_occurrences` vuelve a haber ocurrencias futuras.

### "Por confirmar" (reglas `ask` y bloqueadas)

- Lista de ocurrencias vencidas calculadas con `Schedule` desde `next_due_on` hasta hoy.
- **Registrar**: crea la transacción con los datos de la regla y avanza la regla (una transacción SQL).
- **Editar**: abre el formulario de transacción prellenado; al guardar, avanza la regla igual. Si el monto difiere, ofrece "Actualizar monto de la regla" (detector de precio).
- **Saltar**: solo avanza la regla.

### Avisos y vencimiento de "Por confirmar" *(decisión del usuario)*

Desde el 2026-12-26 hay además un aviso el día de la ocurrencia: ver `2026-12-26-recurring-due-notices-design.md`.

Ningún ítem se queda pendiente para siempre. Aplica a **todo** "Por confirmar": reglas `ask`, ocurrencias bloqueadas (sin tasa, cuenta archivada…) y las vencidas durante una pausa *(alcance: propuesta del implementador, no objetada)*.

Día 0 = fecha en que el ítem entró a "Por confirmar" (su fecha de vencimiento o, si venía de una pausa, la fecha de reanudación).

| Día | Acción |
|---|---|
| 15 | Primer aviso. |
| 25 | Segundo aviso. |
| 30 | Tercer aviso. |
| 45 | "Última oportunidad: se perderá en 48 h". |
| 45 + 48 h | Se salta sola: avanza la regla y queda en el historial "Saltadas automáticamente". |

- Cada aviso dice **por qué** no se registró: "la regla estaba pausada", "esperando tu confirmación", "sin tasa USD→DOP", "cuenta archivada", etc.
- Registrar o saltar el ítem antes cancela sus avisos pendientes.
- Estado en tabla **local** (no se sincroniza) `recurring_pending_notices`: `rule_id` · `due_on` · `entered_on` · `reason` · `notices_sent` (0–4) · `resolved_at` nullable · `resolution` (`posted|skipped|expired`) nullable. Único por `(rule_id, due_on)`. El historial de saltadas se lee de aquí.

**Dos canales** *(decisión del usuario: "las 2 cosas")*:

1. **Dentro de la app:** aviso ámbar en Inicio y contador en Próximos, con el mismo texto.
2. **Del sistema:** notificación de Android y de Windows, **aunque la app esté cerrada**. Como el generador solo corre con la app abierta, cada vez que corre se **programan por adelantado** en el sistema operativo las fechas de aviso (15/25/30/45) y el vencimiento de cada ítem, y se cancelan las de ítems resueltos.
   - Requiere paquetes nuevos (`flutter_local_notifications` y lo que exija para programar por zona horaria). **Se instalan solo tras confirmación explícita del usuario** con nombres y versiones.
   - Android 13+: pedir permiso `POST_NOTIFICATIONS` al crear la primera regla, no al abrir la app. Si lo niega, queda el canal dentro de la app.
   - Web: el navegador no permite avisos con la pestaña cerrada; en Web solo funciona el canal dentro de la app (y aviso del navegador si la pestaña está abierta, si el paquete lo permite sin dependencias extra).
   - El vencimiento a las 48 h lo aplica el generador al abrir la app (no depende de la notificación). Si el usuario no abre la app, el ítem se salta en la siguiente apertura con fecha de vencimiento ya pasada.
   - Privacidad *(decisión del usuario)*: los avisos normales (días 15/25/30) **no llevan montos**, solo nombre de la regla, fecha y motivo. Solo los avisos de **emergencia** muestran el monto. Emergencia = aviso de "última oportunidad" (día 45) *(definición: propuesta del implementador)*. Si el modo privacidad está activo, ninguna notificación lleva montos.

### UI

- **Reglas**: `Más → Recurrencias`. Lista agrupada por tipo, con monto, frecuencia en texto ("cada mes, día 5"), próximo vencimiento, modo, y pausar/reanudar. Formulario de regla.
- Acción **"Hacer recurrente"** en el detalle de una transacción: abre el formulario de regla prellenado.
- **Próximos** (ruta nueva, enlazada desde el Inicio y desde Recurrencias):
  1. Bloque "Por confirmar" (si hay).
  2. Selector de gráfica (`SegmentedButton`): **Saldo proyectado** (línea por cuenta, con selector de cuenta y marca del primer día negativo), **Calendario** (calor de 13 semanas; intensidad = salidas del día en base; cada celda con su monto en tooltip/semántica), **Por categoría** (barras horizontales de los próximos 30/90 días, reutilizando `horizontal_bars.dart`). La elección se guarda en `app_meta` (`upcoming.chart`) y persiste entre sesiones.
  3. Lista cronológica de ocurrencias de los próximos 90 días.
  4. Tarjeta "Suscripciones": costo anual por regla y total en base.
- **Inicio**: tarjeta "Próximos 7 días" con total de salidas, conteo de "Por confirmar" y, si aplica, alerta ámbar "Cuenta X quedaría en negativo el 14-ene".
- Responsivo según `CLAUDE.md`; en ≥ 1024 dp Próximos usa dos columnas (gráfica + lista).

### Respaldo

`json_backup_service` incluye `recurring_rules`. El formato de respaldo sube de versión y sigue importando respaldos v1 (sin reglas).

### Tests

- `Schedule`: fin de mes, bisiestos, intervalos, `end_on`, `max_occurrences`, semanas.
- Generador: ejecutarlo dos veces no duplica (criterio del roadmap); dos ejecuciones concurrentes no duplican; tope de 60; moneda sin tasa → "Por confirmar".
- Registrar/Saltar avanzan la regla en una sola transacción.
- Proyección y costo anual contra cálculo manual al centavo, con JPY (exp 0) y KWD (exp 3).
- Detector de precio en bp.
- Migración v1 → v2 con datos existentes.
- Ciclo de avisos con reloj inyectado: avisos en días 15/25/30/45, vencimiento a 45 d + 48 h, cancelación al resolver, ítem de pausa cuenta desde la reanudación. La programación en el SO se prueba contra una interfaz falsa (`NotificationScheduler` en dominio, implementación real en `data`).
- Widget test de Próximos (cambio de gráfica persiste) con `NativeDatabase.memory()`.

## Lo que queda al implementador

- Nombres exactos de providers, archivos y rutas, siguiendo el patrón de las features existentes.
- Mecánica del test de migración (dumps de esquema de `drift_dev` u otro método que no requiera paquetes nuevos).
- Detalle visual de cada gráfica dentro de los tokens de `lib/core/theme/`.
