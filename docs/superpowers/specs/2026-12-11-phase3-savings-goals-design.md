# Fase 3 · Parte 3 — Ahorro con rendimiento y metas de ahorro: diseño

Fecha: 2026-12-11. Fuente: `docs/ROADMAP.md` Fase 3 (tareas 1, 4 y la alerta "meta atrasada" de la 6), `docs/ARCHITECTURE.md` §4.2 `savings_goals`, `goal_contributions`, y la investigación `docs/research/2026-12-11-rd-ahorro-prestamos.md` (pedida por el usuario).

## Intención

Tercera parte de la Fase 3. El usuario quiere llevar **los dos tipos de ahorro que usa la gente en RD**:

- **El personal:** lo que guarda en casa o en una alcancía, sin interés.
- **El de cooperativa o banco:** una cuenta a la que se le entra dinero cuando se quiera, sin fecha límite, con una tasa fija que solo cambia si la entidad la cambia, y que "se va multiplicando" (interés compuesto). La app debe ir calculando sola cuánto se gana.

Además, **metas de ahorro** con monto y fecha (viaje, emergencias, navidad), que se llenan con aportes reales y avisan si se va atrasado.

Decisión del usuario sobre los intereses: **solo estimación**. "Si la tienes en la cooperativa, ¿lo tienes? O lo tienen ellos." La app estima y proyecta, pero **nunca anota intereses en el libro**: el interés real lo registra el usuario cuando lo ve en su libreta, y la app lo compara con lo estimado.

La investigación también cubrió préstamos estilo RD, san, impuesto a transferencias y tarjetas. El usuario aprobó repartirlo en partes; esta parte es **ahorro y metas** (ver "No objetivos").

## Objetivos

1. **Rendimiento de cuentas de ahorro** (cuentas tipo `savings`): institución (banco, asociación, cooperativa, otra), tipo de ahorro, tasa nominal anual con **historial por fecha de vigencia**, interés compuesto o simple, frecuencia de capitalización, base de días (360 por defecto) y retención de ISR (10 % por defecto).
2. **Tipos de ahorro de cooperativa:** a la vista / retirable, aportaciones (no retirables; excedentes anuales los anota el usuario), programado (bloqueado hasta una fecha), navideño (interés simple, se entrega en diciembre).
3. **Certificados financieros:** monto, tasa, plazo, vencimiento, renovación automática, destino del interés (reinvertido o a una cuenta) y penalidad por cancelar antes.
4. **Estimación:** interés estimado del mes en curso, comparación estimado vs. real por mes, proyección del saldo a 3, 6, 12 y 24 meses, más un plazo libre de 1 a 600 meses que elige el usuario (neta de retención), con aporte mensual opcional.
5. **Metas:** nombre, objetivo, fecha límite opcional, cuenta donde se guarda, color/icono; progreso visual; aportes y retiros vinculados a transacciones reales; varias metas pueden compartir una cuenta.
6. **Ritmo sugerido** ("aporta RD$ X al mes para llegar a tiempo") y, si la cuenta tiene tasa, "con intereses estimados llegas el …".
7. **Alertas ámbar** en Inicio y notificación del sistema: meta atrasada, certificado por vencer.
8. Plantilla **"Ahorro navideño"** para metas.

## No objetivos (van a partes siguientes, ya acordadas con el usuario)

- **Parte 4, préstamos estilo RD:** tasa mensual, solo rédito, tasa fija y luego variable, seguros en la cuota, gastos de cierre, mora, penalidad por pago anticipado, préstamo con garantía en ahorros.
- **Parte 5, san.**
- **Parte 6:** impuesto 0.20 % a transferencias; tarjetas (interés solo si no se paga el total, extrafinanciamientos).
- Fuera de alcance por decisión: **tasas escalonadas por saldo**, TAE, cargos por balance mínimo, límite de retiros por mes, ahorro infantil como tipo propio.
- Que la app **registre** intereses, excedentes o pagos de certificados por su cuenta.

## Anti-objetivos (fracaso aunque funcione)

- Que un aporte o retiro de meta cuente como ingreso o gasto (son `transfer`).
- Que la app escriba en el libro un interés que el usuario no registró.
- `double` en cualquier cálculo de interés, o una estimación distinta en Web y en Android.
- Que una meta muestre progreso que no está respaldado y no se diga (dinero gastado de la cuenta).
- Montos en una notificación del sistema.

## Restricciones

