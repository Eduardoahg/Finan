# Fase 3 · Parte 2 — Préstamos: diseño

Fecha: 2026-12-10. Fuente: `docs/ROADMAP.md` Fase 3 (tareas 1, 2, 3 y parte de 6) y `docs/ARCHITECTURE.md` §4.2 `loans`, `loan_installments`, `loan_payments`.

## Intención

Segunda de las tres partes de la Fase 3 (**recurrencias → préstamos → metas**, decisión del usuario). El usuario quiere llevar **cualquier tipo de préstamo** siguiendo el roadmap: deudas con banco (francés o interés fijo), préstamos informales sin interés y dinero que presta a otros, incluidos préstamos que empezaron antes de usar la app.

Qué debe resolver: saber cuánto debe o le deben, cuándo vence cada cuota, registrar cada pago con su reparto correcto (capital como transferencia, interés como gasto o ingreso) y que las cuotas aparezcan en "Próximos", en el saldo proyectado y en las alertas, sin pagar nada por ello.

## Objetivos

- Préstamos en dos direcciones: `payable` (debo) y `receivable` (me deben).
- Métodos: sin interés (`none`), interés fijo (`flat`) y francés (`french`). Frecuencias semanal, quincenal, mensual y personalizada (cada N días).
- Calendario de cuotas exacto al centavo: Σ cuotas = capital + intereses.
- Registrar pago de cuota en **una sola transacción SQL**: transacciones (capital, interés, cargo), estado de la cuota y capital restante.
- Abonos parciales, abono extra a capital con elección "reducir plazo" / "bajar cuota" en cada abono.
- Préstamos sin plazo (solo saldo y abonos).
- Préstamos ya empezados: cuotas ya pagadas marcadas sin crear movimientos.
- Cuotas visibles en "Próximos", saldo proyectado a 90 días, mapa de calor y alertas.
- Alertas ámbar en Inicio y notificación del sistema (Android/Windows): cuota próxima, cuota vencida, tarjeta por vencer.

## No objetivos

- Metas de ahorro y su alerta "meta atrasada" (parte 3).
- Mora, seguros, tasas variables, períodos de gracia, cuotas con fechas irregulares escritas a mano.
- Canales de aviso fuera del dispositivo (WhatsApp, correo, Telegram): **descartados** por el usuario. Todo debe ser gratis para él y para quien use la app.

## Anti-objetivos (sería un fracaso aunque funcione)

- Un centavo de diferencia entre Σ cuotas y capital + intereses, o entre capital restante y saldo de la cuenta del préstamo.
- Que un abono a capital, un desembolso o un cobro de capital cuente como ingreso o gasto.
- Registrar pagos sin que el usuario los confirme.
- Que el saldo proyectado ignore una cuota que vence.
- Montos en una notificación del sistema.

## Restricciones

- Reglas duras de `CLAUDE.md`: dinero en `int` minor, tasas en bp, `BigInt` + half-even, nada de `double`, transferencias fuera de reportes, textos en el ARB, tokens de tema, color ámbar = préstamos.
- Cambio de esquema: `schemaVersion` 2 → 3, migración y test de migración; no se edita la migración v2.
- Sin paquetes nuevos: notificaciones con la infraestructura de la parte 1 (`flutter_local_notifications`, ya aprobado).
- La cuenta que paga (o recibe) las cuotas **puede tener otra moneda** que el préstamo (p. ej. préstamo en USD pagado desde DOP; decisión del usuario). Ver "Préstamo y cuenta en monedas distintas".
- Se actualiza `docs/ARCHITECTURE.md` §4.2 con las columnas nuevas antes de implementarlas.

## Enfoques considerados (cuotas frente a recurrencias)

- **A. Módulo aislado:** cuotas solo en la pantalla del préstamo. Simple, pero "Próximos" y la proyección a 90 días las ignoran: la proyección diría que todo va bien con una cuota por vencer.
- **B. Cada préstamo crea una regla recurrente:** reaprovecha "Por confirmar", pero una regla registra un solo movimiento de monto fijo; una cuota se divide en capital/interés/cargo con montos que cambian. Obliga a reescribir el generador.
- **C. Módulo propio, visible en todo (elegido por el usuario):** las cuotas son su propia fuente, y "Próximos", la proyección, el mapa de calor y las alertas las leen. El pago siempre lo confirma el usuario. El generador de recurrencias no se toca.

## Diseño

### Datos (migración v3)

Tablas según ARCHITECTURE §4.2, con el bloque estándar (`id` UUID v7, `created_at`, `updated_at`, `deleted_at`, `sync_state`). Añadidos de este diseño marcados con *.

