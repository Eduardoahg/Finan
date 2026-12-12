# Fase 3 · Parte 4 — Préstamos estilo RD: diseño

Fecha: 2026-12-12. Fuentes: `docs/ROADMAP.md` (Fase 3, "Pendiente: parte 4"), `docs/research/2026-12-11-rd-ahorro-prestamos.md` §3 y §6, diseño de la parte 2 `docs/superpowers/specs/2026-12-10-phase3-loans-design.md` (este documento lo amplía; lo que no se dice aquí sigue como allí).

## Intención

El usuario no tiene préstamos propios, pero quienes usen Finan sí: préstamos de banco para vehículo o apartamento, hipotecas sobre la casa, préstamos de cooperativa con sus ahorros en garantía y préstamos de prestamista que cobran "rédito". La parte 2 ya lleva préstamos con cuota fija; esta parte añade lo que esos préstamos tienen en RD y hoy no se puede anotar, para que la persona vea lo que paga de verdad cada mes (capital, interés, seguros, cargos) y lo que le queda.

**Alcance decidido por el usuario: todo junto, en una sola tanda** (banco + prestamista + cooperativa).

## Objetivos

1. **Tasa por período en el formulario:** escribir la tasa mensual (o por quincena, semana, período) o anual. Se guarda siempre anual en bp.
2. **Solo rédito (prestamista):** préstamo sin plazo con interés por período sobre el **capital que queda** (decisión del usuario; sin interruptor para el capital original). Pagar el rédito no baja la deuda; el abono a capital sí.
3. **Tasa que cambia desde una fecha:** mismo plazo, cuota recalculada; cuotas pagadas o parciales intactas; historial de tasas visible.
4. **Seguros en la cuota:** varios por préstamo (vida, incendio, vehículo, otro), monto fijo por cuota que cambia desde una fecha. Separados de capital e interés; gasto en la categoría "Seguros".
5. **Gastos de cierre:** monto (el formulario ayuda con % y mínimo/máximo). Gasto el día del desembolso; la app muestra el costo real.
6. **Mora:** % de la cuota atrasada o monto fijo, con días de gracia. Nunca automática: se propone, editable, al pagar una cuota atrasada.
7. **Penalidad por pago anticipado:** % del capital abonado, opcionalmente solo durante los primeros N meses. Se propone como cargo editable en abonos extra y al saldar; el ahorro de intereses mostrado ya la descuenta.
8. **Bien en garantía:** tipo (casa, vehículo, ahorros, otro) + descripción.
9. **Ahorros en garantía (cooperativa):** enlazar una o más cuentas de ahorro con un monto comprometido; la cuenta muestra comprometido y disponible; retirar por debajo de lo comprometido avisa sin bloquear; el compromiso se libera al saldar.

## No objetivos

- Tarjetas de crédito, extrafinanciamientos e impuesto 0.20 % (parte 6). San (parte 5).
- Calcular TAE/costo anual efectivo (requiere TIR); solo totales: recibido vs. total a pagar.
- Llevar el valor de la casa o el vehículo (sería un módulo de bienes).
- Seguros como % del saldo: el usuario copia el monto del estado de cuenta.
- Cobrar mora, seguros o penalidades sin confirmación.
- Reenganche/refinanciamiento, límites de préstamo de cooperativa, garantes, órdenes de compra.
- Fechas reales de quincena (15 y 30): "quincenal" sigue siendo cada 14 días, como en la parte 2.
- *(Corrección 2026-12-12: la FK `transactions.loan_id → loans.id` ya existe desde v4; el párrafo de ARCHITECTURE §4.2 que la daba como pendiente está desactualizado y se corrige en la tarea de esquema.)*

## Anti-objetivos (fracaso aunque funcione)

- Un centavo de diferencia entre lo que suman las cuotas y capital + intereses + seguros, o entre capital restante y saldo de la cuenta del préstamo.
- Que un abono a capital o un desembolso cuente como ingreso o gasto (sí cuentan: interés, seguros, mora, penalidad, gastos de cierre).
- Registrar cargos que el usuario no confirmó.
- Cambiar una cuota ya pagada (o parcial) al cambiar tasa o seguro.
- Bloquear un retiro por la garantía (solo avisa).
- Montos en notificaciones del sistema.

## Restricciones