- Reglas duras de `CLAUDE.md`: dinero `int` minor; tasas en bp (`int`); `BigInt` + half-even; textos en ARB; tokens de tema (azul pizarra = ahorro; ámbar = alertas); `AmountText` para montos.
- Esquema: `schemaVersion` 3 → 4 con migración y test. La v3 ya está en `main`: no se edita.
- **No se reconstruye la tabla `accounts`** (su `CHECK` de tipos no cambia): los certificados son cuentas `savings` con tipo de ahorro `certificate`.
- **La v4 sí reconstruye `transactions`** para agregar la FK `transactions.loan_id → loans.id`, planificada en ARCHITECTURE para "la próxima versión de esquema" (R6/R31 de préstamos, aprobado por el usuario). Tarea propia, primera del plan, con test de migración sobre filas de préstamo existentes *(decisión del diseño)*. Los aportes de metas **no** agregan columna a `transactions`: el vínculo vive en `goal_contributions`.
- Sin paquetes nuevos. Notificaciones por el `NoticeHub` existente (nueva fuente `savings`).
- Se actualizan `docs/ROADMAP.md` (alcance de la parte 3 y partes 4–6) y `docs/ARCHITECTURE.md` §4.2 antes de implementar.

## Enfoques considerados

**Cómo se relaciona una meta con el dinero:**
- **A. Aportes marcados (elegido):** tabla `goal_contributions`; cada aporte o retiro es una transferencia real hacia/desde la cuenta de la meta. Progreso = Σ aportes. Varias metas comparten una cuenta. Es el modelo de ARCHITECTURE.
- **B. Etiquetas sobre transferencias:** sin tabla nueva, pero sin retiros ni asignar dinero que ya estaba; el progreso se vuelve ambiguo.
- **C. Progreso = saldo de la cuenta:** simple y cuenta los intereses solos, pero una sola meta por cuenta y cualquier gasto de la cuenta "roba" a la meta.

**Intereses:** el usuario eligió **solo estimación** frente a "anotar y pedir confirmación" o "anotar solo".

## Diseño

### Datos (migración v4)

Tablas nuevas con el bloque estándar (`id` UUID v7, `user_id`, `created_at`, `updated_at`, `deleted_at`, `server_updated_at`, `sync_state`).

**`savings_profiles`** — rendimiento de una cuenta `savings` (0 o 1 por cuenta).
- `account_id` (FK `accounts`; único entre filas no borradas) · `institution` `bank|association|cooperative|other`
- `kind` `demand|contributions|programmed|christmas|certificate`
- `compounding` `none|monthly|quarterly|annual|atMaturity` (`none` = interés simple)
- `day_count` 360|365 (por defecto 360) · `withholding_bp` 0–10 000 (por defecto 1000)
- `locked_until` YYYY-MM-DD nullable (programado; en certificado = vencimiento)
- Certificado (no nulos si y solo si `kind = certificate`): `start_on` (por defecto `openingDate` de la cuenta) · `term_months` 1–600 · `maturity_on` (= `start_on` + `term_months`, ajustado a fin de mes) · `auto_renew` bool · `payout` `reinvest|account` · `payout_account_id` nullable (obligatorio si `payout = account`) · `early_penalty_bp` 0–10 000 (% del interés ganado que se pierde).
- `CHECK`: `atMaturity` solo con `certificate`; `christmas` implica `compounding = none`.

**`savings_rates`** — `account_id` · `rate_bp` 0–100 000 (nominal anual) · `effective_on` YYYY-MM-DD. Único `(account_id, effective_on)` entre filas no borradas. La tasa de un día = la fila con mayor `effective_on` ≤ ese día; antes de la primera fila, 0. Al crear el perfil, el formulario pide la tasa y "vigente desde", con `openingDate` de la cuenta por defecto *(decisión del diseño: así el historial estimado vs. real no sale en 0 para cuentas viejas)*.

**`savings_goals`** — `name` (1–80) · `target_minor` > 0 · `currency_code` (= moneda de la cuenta) · `account_id` **obligatorio** (cambio respecto a ARCHITECTURE, donde era nullable: toda meta vive en una cuenta, y lo de casa es una `piggyBank` o `cash`) · `start_on` YYYY-MM-DD (por defecto hoy; base del ritmo esperado) · `deadline` nullable (> `start_on`) · `status` `active|achieved|archived` · `achieved_on` nullable · `color_token` · `icon` nullable · `notes` nullable.

**`goal_contributions`** — `goal_id` · `kind` `deposit|withdrawal|assign|release` · `transaction_id` nullable (no nulo si y solo si `deposit|withdrawal`) · `amount_minor` con signo (positivo `deposit|assign`, negativo `withdrawal|release`; moneda de la meta) · `occurred_on` YYYY-MM-DD. Único `(goal_id, transaction_id)` cuando hay transacción.

Las cuentas `piggyBank` y `cash` no tienen perfil: no rinden.

### Cálculo de interés (`lib/features/savings/domain`, Dart puro)

Un motor único para estimado, proyección, certificados y metas.