**`loans`**
- `name`* text(1–80) · `direction` `payable|receivable` · `counterparty_id` nullable · `account_id` (cuenta `loanPayable`/`loanReceivable` creada automáticamente, oculta en Cuentas)
- `payment_account_id`* nullable: cuenta desde la que se pagan (o a la que llegan) las cuotas; obligatoria para la proyección y para registrar pagos con un toque.
- `principal_minor` > 0 · `currency_code` · `interest_rate_bp` 0–100 000 (nominal anual) · `interest_method` `none|flat|french`
- `start_on` · `term_count` nullable (1–600; null = sin plazo) · `frequency` `weekly|biweekly|monthly|custom` · `interval_days`* (1–366, solo `custom`)
- `first_due_on`* nullable (primera cuota; por defecto `start_on` + un período)
- `status` `active|paid|written_off` · `notes`
- `CHECK`: `interest_method = 'none'` si `term_count` es null; `interval_days` no nulo si y solo si `custom`.

**`loan_installments`** — `loan_id` · `seq` · `due_on` · `principal_minor` · `interest_minor` · `fee_minor` (0 por defecto) · `status` `due|partial|paid|skipped`. Índice único `(loan_id, seq)` entre filas no borradas.

**`loan_payments`** — `loan_id` · `installment_id` nullable · `paid_on`* · `principal_tx_id` nullable · `interest_tx_id` nullable · `fee_tx_id` nullable · `kind`* `installment|extra|disbursement|writeOff`. Las transacciones llevan `loan_id`.

Capital restante = −saldo de la cuenta `loanPayable` (o saldo de la `loanReceivable`).

### Cálculo (`lib/features/loans/domain`, Dart puro)

- Tasa por período = `interest_rate_bp / (10 000 × p)` con p = 12 mensual, 26 quincenal, 52 semanal, 365 / N personalizado; todo como fracción exacta (`BigInt`), sin `double`.
- **`none`:** capital repartido con `Money.allocate(term_count)`.
- **`flat`:** interés total = capital × tasa por período × n, half-even; capital e interés repartidos por separado con `allocate`.
- **`french`:** cuota = P·r / (1 − (1+r)^−n) calculada con fracciones `BigInt` y redondeada half-even; interés de cada período = saldo × r (half-even); capital = cuota − interés; **la última cuota absorbe el residuo** para que Σ capital = P exacto.
- Fechas: mensual con el día de `first_due_on`, ajustado al último día en meses cortos (reusar la lógica de `Schedule` de recurrencias); quincenal = 14 días.
- Tests: Σ exacto para DOP/USD (exp 2), JPY (exp 0), KWD (exp 3); tasa 0; n = 1; valores conocidos de una tabla francesa de referencia.

### Alta de préstamo

Formulario: nombre, dirección, contraparte, moneda (por defecto, la de la cuenta de pago), capital, tasa, método, plazo o "sin plazo", frecuencia, primera cuota, cuenta de pago, notas. Vista previa del calendario antes de guardar.

- **Desembolso (opcional, interruptor):** `transfer` cuenta préstamo → cuenta de pago (debo) o cuenta de pago → cuenta préstamo (me deben), en `start_on`. Sin desembolso, la cuenta del préstamo arranca con saldo de apertura = −capital (debo) o +capital (me deben).
- **Préstamo ya empezado:** campo "cuotas ya pagadas" (k). Esas k cuotas quedan `paid` sin transacciones, y el saldo de apertura de la cuenta del préstamo es el capital restante según el calendario tras k cuotas.
- Todo en una transacción SQL: cuenta oculta, préstamo, cuotas, desembolso.

### Pagos

- **Pagar cuota:** sobre la cuota abierta más antigua. Reparto propuesto: cargo → interés → capital, editable antes de guardar. Crea, en una transacción SQL: `transfer` de capital (cuenta de pago → cuenta préstamo si debo; al revés si me deben), `expense` de interés y de cargo si debo (categoría "Intereses y comisiones", creada si no existe) o `income` de interés si me deben, el `loan_payment` y el nuevo estado de la cuota.
- **Pago menor a la cuota:** cuota `partial`; lo que falta sigue vencido en la misma fecha y el siguiente pago lo cubre primero.
- **Pago mayor a la cuota:** el excedente se ofrece como abono extra.
- **Abono extra a capital:** solo `transfer`. Diálogo con "reducir plazo" marcado o "bajar cuota", mostrando cuánto interés se ahorra con cada opción *(decisión del implementador: el ahorro es la diferencia de Σ intereses futuros)*. Se recalculan solo las cuotas futuras no pagadas.
- **Préstamo sin plazo:** solo "Registrar abono" (capital y, opcional, interés).
- Los movimientos se fechan en `paid_on` (por defecto hoy), no en la fecha de la cuota. Si la moneda no es la base, la tasa se toma como en el formulario de movimientos; si falta, el diálogo la pide *(decisión del implementador)*.
- En `flat`, un abono extra no ahorra interés (el interés se fijó sobre el capital original): "reducir plazo" quita cuotas del final y "bajar cuota" reparte el capital restante entre las cuotas que quedan. En `none`, igual sin interés *(decisión del implementador)*.
- Capital restante 0 → `status = paid`. "Dar por perdido" (solo me deben): `adjustment` que lleva la cuenta a 0 y `status = written_off` *(decisión del implementador: no cuenta como gasto)*.
- Borrar un pago revierte sus transacciones y el estado de la cuota en una transacción SQL.

