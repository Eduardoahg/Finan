# Fase 3 · Parte 5 — Tarjetas y compras en línea: diseño

Fecha: 2026-12-12. Fuentes: `docs/ROADMAP.md` (Fase 3, parte 5), `docs/research/2026-12-11-rd-ahorro-prestamos.md` (tarjetas), diseño de préstamos `docs/superpowers/specs/2026-12-10-phase3-loans-design.md` y `docs/superpowers/specs/2026-12-12-phase3-rd-loans-design.md` (los extrafinanciamientos se apoyan en ellos; lo que no se dice aquí sigue como allí).

## Intención

Finan es para llevar **los gastos de cada persona**, no para hacer de banco (palabras del usuario: "no una app para un banco"). Esta parte cubre dos cosas del día a día en RD que hoy no se pueden llevar bien:

1. **Tarjetas de crédito:** saber cuánto llevas gastado desde el corte, cuánto tienes que pagar y cuándo, y seguir los extrafinanciamientos y compras en cuotas hasta terminarlos.
2. **Compras en línea:** antes de comprar, saber cuánto te va a salir en total en pesos (producto, courier, impuestos de aduana); después, cuando llega el paquete, anotar lo que pagaste de verdad y compararlo con lo estimado.

**Decisiones del usuario (2026-12-12):**
- Se quita el san del alcance y el impuesto 0.20 % a transferencias (detalle de banco).
- Compras en línea: la usaría **antes y después** de comprar.
- Tarjetas: interés y cargos **no se calculan**; el usuario los anota cuando salen en el estado de cuenta (misma postura que con el ahorro: la app nunca escribe en el libro algo que el usuario no registró o confirmó).
- Una moneda por cuenta: una tarjeta con balance en pesos y en dólares son dos cuentas.
- Caminos elegidos: extrafinanciamientos **sobre el módulo de préstamos** (A) y **registro de compra en línea** con lo estimado guardado (A).

## Objetivos

### Tarjetas

1. **Ciclo de la tarjeta** (cuentas `creditCard` con `statementDay` y `paymentDueDay`):
   - Fechas del ciclo actual: último corte, próximo corte, fecha límite de pago del último corte.
   - **Gastado desde el último corte:** suma de cargos (gastos y transferencias que salen de la tarjeta) con fecha posterior al último corte.
   - **A pagar del último corte:** deuda al cierre del último corte (saldo de la tarjeta en esa fecha, en positivo) menos los pagos hechos a la tarjeta después de ese corte, nunca menor que 0.
   - **Pago mínimo:** campo opcional que el usuario copia del estado de cuenta, por ciclo. Si no lo pone, no se muestra.
   - Se calcula con los movimientos existentes; no se guarda nada salvo el pago mínimo opcional.
2. **Aviso ámbar** antes de la fecha límite cuando "a pagar del último corte" > 0: en Inicio y en la tarjeta, 5 días antes (reemplaza el aviso de tarjeta actual, ver "Decisiones tomadas tras la revisión"), y el día de la fecha límite. Notificación del sistema sin montos (regla de ARCHITECTURE), como las de préstamos.
3. **Extrafinanciamientos y compras en cuotas** (sobre préstamos, ver "Enfoque"):
   - Dos tipos: **extrafinanciamiento** (el banco te da dinero en una cuenta tuya) y **compra en cuotas** (compraste algo y lo pagas en cuotas, con o sin interés).
   - Datos: tarjeta, nombre, monto, número de cuotas, tasa (0 permitido; mensual o anual como en préstamos), fecha de la primera cuota.
   - Vista dentro de la tarjeta: lista de planes con cuotas pagadas/total, próxima cuota, lo que falta por pagar.
   - Las cuotas aparecen en próximos movimientos y en la proyección, como las de préstamos.
   - **Cada cuota se anota sola** el día que vence (decisión del usuario, 2026-12-12: "que las anote sola"), porque el banco la carga a la tarjeta sin falta: el capital es transferencia del préstamo a la tarjeta (la deuda se mueve, no es gasto) y el interés es gasto cargado a la tarjeta.
     - Se genera al abrir la app y tras importar un respaldo, de forma idempotente (ejecutarlo dos veces no duplica), para todas las cuotas con fecha <= hoy; igual que el generador de recurrencias y el de solo rédito.
     - Los planes de tarjeta **no** tienen avisos de "cuota próxima / hoy", ni estado atrasada, ni mora.
     - El usuario puede deshacer la última cuota anotada (como "deshacer último pago" de préstamos); el generador no vuelve a anotar una cuota deshecha a mano hasta que el usuario la registre de nuevo (marca por cuota, decisión del builder cómo guardarla).