- **Devengo diario:** para cada día d, `acumulado += saldo_d × rate_bp(d)` como `BigInt` **sin redondear**. Al cerrar un período: `bruto = half_even(acumulado / (10 000 × day_count))`; `retención = half_even(bruto × withholding_bp / 10 000)`; `neto = bruto − retención`.
- **Capitalización:** `monthly` cierra el último día de cada mes calendario; `quarterly` en mar/jun/sep/dic; `annual` el 31 de diciembre; `atMaturity` en el vencimiento. Al cerrar, `neto` se suma al saldo **estimado** (solo en proyección: el saldo real no se toca).
- **Simple (`none`):** el interés se acumula aparte y nunca se suma al saldo que gana interés.
- **Navideño (`christmas`)** *(decisión del diseño)*: ciclo anual del 1 de enero (o `openingDate`, si es posterior) al **15 de diciembre**; el acumulado del ciclo se muestra como "a entregar el 15 de diciembre" y vuelve a 0 al día siguiente. La proyección no supone que el dinero salga de la cuenta: el saldo sigue y el ciclo nuevo empieza el 1 de enero.
- **Saldo real por día** (para estimado y comparación): saldo de apertura + movimientos de la cuenta hasta ese día, de las transacciones existentes.
- **Estimado vs. real:** por mes, estimado neto frente a Σ de ingresos de la cuenta (en certificados con `payout = account`, de la **cuenta de pago**; ahí se prellena también "Registrar interés real") en ese mes con la categoría de intereses (la categoría de ingreso "Intereses y comisiones" de `InterestCategory`, ya usada por préstamos). Botón "Registrar interés real" abre el formulario de ingreso prellenado (cuenta, categoría, fecha, monto estimado editable).
- **Proyección (3, 6, 12, 24 meses y plazo libre de 1 a 600 meses):** el plazo libre es un campo en pantalla (no se guarda) que agrega una fila más; desde el saldo actual, aporte mensual opcional el día 1 de cada mes (campo en pantalla, no se guarda), tasa vigente hoy constante, capitalización y retención del perfil. Devuelve saldo proyectado e interés neto acumulado por horizonte.
- **Certificado:** principal = saldo real de la cuenta al cierre de `start_on`. Muestra interés bruto, retención y neto al vencimiento; "si cancelas hoy": interés ganado a hoy × (1 − `early_penalty_bp`). Con `reinvest` capitaliza al vencer; con `account` el interés se muestra "a pagar en <cuenta>". Con `auto_renew`, después del vencimiento la app calcula el siguiente plazo (`maturity_on` + `term_months`, repetido) **solo para mostrar**; no escribe. Principal del plazo siguiente: con `reinvest`, principal anterior + neto estimado; con `account`, el mismo principal *(decisión del diseño)*.
- Tests con valores a mano: base 360 y 365, compuesto mensual/trimestral/anual, simple, navideño, cambio de tasa a mitad de mes, retención 0 y 10 %, exponentes 0 (JPY), 2 (DOP) y 3 (KWD), saldo 0, tasa 0.

### Cuentas de ahorro: UI

- **Formulario de cuenta** (`savings`): sección opcional "Rendimiento" con institución, tipo de ahorro, tasa (texto → bp, con dos decimales: "6,50 %"), capitalización, base, retención; campos de certificado o "bloqueado hasta" según el tipo. Valores por defecto por tipo: banco/asociación → `demand`, mensual, 10 %; cooperativa → `demand`, mensual, 10 % (editable); navideño → simple, entrega diciembre.
- **Cambiar tasa:** acción "Nueva tasa desde…" que agrega una fila a `savings_rates`; la tasa anterior queda en el historial.
- **Detalle de cuenta:** tasa vigente; interés estimado del mes; tabla estimado vs. real de los últimos 6 meses; proyección 3/6/12/24 meses + plazo libre con los campos de aporte mensual y de meses; en cooperativas, línea informativa "Las cooperativas no están cubiertas por el Fondo de Contingencia". En certificados: vencimiento, días que faltan, neto al vencer, "si cancelas hoy".
- **Retiro de una cuenta bloqueada** (aportaciones, programado antes de `locked_until`, certificado antes del vencimiento): el formulario de movimientos pide confirmación ("Esta cuenta es de aportaciones / está bloqueada hasta …. ¿Registrar igual?"). **Avisa, no bloquea** (la realidad manda) *(decisión del diseño)*.

### Metas