- Reglas duras de `CLAUDE.md`: `int` minor, bp, `BigInt` + half-even, nada de `double`; textos al ARB; tokens de tema; ámbar = préstamos; `AmountText`.
- Esquema `schemaVersion` 4 → 5 con migración y test; no se editan migraciones publicadas. Cambiar `CHECK` existentes en SQLite exige **reconstruir** `loans` y `loan_payments` con `TableMigration` de Drift (FK desactivadas durante la migración, datos copiados intactos; `transactions` no se reconstruye) *(decisión del diseño: mantiene la validación en cliente y en la base)*. `docs/ARCHITECTURE.md` §4.2 se actualiza **antes** de implementar las columnas.
- Sin paquetes nuevos.
- Respaldo: sube `kBackupSchemaVersion` (4 → 5); los respaldos v4 se siguen importando.

## Enfoques considerados

- **A. Ampliar el módulo de préstamos actual (elegido por el usuario).** Columnas nuevas en `loans`, `loan_installments` y `loan_payments`; tres tablas nuevas (historial de tasas, seguros, ahorros en garantía); una migración. Cambios de tasa o seguro recalculan solo cuotas futuras sin pagar, como ya hace el abono extra. Reusa pagos, Próximos, proyección y avisos. Contra: más tablas y campos.
- **B. Una tabla genérica de "cambios de condiciones"** (tipo + fecha + valor): flexible, pero se pierden los `CHECK` por tipo y cada lectura interpreta filas.
- **C. Calcular cuotas al vuelo** desde condiciones + pagos: elegante para tasas variables, pero rehace la parte 2 (pagos atados a cuotas guardadas, exactitud probada sobre el calendario guardado). Demasiado riesgo.

## Diseño

### Datos (migración v5)

Bloque estándar de sincronización en las tablas nuevas (`SyncColumns`). Fechas `YYYY-MM-DD`.

**`loans` (columnas nuevas)**
- `interest_rate_bp` pasa a 0–1 000 000 (10 000 % anual), también en `loan_rate_changes`: un rédito de 20 % semanal (1 040 %) o 3 % diario (1 095 %) debe caber *(decisión del diseño)*.
- `interest_method` admite `interestOnly`. `CHECK`: sin plazo solo con `none` o `interestOnly`; `interestOnly` no admite plazo y exige `interest_rate_bp > 0`. *(Corrección 2026-12-12: la equivalencia no se cumple; `none` admite plazo (cuotas sin interés, válido desde v4) y la migración falla si se exige. CHECK real: `term_count IS NOT NULL OR interest_method IN ('none','interestOnly')` y `term_count IS NULL OR interest_method <> 'interestOnly'`.)*
- `rate_entry` `annual|perPeriod`, por defecto `annual`: solo para volver a mostrar la tasa como la escribió el usuario.
- `closing_cost_minor` int ≥ 0, por defecto 0 (en moneda del préstamo).
- `late_fee_kind` `none|percent|fixed` (defecto `none`) · `late_fee_bp` 0–10 000 · `late_fee_minor` ≥ 0 · `late_grace_days` 0–60. `CHECK` de coherencia: `percent` ⇒ `late_fee_bp > 0`; `fixed` ⇒ `late_fee_minor > 0`.
- `prepay_penalty_bp` 0–10 000 (defecto 0) · `prepay_penalty_months` nullable 1–600 (null = siempre).
- `collateral_kind` `none|property|vehicle|savings|other` (defecto `none`) · `collateral_note` text ≤ 200 nullable.
- Filas existentes: valores por defecto (sin cambios de comportamiento).

**`loan_installments` (columna nueva)** — `insurance_minor` int ≥ 0, defecto 0. Total de la cuota = `principal + interest + insurance + fee`.

**`loan_payments` (columnas nuevas)** — `insurance_minor` ≥ 0 (defecto 0) · `insurance_tx_id` nullable → `transactions`. `kind` admite además `closingCost`. El `fee_tx_id`/`fee_minor` existentes llevan mora y penalidad.

**`loan_rate_changes` (nueva)** — `loan_id` · `effective_on` · `rate_bp` 0–1 000 000. Único `(loan_id, effective_on)` entre filas no borradas. La tasa inicial sigue en `loans.interest_rate_bp`.

**`loan_insurances` (nueva)** — `loan_id` · `kind` `life|fire|vehicle|other` · `label` text ≤ 60 nullable · `amount_minor` > 0 (por cuota, moneda del préstamo) · `effective_on` · `ends_on` nullable (`ends_on > effective_on`). Cambiar el monto = cerrar la fila (`ends_on`) y abrir otra desde esa fecha. Seguro aplicable a una cuota = filas con `effective_on ≤ due_on` y (`ends_on` null o `due_on < ends_on`).

**`loan_guarantees` (nueva)** — `loan_id` · `account_id` (cuenta `savings`) · `amount_minor` > 0 en la **moneda de la cuenta de ahorro**. Único `(loan_id, account_id)` entre filas no borradas. Vigente mientras el préstamo esté `active`.