### Préstamo y cuenta en monedas distintas *(decisión del usuario; detalle del implementador)*

- Moneda del préstamo = moneda de su cuenta oculta. La cuenta de pago puede ser de otra moneda.
- **Pago:** el diálogo pide, además del reparto en moneda del préstamo, **cuánto salió (o entró) en la cuenta de pago**. Tasa implícita del pago = monto en cuenta / total en préstamo, como fracción exacta.
  - Capital: `transfer` cuenta de pago → cuenta préstamo con `amountMinor` en moneda de la cuenta de pago y `toAmountMinor` en moneda del préstamo (al revés si me deben), como las transferencias entre monedas existentes.
  - Interés y cargo: `expense`/`income` en la cuenta de pago y en su moneda, convertidos con la tasa implícita (half-even). El residuo de redondeo va al capital, para que Σ en la cuenta de pago = monto indicado exacto.
- **Desembolso** entre monedas: pide cuánto entró o salió en la cuenta de pago (mismo esquema que una transferencia).
- **Proyección y "Próximos":** convierten la cuota a la moneda de la cuenta de pago con la última tasa conocida (`exchange_rates`). Sin tasa, la cuota se muestra aparte como "sin tasa" y no entra en la proyección de esa cuenta (como el agregador de recurrencias).

### Editar y borrar *(decisiones del implementador)*

- Siempre editables: nombre, contraparte, cuenta de pago, notas. Los términos financieros (capital, tasa, método, plazo, frecuencia, primera cuota) solo mientras no haya pagos; después, se borra y se vuelve a crear.
- Borrar un préstamo (con confirmación) hace borrado lógico del préstamo, sus cuotas, sus pagos, sus transacciones y su cuenta oculta, en una transacción SQL.

### Visibilidad (enfoque C)

- Fuente común de **movimientos programados** (fecha, cuenta, monto, tipo, etiqueta) que alimenta "Próximos", `ProjectionCalculator`, el mapa de calor y la lista. Las recurrencias y las cuotas son dos productores; la proyección aplica las cuotas vencidas sin pagar **hoy**, como los pendientes de recurrencias.
- En la proyección, una cuota mueve el total de la cuota en la cuenta de pago y el capital en la cuenta del préstamo. En las barras por categoría solo cuentan interés y cargo (las transferencias nunca son gasto).
- Préstamos sin cuenta de pago o sin plazo no entran en la proyección.

### Alertas y notificaciones

- **Inicio (ámbar, con icono y texto):** cuota próxima (≤ 5 días), cuota vencida sin pagar, tarjeta por vencer (≤ 5 días antes de `paymentDueDay` si la tarjeta tiene saldo pendiente).
- **Notificación del sistema (Android/Windows; Web no):** 09:00 local, 5 días antes y el día del vencimiento de cada cuota abierta, y 5 días antes del `paymentDueDay` de cada tarjeta con saldo pendiente (calculado al sincronizar). **Sin montos nunca**, con o sin modo privacidad.
- Un solo sincronizador de avisos reúne recurrencias, préstamos y tarjetas y entrega la lista completa al `NotificationScheduler` (que reemplaza todo). IDs con prefijo de fuente en el hash; tope global de 64, los más próximos primero.

### UI

- "Más → Préstamos", pestañas **Debo** / **Me deben**. Tarjeta por préstamo: nombre, contraparte, capital restante (`AmountText`), barra de progreso pagado, próxima cuota.
- Detalle: resumen, botones "Registrar pago" y "Abono extra", calendario (estado de cada cuota con icono + texto), historial de pagos.
- Responsivo según `CLAUDE.md` (lista/detalle a ≥ 1024 dp). Color `loan` (ámbar) como acento.

### Respaldo

JSON: `loans`, `loan_installments`, `loan_payments`; sube `kBackupSchemaVersion`; importar respaldos sin estas tablas sigue funcionando. Validación de fechas `YYYY-MM-DD` en `_dateKeys`.

### Tests

- Amortización (arriba), servicio de pagos (una transacción SQL, reversión, parcial, extra en ambos modos), migración v2 → v3, proyección con cuotas, avisos combinados con tope, widget tests de alta y pago, respaldo ida y vuelta.

## Lo que queda al implementador

- Estructura exacta del tipo "movimiento programado" y cómo se adaptan `UpcomingAggregator` y la lista.
- Textos del ARB, iconos y disposición fina de las pantallas.
- Dónde vive el sincronizador común de avisos (probablemente `lib/core/notifications`).
- División en tareas del plan.