4. **Categoría "Intereses y cargos de tarjeta"** (gasto), creada como "Seguros" en la parte 4, para que el usuario anote intereses, mora, comisiones y seguro de la tarjeta.

### Compras en línea

5. **Couriers:** lista editable con nombre, precio por libra, cargo fijo por paquete y moneda de esos precios (USD o DOP). Valores de ejemplo vacíos: el usuario pone los de su courier.
6. **Calculadora (antes de comprar):**
   - Entradas: precio del producto, envío hasta Miami (USD), peso en libras (texto → décimas exactas, sin `double`), courier, arancel % (20 % por defecto, ajustable), tasa de cambio (la del día de la app, editable).
   - Cálculo:
     - **Valor CIF** = precio + envío a Miami.
     - **Impuestos** solo si CIF > límite (US$200 por defecto, ajustable en Ajustes): arancel = CIF × arancel %; ITBIS = (CIF + arancel) × 18 %. Ambos porcentajes ajustables en Ajustes.
     - **Courier** = peso redondeado hacia arriba a libra entera × precio por libra + cargo fijo (el redondeo es la práctica común; el usuario puede escribir el monto a mano).
     - **Total en pesos** = todo convertido con la tasa indicada.
   - Pantalla con el desglose y un aviso visible: "Es una estimación; aduanas y el courier deciden el monto final."
   - Se puede usar sin guardar nada, o **guardar como compra** (estado "pedida").
7. **Registro de compra en línea:**
   - Guarda la estimación (entradas y resultado) y estado: pedida → recibida (o cancelada).
   - **Al recibir:** el usuario anota los montos reales de cada parte (producto, courier, impuestos), cada una con cuenta, moneda, fecha y categoría (por defecto: la del producto la elige el usuario; courier y impuestos van a "Impuestos y aduana"). Cada parte es una transacción de gasto real, enlazada a la compra. El producto puede ya existir como gasto (lo pagaste con tarjeta al comprar): se puede **enlazar un gasto existente** en vez de crear uno.
   - Vista de la compra: estimado frente a real por parte y total, en pesos.
   - Lista de compras (pedidas arriba, luego recibidas) accesible desde Movimientos o Más.
8. **Categoría "Impuestos y aduana"** (gasto), creada al primer uso.

## No objetivos

- Calcular interés, mora o cargos de tarjeta; TAE; saldo promedio diario.
- Tarjeta con dos monedas en una sola cuenta.
- Importar estados de cuenta (eso es la Fase 5, correo + IA).
- Aranceles por tipo de producto; integración con couriers o rastreo de paquetes.
- Impuesto 0.20 % a transferencias. San.
- Selectivos al consumo y otros impuestos especiales (el usuario los suma al arancel % si aplican).

## Anti-objetivos (fracaso aunque funcione)

- Que la app escriba en el libro un interés, cargo o impuesto que el usuario no confirmó. Única excepción, decidida por el usuario: las cuotas de los planes de tarjeta, que se anotan solas en su fecha.
- Que pagar la tarjeta, mover capital de un extrafinanciamiento a la tarjeta o recibir el dinero de un extrafinanciamiento cuente como ingreso o gasto (son `transfer`). Sí son gasto: interés de cuota, compra en cuotas (el bien comprado, una vez), courier, impuestos.
- Contar dos veces una compra: el producto de una compra en línea enlazado a un gasto existente no crea otro gasto; una compra en cuotas registra el gasto del bien una sola vez, al crearla, no en cada cuota.
- Un centavo de diferencia entre la suma de cuotas y capital + interés (regla de préstamos), o entre el estimado mostrado y la suma de sus partes.
- Usar `double` en peso, porcentajes o tasas.
- Montos en notificaciones del sistema.