- **Pantalla:** "Más → Metas" (`/more/goals`), con secciones Activas, Logradas y Archivadas. Cada tarjeta muestra nombre, barra de progreso con % en texto, `AmountText` de ahorrado / objetivo, fecha límite, ritmo sugerido y un chip "Atrasada" (icono + texto).
- **Detalle:** resumen, historial de aportes y acciones:
  - **Aportar:** `transfer` desde otra cuenta hacia la cuenta de la meta, más un `deposit`, en una transacción SQL. Si las monedas difieren, se usa el esquema de transferencias entre monedas existente; el aporte cuenta lo que entra en la cuenta de la meta.
  - **Retirar:** `transfer` desde la cuenta de la meta hacia otra cuenta, más un `withdrawal`. El monto no puede pasar del progreso.
  - **Asignar lo que ya tengo:** `assign` sin transacción, hasta lo no asignado de la cuenta. Así entra el dinero que ya estaba (saldo inicial, intereses que registró el usuario).
  - **Liberar:** `release` sin transacción, hasta el progreso.
  - Editar, archivar y borrar.
- **No asignado de una cuenta** = saldo de la cuenta − Σ progreso de sus metas **no archivadas**. Si queda negativo (se gastó dinero de la cuenta), la cuenta y sus metas muestran "Faltan RD$ X para respaldar tus metas" *(decisión del diseño: avisar, no bloquear)*.
- **Transacciones de aportes y retiros:** solo lectura fuera de Metas, como los movimientos de préstamo. Borrar un aporte o retiro borra (lógico) el aporte y su transacción en una transacción SQL. Borrar una meta borra sus aportes; sus transferencias quedan como transferencias normales, editables.
- **Logro:** cuando progreso ≥ objetivo, la meta pasa a `achieved` con `achieved_on`. Si un retiro o liberación la baja de nuevo, vuelve a `active`. Archivar es manual; una meta archivada deja de contar en lo asignado y en las alertas.
- **Plantilla "Ahorro navideño":** prellena el nombre, `deadline` = 15 de diciembre (de este año si faltan ≥ 30 días, si no del siguiente) e icono.

### Ritmo y atraso (Dart puro)

- **Ritmo sugerido** (con fecha límite futura): `faltante / meses_restantes`, redondeado **hacia arriba** a la unidad mínima. `meses_restantes` = meses calendario desde hoy hasta la fecha límite, mínimo 1.
- **Sin fecha límite:** "a este ritmo llegas el …", con el promedio mensual neto de aportes de los últimos 3 meses. Si es ≤ 0, no se muestra.
- **Con intereses** (cuenta con perfil y tasa > 0): simulación mensual con el motor, usando el progreso de la meta como principal y el ritmo sugerido (o el promedio) como aporte. Muestra "con intereses estimados llegas el …" o, pasado 600 meses, "más de 50 años".
- **Atrasada:** meta `active` con fecha límite, `hoy > start_on` y progreso < `half_even(objetivo × días_transcurridos / días_totales)`.
- **Fecha pasada:** fecha límite < hoy sin lograr. También ámbar, con texto distinto.

### Alertas y notificaciones

- **Inicio:** la tarjeta ámbar de alertas existente suma "Meta atrasada · <nombre>", "Meta con fecha pasada · <nombre>" y "Certificado vence en N días · <cuenta>" (≤ 5 días, la misma constante de préstamos y tarjetas). Orden por urgencia; tocar lleva al detalle.
- **Notificación del sistema** (Android/Windows; Web no), fuente `savings` del `NoticeHub`, a las 09:00 local y **sin montos**:
  - Meta atrasada: el día 1 de cada mes siguiente mientras siga atrasada (se recalcula en cada sincronización: si se pone al día, el aviso se cancela solo).
  - Certificado: 5 días antes y el día del vencimiento.

### Respaldo

- JSON con `savings_profiles`, `savings_rates`, `savings_goals`, `goal_contributions`; sube `kBackupSchemaVersion`. Los respaldos v3 siguen importando.
- Validación: los rangos y `CHECK` de arriba; `transaction_id` existente y no de préstamo; signo según `kind`; fechas `YYYY-MM-DD`.
- **Fusión** (lección de R30, préstamos): perfil por cuenta y tasas por `(account_id, effective_on)` se resuelven por clave natural con último-escritor-gana, no por `id`, para no chocar con los índices únicos. Metas y aportes, por `id`.

### Tests

Motor de interés (arriba); ritmo y atraso; invariantes de aportes (signo, límites, no asignado, logro y vuelta a activa); migración v3 → v4; aportar y retirar en una transacción SQL; solo lectura de las transacciones vinculadas; alertas y avisos combinados; widget tests de perfil de cuenta, detalle con proyección y metas; respaldo ida y vuelta y fusión con tasas repetidas.

## Lo que queda al implementador

- Estructura de `lib/features/savings` (perfiles, tasas, motor) y `lib/features/goals`, y cómo se generaliza la tarjeta de alertas de Inicio.
- Textos del ARB, iconos y disposición fina (lista/detalle a ≥ 1024 dp).
- Formato de las tablas de proyección y de estimado vs. real.
- División en tareas del plan.