### Cálculo (`lib/features/loans/domain`, Dart puro)

- **Tasa por período ↔ anual:** anual_bp = período_bp × p (p = 12, 26, 52, 365/N como en la parte 2). Con `custom` la conversión debe ser exacta en `int`; si no lo es, el formulario rechaza la tasa con un error de campo *(decisión del diseño)*.
- **`interestOnly`:** cuotas con `principal = 0` e `interest = capital_restante × r` (half-even). **Generación por tiempo**, no por pago *(decisión del diseño: el rédito se sigue debiendo aunque no se pague)*: siempre existen las cuotas con `due_on` hasta hoy + el horizonte de Próximos (`upcomingHorizonDays`, 90 días), y al menos 1 futura. Se completan de forma idempotente al abrir la app (junto al generador de recurrencias), tras cada pago, abono o cambio de tasa, y al importar un respaldo. Cuotas vencidas sin pagar se quedan vencidas (y acumulan mora si está configurada). Un abono a capital recalcula el interés de las cuotas futuras sin pago (no se prorratea el período en curso: *decisión del diseño*). Capital 0 ⇒ `paid` y se borran las cuotas abiertas sin pago.
- **Cambio de tasa (`rebuildFrom`)**: cuotas abiertas sin pago con `due_on > effective_on` se recalculan con la nueva tasa; `french`: capital restante al inicio de esas cuotas, mismo número de cuotas, cuota nueva, última absorbe residuo; `flat`: interés de esas cuotas = capital original × nueva r; `interestOnly`: rédito con nueva r; `none`: no admite tasa (se rechaza). Cuotas `paid`/`partial` no se tocan. Reusar `Amortization.rebuild/replan`.
- **Seguros:** al generar o recalcular cuotas, `insurance_minor` = Σ seguros aplicables a su `due_on`. Cambiar un seguro recalcula solo `insurance_minor` de cuotas abiertas sin pago con `due_on ≥` la fecha.
- **Mora propuesta** (función pura): días de atraso = pago − `due_on` − `late_grace_days`; si ≤ 0, 0. `percent`: `late_fee_bp` × pendiente de la cuota (capital + interés + seguro sin pagar) por **cada período de 30 días iniciado** de atraso, half-even. `fixed`: `late_fee_minor` por cada período de 30 días iniciado. **Menos la mora ya registrada** en pagos de esa cuota (mínimo 0), para no cobrarla dos veces tras un pago parcial atrasado.
- **Dónde vive la mora:** no forma parte de la cuota. `loan_installments.fee_minor` no se toca (sigue en 0) y la suma de cuotas no la incluye. La mora se guarda solo en el pago (`loan_payments.fee_minor` + `fee_tx_id`, kind `installment`) y **no cuenta en `paid_minor` ni en el estado de la cuota**: `PaymentSplit` la trata como un componente aparte (fuera de `overRemaining`). La penalidad igual, en pagos `extra`. "Deshacer último pago" la revierte con su transacción. *(Decisión del diseño: la investigación da "5 % mensual sobre la cuota atrasada"; el período de 30 días lo concreta.)*
- **Penalidad propuesta:** `prepay_penalty_bp` × capital abonado (half-even), si `prepay_penalty_months` es null o el pago cae antes de `start_on` + N meses.
- **Costo real:** recibido = capital − gastos de cierre; total a pagar = Σ cuotas del calendario (capital + interés + seguros) + gastos de cierre. Para `interestOnly` no hay total: se muestra rédito pagado frente a capital.
- **Exactitud:** Σ capital de cuotas = capital; Σ por componente coincide al centavo; tests con exponentes 0, 2 y 3.

### Alta y edición

- Formulario: igual que la parte 2 + interruptor **anual / por período** junto a la tasa; método "Solo rédito"; sección plegable **"Más condiciones"**: seguros (lista), gastos de cierre (monto o % con mín./máx. que calcula el monto), mora, penalidad, garantía (tipo + descripción; si es "ahorros", elegir cuentas y monto). La vista previa del calendario muestra la columna de seguro y el costo real.
- Gastos de cierre > 0: al crear, `expense` (categoría "Intereses y comisiones") desde la cuenta de pago en `start_on`, con un `loan_payment` `kind = closingCost`. Requiere cuenta de pago. Solo para `payable` *(decisión del diseño: en "me deben" no aplica)*.
- Siempre editables (aun con pagos): mora, penalidad, garantía, notas y lo que ya era editable. Gastos de cierre: solo sin pagos (como los términos).
- **Acciones nuevas en el detalle:** "Cambiar tasa" (fecha + tasa; anual o por período) y "Seguros" (añadir, cambiar monto desde fecha, terminar). Se puede **deshacer el último cambio de tasa** si ninguna cuota afectada tiene pagos. Todo en una transacción SQL.
- Seguros, gastos de cierre y ahorros en garantía solo en `payable`. Mora y penalidad en ambas direcciones; en `receivable` son `income` *(decisión del diseño)*.