## Enfoque elegido y alternativas

**Extrafinanciamientos — A (elegido): préstamo con la tarjeta como acreedor.** Un plan de tarjeta es un `loan` `payable` con un vínculo nuevo `card_account_id` y un tipo (`extraFinancing` | `installmentPurchase`). Reutiliza calendario (método `none` sin interés o `french`/`flat` con interés), cuotas, pagos, próximos movimientos, alertas, respaldo y pruebas. La cuenta de pago de las cuotas es la tarjeta.
- Extrafinanciamiento: desembolso a la cuenta destino que elija el usuario (transferencia, como hoy).
- Compra en cuotas: sin desembolso a cuenta; al crearla se registra **un gasto** por el monto desde la cuenta oculta del préstamo, con la categoría que elija el usuario (el bien comprado), para que la deuda nazca del gasto y no de una transferencia.
- Las pantallas de tarjeta lo llaman "extrafinanciamiento" o "compra en cuotas"; en la lista de préstamos se muestran agrupados bajo su tarjeta o se ocultan (decisión del builder, ver abajo).
- B (descartado): tabla propia para cuotas de tarjeta. Repite lo que ya hacen los préstamos y suma superficie de pruebas.

**Compras en línea — A (elegido): tabla `online_purchases` + enlace en transacciones.** Guarda entradas y resultado de la estimación; las transacciones reales se enlazan con una columna nullable `online_purchase_id` y un rol (`product` | `courier` | `taxes`). Esquema v6 con migración y test; respaldo v6 (los v5 se importan sin compras).
- B (descartado): solo calculadora + etiqueta. No guarda lo estimado; se pierde la comparación que el usuario aceptó.

**Couriers:** tabla `couriers` (sincronizable más adelante). **Ajustes de aduana** (límite, ITBIS %, arancel % por defecto) en `user_settings`.

**Ciclo de tarjeta:** cálculo puro en dominio sobre transacciones existentes; el pago mínimo por ciclo se guarda en una tabla pequeña `card_statement_notes` (cuenta, fecha de corte, pago mínimo) o en el registro que el builder considere más simple, siempre sin `double`.

## Reglas de cálculo (dominio, Dart puro)

- Dinero en `int` minor + moneda; porcentajes en bp (18 % = 1800 bp, 20 % = 2000 bp); tasas de cambio `fxRateE8`; `BigInt` con `divRoundHalfEven`.
- Peso: entero en **décimas de libra** (`weightTenthsLb`); "3.5" → 35. Libras cobradas = techo(décimas / 10).
- Orden de redondeo de impuestos: arancel redondeado a centavos primero; ITBIS sobre (CIF + arancel redondeado). Cada parte se convierte a pesos y se redondea por separado; el total es la suma de las partes redondeadas (así nunca hay diferencia entre el total y la suma).
- Límite de minimis: comparación estricta `CIF > límite`; el límite se guarda en minor USD.
- Fechas de ciclo: el corte es el día `statementDay` de cada mes; si el mes no tiene ese día, el último día del mes. La fecha límite es el siguiente `paymentDueDay` posterior al corte (mismo ajuste de fin de mes).

## Pantallas (resumen)

