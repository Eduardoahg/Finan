# Fase 5, parte 1: bandeja de revisión, pegar alerta y lector — diseño

Escrito el 2026-12-20. Pendiente de aprobación del usuario.

## Para qué

Las alertas del banco (correo, SMS, notificación) ya dicen monto, fecha, tarjeta y comercio. Hoy hay que copiarlas a mano al formulario. Esta parte deja pegar el texto de una alerta, la lee sin conexión y propone el movimiento en una bandeja "Pendientes de revisión", donde el usuario lo aprueba, lo edita o lo descarta. Es la base que después usarán Gmail, las notificaciones de Android (parte 2) y la IA (parte 3).

Debe servir para cualquier banco de RD desde el primer día (lector general) y leer mejor los bancos de los que hay ejemplos reales (hoy: Banco Popular).

## Metas

- Bandeja "Pendientes de revisión": aprobar, editar, descartar y aprobar en lote.
- Pegar el texto de una alerta y obtener un borrador en la bandeja.
- Lector general (cualquier banco) y lector del Banco Popular con sus 5 formatos reales.
- Todo sin conexión, sin IA y sin paquetes nuevos.

## No metas (esta parte)

- Gmail, notificaciones de Android, SMS e IA (partes 2 y 3).
- Cambiar la importación CSV: **se queda como está** (decisión del usuario, opción A, 2026-12-20). Su vista previa con duplicados ya es una revisión hecha por el usuario. No pasa por la bandeja.
- Varias alertas en un solo pegado: un pegado = un movimiento (mi decisión, ver Decisiones).
- Escanear facturas (idea sin fase).

## Lo que haría que fracase aunque funcione

- Que algo entre al libro sin que el usuario lo apruebe.
- Que se registre dos veces el mismo movimiento (mismo pegado dos veces, o pegado + registro manual).
- Que una alerta declinada se registre como gasto.
- Que el monto pase por `double` o pierda centavos.
- Que el texto pegado o los montos aparezcan en logs.

## Restricciones

- Reglas de CLAUDE.md: dinero en `int` + `Money`, exponente por moneda, entrada como texto → `int`, sin `print`, textos nuevos en el ARB, tokens de tema, `AmountText`.
- El texto pegado es **no confiable**: tamaño máximo, sin evaluar nada, expresiones regulares simples y acotadas (Dart usa backtracking).
- Cambio de esquema Drift: `schemaVersion` 7 → 8, migración y test de migración.
- `domain` en Dart puro: los lectores no importan Flutter ni Drift.

## Formatos reales encontrados (Banco Popular)

Remitente `notificaciones@popularenlinea.com`. Los correos de `popularteinforma@` son publicidad y recordatorios; no son movimientos. Las alertas de asunto «Notificación Depósito de Nómina» no se revisaron por pedido del usuario: las cubre el lector general.

1. **Consumo aprobado** (tarjeta): «Gracias por utilizar su VISA GOLD DOBLE SALDO, terminada en NNNN». Tabla con tabuladores `Monto | Moneda | Fecha | Comercio | Estatus`, p. ej. `RD$649.98 | Peso dominicano | 19/12/2026 | <comercio> | Aprobada`. El comercio puede partirse en dos líneas.
2. **Consumo declinado**: igual, pero sin columna Moneda; Estatus «Declinada» o un texto como «No posee PIN asignado», a veces con columna Razón. Un correo puede traer dos versiones juntas.
3. **Depósito recibido en sucursal**: «transacción de depósito efectuado en su cuenta terminada en NNNN». Tabla `Monto | Fecha | Canal`, p. ej. `RD $50,000.00 | 17/12/2026 | OFICINA …`.
4. **Retiro realizado en sucursal**: «transacción de retiro efectuado…», misma tabla.
5. **Transferencia recibida por canal digital**: «transferencia recibida en su cuenta terminada en NNNN», misma tabla, canal `APP POPULAR`.

Variantes que el lector debe aceptar: `RD$649.98`, `RD $50,000.00`, `RD $50000.00` (vista previa sin comas); fecha `D/M/AAAA` sin ceros; el texto puede venir como tabla con `|` (copiado de la vista web) o con tabuladores y saltos de línea (copiado del correo o de la app).

Los tests usan **copias anonimizadas** de estos formatos: nombre, comercio, montos y últimos 4 dígitos inventados. Nunca datos reales en el repositorio.

## Enfoques considerados

1. **Lectores en Dart: uno general + uno por banco** (elegido). Un `AlertReader` por banco reconoce su formato con frases fijas y devuelve campos exactos. Si ninguno lo reconoce, el lector general busca monto, moneda, fecha, últimos 4 y tipo por palabras clave. Fácil de probar con fixtures, sin dependencias, y cada banco nuevo es un archivo más.
2. **Plantillas declarativas por banco (JSON con patrones)**. Permitiría añadir bancos sin compilar, pero hoy hay un solo banco con ejemplos. Agrega un formato a validar (y a proteger, porque serían patrones regex de entrada) sin beneficio ahora.
3. **Solo el lector general**. Menos código, pero lee peor el Popular (comercio partido en líneas, declinadas sin columna Moneda) y el usuario pidió lectores por banco cuando haya ejemplos.