### Pagos

- Reparto propuesto: **cargo (mora) → seguro → interés → capital**, editable. Crea en una transacción SQL: `transfer` de capital, `expense` de interés ("Intereses y comisiones"), `expense` de seguro (categoría **"Seguros"**, creada si no existe, como `InterestCategory`), `expense` de mora (`fee`). En `receivable`: interés y mora como `income`.
- La mora propuesta aparece como línea aparte con texto "Mora por N días de atraso"; se puede poner en 0.
- Pago mayor a la cuota (también en `interestOnly`, donde el capital de la cuota es 0): como en la parte 2, el excedente se ofrece en la misma hoja como abono a capital (pago `extra` aparte, en la misma transacción SQL), con la penalidad propuesta si aplica. Así "rédito + algo a capital" se registra de una vez.
- Abono extra y saldo total: muestran la penalidad propuesta (editable) como `fee`; el ahorro de intereses mostrado es neto de la penalidad.
- Monedas distintas: igual que la parte 2; el seguro se convierte como interés y cargo, residuo al capital.
- "Deshacer último pago" revierte también `insurance_tx_id` y, en `interestOnly`, regenera las cuotas.

### Ahorros en garantía

- Comprometido de una cuenta = Σ `loan_guarantees.amount_minor` de préstamos `active`. Disponible = saldo − comprometido.
- Detalle de la cuenta de ahorro: "Comprometido en garantía" y "Disponible" (`AmountText`), con el nombre del préstamo.
- Aviso al sacar dinero: en el formulario de movimientos y en el retiro de metas, si el saldo tras el movimiento queda por debajo de lo comprometido, diálogo de confirmación "Registrar igual" (mismo patrón que `confirmLockedWithdrawal`; si además hay bloqueo, un solo diálogo con ambos motivos).
- Saldar, dar por perdido o borrar el préstamo libera el compromiso (por el estado; las filas se borran lógicamente con el préstamo).

### Visibilidad y alertas

- Próximos, proyección y mapa de calor usan el total de la cuota (incluye seguro). Barras por categoría: interés, seguro y cargos; nunca capital.
- `interestOnly` sin plazo **sí** entra en la proyección (tiene cuotas generadas); los `none` sin plazo siguen fuera.
- Inicio: la alerta de cuota vencida dice cuánta mora se acumula si hay mora configurada (en la app; respeta modo privacidad). Notificaciones del sistema sin cambios y sin montos.

### UI

- Detalle del préstamo: resumen con costo real; calendario con columna seguro; "Historial de tasas"; lista de seguros; garantía. En `interestOnly`: "Rédito pagado" frente a "Capital" y aviso ámbar con icono y texto si los últimos 3 pagos fueron solo rédito ("Tu deuda no está bajando").
- Responsivo según `CLAUDE.md`. Todo texto en el ARB.

### Respaldo

JSON con `loan_rate_changes`, `loan_insurances`, `loan_guarantees`; las tres entran en la regla de **préstamo como agregado** (gana el préstamo completo del lado ganador). `kBackupSchemaVersion` 5; importar v4 sigue funcionando (columnas nuevas con defecto).

### Tests

- Dominio: conversión de tasa por período (exacta y rechazo), rédito con abonos, cambio de tasa en `french`/`flat`/`interestOnly`, seguros con vigencias, mora (gracia, varios períodos, fijo), penalidad con y sin N meses, costo real, exactitud por exponente.
- Repositorio: pago con seguro y mora en una transacción SQL y su reversión; cierre; garantías; deshacer cambio de tasa.
- Migración v4 → v5 con datos de la parte 2 intactos; `CHECK` nuevos.
- Proyección con seguro y `interestOnly`; aviso de garantía; widget tests de alta con "Más condiciones", pago con mora, cambio de tasa; respaldo ida y vuelta y v4.

## Lo que queda al implementador

- Nombres exactos de clases, providers y claves ARB; distribución de widgets (archivos < ~400 líneas).
- Si "Seguros" se crea como categoría raíz o bajo "Salud"/"Vivienda" (recomendado: raíz, tipo `expense`).
- Cómo se ve el interruptor anual/por período y la sección "Más condiciones".
- Orden de las tareas del plan, manteniendo la migración y ARCHITECTURE primero.