- **Detalle de tarjeta:** bloque "Este ciclo" (gastado desde el corte, próximo corte), bloque "A pagar" (monto del último corte, fecha límite, pago mínimo si existe, botón Pagar tarjeta → transferencia existente), lista "Cuotas" (planes con progreso y botón para nuevo plan).
- **Nuevo plan de tarjeta:** tipo, nombre, monto, cuotas, tasa, primera cuota, cuenta destino (solo extrafinanciamiento) o categoría del bien (solo compra en cuotas).
- **Calculadora de compra:** formulario + desglose + "Guardar como compra".
- **Compra en línea:** estado, estimado vs. real, botón "Recibí el paquete" que abre el registro de partes.
- **Ajustes:** couriers y valores de aduana.
- Todo texto nuevo en `app_es.arb`; montos con `AmountText`; colores por tokens (ámbar para avisos de tarjeta).

## Decisiones tomadas tras la revisión del builder (llamadas de Claude, el usuario puede corregirlas)

1. **Aviso de tarjeta: reemplaza al actual.** Hoy `LoanNoticeBuilder` avisa 5 días antes si el saldo de la tarjeta es negativo, e Inicio usa la misma regla (`upcomingCardPayments`). Se cambia la regla a "a pagar del último corte > 0", se mantiene **5 días** antes (no 3) como valor global sin ajuste por tarjeta, y se añade el aviso del día de la fecha límite. Así hay un solo aviso por tarjeta. (Corrige el objetivo 2: sin ajuste por tarjeta, sin columna nueva.)
2. **Desembolso del extrafinanciamiento:** columna nueva `disbursement_account_id` (nullable) en `loans` (v6). Si está vacía, el desembolso sigue yendo a `payment_account_id` como hoy (préstamos existentes sin cambio). Los planes de tarjeta usan la tarjeta como cuenta de pago y la cuenta elegida como cuenta de desembolso. Edición y respaldo la incluyen.
3. **Compra en cuotas:** el gasto del bien **reemplaza** el saldo inicial de la cuenta oculta (no se suma), con fecha `startOn`. Al editar monto o fecha del plan, el módulo de préstamos actualiza ese gasto en la misma transacción SQL; al borrar el plan, se borra lógicamente. Es un movimiento del módulo de préstamos (no editable desde Movimientos), como el desembolso.
4. **Moneda de la estimación:** todo se muestra y guarda en la **moneda base** del usuario (DOP por defecto). La tasa usada es USD→base de la tabla de tasas del día, editable en la calculadora y guardada con la compra. El "real" usa `baseAmountMinor` de cada transacción, así ambos lados están en la misma moneda.
5. **Qué se puede enlazar como producto:** un gasto normal (no de préstamo), que no esté enlazado a otra compra; enlazar no cambia su monto ni su categoría. Si el producto se compró en cuotas, la compra se enlaza al **plan de tarjeta** (`product_loan_id`) y su "real" es el monto del plan; no se toca el gasto del plan.

## Lo que decide el builder

- Si los planes de tarjeta aparecen en la lista de Préstamos (agrupados) o solo dentro de la tarjeta.
- Dónde vive la entrada a "Compras en línea" (Movimientos o Más) siguiendo la navegación responsiva existente.
- Forma exacta de guardar el pago mínimo por ciclo.
- Nombres de columnas/tablas y partición en tareas (se sugiere: 1) esquema v6 + respaldo; 2) ciclo de tarjeta + aviso; 3) planes de tarjeta sobre préstamos; 4) couriers + ajustes + calculadora; 5) registro de compra y recepción; 6) cierre).

## Criterios de aceptación

- El desglose de la calculadora suma exactamente el total, en todos los casos de prueba (bajo y sobre el límite, peso con décimas, courier en USD y en DOP).
- Pagar una cuota de un plan mueve el capital del plan a la tarjeta (la deuda total tarjeta + plan solo crece por el interés de la cuota); el capital no aparece en ingresos ni gastos y el interés sí aparece como gasto.
- Una compra en cuotas aparece una sola vez como gasto en reportes, el día de la compra.
- Recibir una compra enlazando un gasto existente no crea un gasto duplicado.
- Migración v5 → v6 con test; respaldo v6 ida y vuelta; importar v5 funciona.
- `flutter analyze` 0, `flutter test` en verde, builds APK/Windows/Web.