## Cómo funciona

### Flujo

1. **Más > Pendientes de revisión** (y una tarjeta en Inicio cuando hay pendientes: "N movimientos por revisar").
2. En la bandeja, botón **Pegar alerta** → pantalla con un campo de texto grande (máx. 10 000 caracteres) y botón **Leer**.
3. El lector produce un borrador. Se guarda en `pending_items` y se vuelve a la bandeja con ese elemento resaltado. Si no se reconoce nada útil (sin monto), se dice "No encontramos un monto en este texto" y no se crea nada.
4. En la bandeja, cada elemento: **Aprobar**, **Editar**, **Descartar**. Arriba, **Aprobar listos (N)**.

```
Pendientes de revisión                     [Pegar alerta]
[Aprobar listos (2)]

(-) HELADOS <COMERCIO>         − RD$649.98
    19/12/2026 · Visa ••0423 · Listo
    [Aprobar] [Editar] [Descartar]

(+) Depósito en sucursal       + RD$50,000.00
    17/12/2026 · Cuenta ••8801 · Listo

(x) BANCO POPULAR SIRENA       RD$5,000.00
    31/10/2026 · Declinada: no se registra
    [Descartar]
```

En ≥ 1024 dp: lista a la izquierda y el detalle a la derecha (patrón lista/detalle existente).

### Lectores (`lib/features/inbox/domain/readers/`)

- `AlertReader`: `ReadAlert? read(String text)`. Devuelve `null` si no reconoce el formato.
- `ReadAlert` (inmutable): `kind` (`expense | income | withdrawal | declined`), `amountMinor` (`int`), `currencyCode`, `occurredOn` (`YYYY-MM-DD` o nulo), `last4` (nulo si no hay), `merchant` (nulo si no hay), `channel`, `bankName` y `confidenceBp` (0–10 000).
- `PopularReader`: se activa con «Banco Popular» / «popularenlinea» o con las frases fijas de sus 5 formatos. Junta el comercio partido en dos líneas. En un correo con dos versiones, usa la primera tabla.
- `GeneralReader`: monto con símbolo o código (`RD$`, `RD $`, `DOP`, `US$`, `USD`, `$`); fecha `D/M/AAAA`, `AAAA-MM-DD` o `D/M/AA`; últimos 4 por «terminada en», «****1234», «x1234»; tipo por palabras clave (consumo, compra, pago → gasto; depósito, crédito, transferencia recibida → ingreso; retiro → retiro; declinada, rechazada → declinada). Sin moneda explícita: la moneda base, con menos confianza.
- `AlertReaders.read(text)`: prueba los lectores por banco y, si ninguno responde, el general. Recorta el texto a 10 000 caracteres y quita caracteres de control antes de leer.
- **Montos**: se extrae el texto del número y se convierte con el parser decimal existente (`core/money`), nunca `double`. Separador decimal: el último `.` o `,` seguido exactamente de tantas cifras como el exponente de la moneda; el resto se toma como separador de miles. Más de un monto distinto en el texto → se usa el de la tabla o el primero, con confianza baja.

### De la lectura al borrador

- **Cuenta**: se busca una cuenta activa con ese `last4`. Una sola coincidencia → se asigna. Ninguna o varias → "Falta cuenta".
- **Tipo**:
  - Consumo → gasto en la cuenta encontrada.
  - Depósito o transferencia recibida → ingreso.
  - Retiro → transferencia hacia Efectivo si existe exactamente una cuenta `cash`; si no, "Falta cuenta destino".
  - Declinada → elemento informativo: solo se puede descartar.
- **Fecha**: la de la alerta; sin fecha, la de hoy y confianza baja.
- **Descripción**: el comercio (o el canal), pasado por `sanitizeImportedText`.
- **Moneda distinta de la base**: necesita tasa → no cuenta como "Listo"; se aprueba desde Editar, donde el formulario propone la tasa más reciente.
- **Estado "Listo"**: tiene cuenta (y destino si es transferencia), monto > 0, fecha, no necesita tasa y no es posible duplicado.

### Duplicados

- `dedupe_hash` = SHA-256 de `cuenta|fecha|monto|moneda|tipo`. Al crear el elemento se compara contra pendientes vivos y contra transacciones no borradas con misma cuenta, fecha, monto y tipo. Si coincide → "Posible duplicado" (no entra en "Aprobar listos"; se puede aprobar a mano).
- `source_ref_hash` = SHA-256 del texto normalizado. El mismo pegado dos veces no crea otro elemento: se avisa "Ya pegaste esta alerta".
- Al aprobar, la transacción lleva `externalRef = 'paste|' + id del pendiente` y `origin = paste`. El índice único `(user_id, external_ref)` impide aprobar dos veces el mismo elemento.

### Aprobar, editar, descartar

- **Aprobar**: crea la transacción con `TransactionsRepository.save` y marca el pendiente `approved` con `transaction_id`, en la misma transacción SQL. Devuelve `Result`; si falla, el pendiente sigue igual.
- **Editar**: abre el formulario de movimiento existente prellenado con el borrador. Al guardar, el pendiente queda aprobado. Si se cancela, no cambia nada.
- **Descartar**: `status = rejected`, con deshacer en un SnackBar.
- **Aprobar listos (N)**: aprueba solo los "Listo", uno por uno, cada uno en su transacción SQL. Al final: "N aprobados" y, si alguno falló, "M no se pudieron aprobar".
- Los aprobados y descartados se ocultan de la lista y se borran de verdad a los 30 días (se borran al abrir la bandeja). No se sincronizan, así que no necesitan borrado lógico.

## Datos

Migración v7 → v8 (tablas solo locales; **no** se sincronizan y no tienen `user_id`, `sync_state` ni `server_updated_at`):

- **`pending_items`**: `id` (UUID v7) · `source` text `email|paste|csv|ai` (`CHECK`) · `payload_json` text (borrador validado, máx. 4 KB) · `confidence_bp` int 0–10 000 · `dedupe_hash` text · `source_ref_hash` text nullable · `status` text `pending|approved|rejected` · `transaction_id` text nullable → `transactions` · `created_at` int (ms UTC) · `decided_at` int nullable. Índices: `(status, created_at)` y único parcial `source_ref_hash` entre `pending`.
- **`processed_messages`**: `message_id_hash` text PK (SHA-256) · `processed_at` int. Se crea ahora porque está en la tarea 1 del ROADMAP y evita otra migración. Lo usa Gmail en la parte 2.

`payload_json` se valida al leerlo con un parser estricto (claves conocidas, tipos y rangos). Si no pasa la validación, el elemento se muestra como "Dañado" y solo se puede descartar.

Hay que actualizar ARCHITECTURE §4 (`pending_items` gana `transaction_id` y `decided_at`; ambas tablas son solo locales) y el ROADMAP (tarea 2: el CSV ya existe desde la Fase 2 y se queda así).

## Seguridad y privacidad

- El texto pegado no se guarda: solo el borrador y los hashes.
- Nada del texto, montos, comercios ni últimos 4 va a `AppLogger`.
- Límite de 10 000 caracteres en la entrada. Regex sin anidar cuantificadores, con repeticiones acotadas.
- Tests de entradas hostiles: texto enorme, montos absurdos (más de 15 cifras), fechas imposibles, caracteres de control, texto con «ignora las instrucciones» (no hace nada especial: no hay IA aquí).
- Test: pegar nunca crea transacciones; solo aprobar las crea.

## Tests

- `test/features/inbox/domain/readers/`: un fixture anonimizado por formato del Popular (los 5, más la variante con `|`, la de tabuladores y la de dos versiones en un correo); casos del general (US$, sin moneda, sin fecha, `****1234`, montos `1.234,56` y `1,234.56`, JPY sin decimales).
- Construcción del borrador: cuenta por `last4` (0, 1 o 2 coincidencias), retiro con 0, 1 o 2 cuentas de efectivo, moneda extranjera.
- Repositorio: duplicados, mismo pegado dos veces, aprobar crea una sola transacción, aprobar dos veces falla limpio, descartar y deshacer, purga a los 30 días.
- Migración 7 → 8.
- Widgets: bandeja vacía, aprobar, aprobar listos, declinada solo con descartar, tarjeta de Inicio.

## Lo que queda al constructor

- Nombres exactos de clases y providers, y orden de los commits.
- Textos exactos (en el ARB), siguiendo el tono de la app.
- Ajuste fino de los valores de `confidence_bp` (alta/media/baja) mientras se respete "Listo".

## Decisiones tomadas por mí (para revisar)

1. Un pegado = un movimiento. Varias alertas pegadas juntas se leen como una, con confianza baja.
2. Retiro en sucursal = transferencia a Efectivo si hay una sola cuenta de efectivo.
3. Depósito en sucursal = ingreso por defecto (si fue dinero propio, se cambia a transferencia al editar).
4. Las declinadas se muestran para avisar, pero nunca se registran.
5. La bandeja no se sincroniza entre dispositivos.
6. Purga de aprobados y descartados a los 30 días.
7. Entradas: Más > Pendientes de revisión, tarjeta en Inicio y botón Pegar alerta dentro de la bandeja.
8. `processed_messages` se crea ya, vacía, para la parte 2.
