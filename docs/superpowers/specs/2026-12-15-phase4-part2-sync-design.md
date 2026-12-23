# Fase 4, parte 2: sincronización con Supabase — diseño

Fecha: 2026-12-15. Base: `main` 4e1a1b0. Partes previas: parte 1 (servidor y cuentas), puerta de entrada (login gate).
Fuentes: `docs/ARCHITECTURE.md` §4.1, §5, §6; `docs/ROADMAP.md` Fase 4.

## 1. Intención

El usuario quiere que **la misma cuenta muestre los mismos datos** en Android, Windows y Web, sin costo. Cada persona tiene su cuenta; nada se comparte entre usuarios. La app sigue siendo offline-first: todo funciona sin conexión y los cambios se suben al volver la red. Si dos dispositivos editan lo mismo, gana el cambio más reciente.

Hoy (parte 1) se puede iniciar sesión, pero nada se sube: los datos viven solo en cada dispositivo, en una única base local `finan`.

## 2. Metas, no-metas, anti-metas

**Metas**
- Subir y bajar cambios de las 23 tablas sincronizables, incrementalmente, con LWW por fila.
- Una base local separada por cuenta en cada dispositivo (decisión del usuario, opción B).
- Adoptar los datos que ya existen en el dispositivo cuando la cuenta está vacía en la nube.
- Criterio de aceptación del ROADMAP: editar la misma transacción en dos dispositivos sin conexión converge al mismo estado tras sync (test).

**No-metas** (esta parte)
- Realtime ("poke"): opcional en el ROADMAP; no entra. El diseño no lo necesita para ser correcto.
- Cifrado de la base local (SQLCipher): parte 4.
- Pantalla para fusionar duplicados semánticos (misma cuenta creada en dos equipos): no hace falta con la regla de adopción de §4.
- Compartir datos entre usuarios, sincronización selectiva.
- Escanear facturas (idea nueva del usuario): se anota en el ROADMAP como idea futura, no se diseña aquí.

**Anti-metas** (fallaría aunque "funcione")
- Perder datos sin avisar.
- Que una persona vea datos de otra cuenta en un equipo compartido.
- Subir datos de la cuenta A a la cuenta B.
- Montos duplicados o contados dos veces (repetidos tras bajar de la nube).
- Gastar batería o datos con sincronización en segundo plano.

## 3. Enfoques considerados

1. **Motor propio sobre Supabase** (elegido por el usuario). Push/pull incremental con el query builder de `supabase_flutter`, cursores por tabla, LWW en el trigger `sync_guard` que ya existe. Sin paquetes ni servicios nuevos. Coste: escribir y probar el motor.
2. **Servicio de sync externo** (PowerSync y similares). Descartado: otra cuenta y otros límites gratuitos, y cambia cómo se guardan los datos.
3. **Subir la base completa** como respaldo. Descartado: con ediciones sin conexión en dos dispositivos uno pisa al otro y se pierden datos.

## 4. Decisiones del usuario

- **Misma cuenta, mismos datos.** La nube es la fuente de verdad de la cuenta.
- **Adopción** (el usuario no tiene hoy datos importantes repartidos en varios dispositivos):
  - Cuenta **vacía** en la nube: el dispositivo que entra primero sube lo que tiene.
  - Cuenta **con datos**: el dispositivo muestra lo de la nube. Sus datos previos no se suben (se conservan aparte, ver §5.2).
- **Cerrar sesión: una base por cuenta (B).** Los datos de cada cuenta quedan guardados en el dispositivo, separados. Otra persona que entra no los ve. Al volver, la base se abre al instante, sin conexión, y solo baja lo que cambió. Sin cifrar por ahora.
- **Motor propio** (enfoque 1).

## 5. Diseño

### 5.1 Una base local por cuenta
- Nombre de base: `finan_<userId>` (UUID del usuario de Supabase). En Android/Windows es un archivo SQLite; en Web, el almacenamiento de `drift` con ese nombre.
- `appDatabaseProvider` pasa a depender del usuario de la sesión: abre `finan_<userId>`; al cambiar de usuario cierra la anterior y abre la nueva. Sin sesión no hay base abierta (la puerta de entrada ya impide llegar a pantallas con datos).
- Sin nube configurada (desarrollo/tests) se sigue usando `finan` como hoy.
- La base heredada `finan` (datos de antes de la sync) no se modifica, salvo al adoptarla (§5.2).
- **Borrado de `finan`** (*decisión del usuario, 2026-12-20; sustituye a "no se borra"*): la app la borra también, solo en estos dos casos: a) cerrar sesión con la casilla "Borrar también los datos de este dispositivo" marcada; b) cuenta eliminada desde la app en este dispositivo. Y solo si la adoptó esa misma cuenta. Nunca si no está adoptada, si la adoptó otra cuenta o si no se puede leer la marca (entonces no se borra nada y se avisa que quedó incompleto), ni en "cuenta borrada desde otro dispositivo". La marca de adopción se conserva. Un fallo se recuerda y se reintenta con las mismas garantías que `finan_<userId>`.
- **Borrar cuenta** borra también `finan_<userId>` del dispositivo.
- **Cerrar sesión** conserva la base por defecto (decisión B). *Decisión del diseño:* el diálogo de cerrar sesión ofrece además la casilla "Borrar también los datos de este dispositivo" (desmarcada), como ya promete ARCHITECTURE §6.1. Si hay cambios sin subir y se marca la casilla, se avisa que se pierden.
- **Cuenta borrada desde otro dispositivo** (*decisión del diseño*): si el servidor indica que el usuario ya no existe (la sesión no se puede renovar por usuario inexistente), la app cierra la sesión y borra `finan_<userId>` de ese dispositivo, porque la intención de borrar la cuenta es borrar sus datos. Un fallo de red nunca dispara este borrado.

### 5.2 Primer inicio de sesión de una cuenta en un dispositivo
Si ya existe `finan_<userId>`: se abre y se sincroniza. Si no:
1. Se consulta si la cuenta tiene datos en la nube (cualquier fila en `accounts`, `categories`, `transactions` o `user_settings`). Sin conexión no se puede decidir: se muestra "Necesitas conexión para la primera vez con esta cuenta" con reintentar.
2. **Cuenta vacía:**
   - Si existe la base heredada `finan` y el dispositivo no la adoptó antes (marca en almacenamiento del dispositivo, fuera de las bases): se **copia** a `finan_<userId>`, se asigna `user_id` a todas las filas, `sync_state = 1` y se hace el primer push. Se marca `finan` como adoptada por esa cuenta.
   - Si no: base nueva con el seed de categorías, todo pendiente de subir.
3. **Cuenta con datos:** base nueva **sin seed** y pull completo. Las categorías llegan de la nube, así no se repiten.

Así las categorías iniciales nunca se duplican: solo las crea (o adopta) el primer dispositivo de la cuenta.

### 5.3 Ciclo de sync
Según ARCHITECTURE §6.2, con estos detalles:
1. **Push**: tablas en orden de dependencias (padres antes que hijos; en `categories`, raíces antes que subcategorías). Lotes de ≤ 200 filas con `sync_state = 1`, `upsert` por `id` con `user_id` de la sesión. El trigger `sync_guard` descarta escrituras más viejas (LWW). Tras éxito, `sync_state = 0` solo si el `updated_at` local no cambió durante el envío.
2. **Pull**: por tabla, `server_updated_at > cursor − 5 s`, orden ascendente, páginas de 500. Upsert local con LWW por `updated_at`: una fila local pendiente (`sync_state = 1`) con `updated_at` mayor se conserva y se vuelve a subir.
3. **Cursores** por tabla en la base de la cuenta (nueva tabla local `sync_cursors`, o `app_meta` si basta; decisión del implementador). Se guarda el máximo `server_updated_at` recibido.
4. **Desfase de reloj**: en cada ciclo se lee la hora del servidor (nueva función RPC `server_now()` que devuelve ms; solo `authenticated`) y se guarda `clock_skew = servidor − local`. Las escrituras locales sellan `updated_at = ahora + clock_skew`.
5. **Filas rechazadas por el servidor** (violación de `CHECK`, etc.; un rechazo por FK, 23503, queda pendiente y se reintenta en el ciclo siguiente): no bloquean el resto. Se marcan con un estado de error (`sync_state = 2`), se registran con `AppLogger` sin montos ni nombres y se cuentan en la pantalla de estado. Se reintentan cuando la fila cambia otra vez.
6. **Disparadores**: al abrir la app con sesión, al volver a primer plano, 3 s después del último cambio local (debounce), cada 5 min solo en primer plano, y cuando `ConnectivityMonitor` pasa a "con conexión". Nunca en segundo plano. Backoff exponencial ante error (máx. 5 min). Un solo ciclo a la vez.
7. Los saldos nunca se sincronizan: se derivan de las transacciones.

### 5.4 Borrados físicos que hoy existen
El servidor no permite `DELETE` (borrado lógico). Hay que eliminar los borrados físicos de filas sincronizables:
- **Cuotas de préstamo** (`drift_loan_repository.dart`, regeneración del calendario). *Decisión del diseño:* el `id` de cada cuota es determinista, UUID v5 de `"<loanId>:<seq>"`. Regenerar el calendario **actualiza en su lugar** las cuotas que siguen existiendo (mismo `id`, `updated_at` nuevo) y marca como tombstone las de `seq` que ya no existen; las cuotas nuevas reciben su `id` v5. Así dos dispositivos que regeneran el mismo préstamo escriben las mismas filas y el LWW por fila converge: gana entera la regeneración más reciente, porque todas sus filas llevan el mismo `updated_at`. Tras cada pull de `loans`/`loan_installments`, una reconciliación local marca tombstone las cuotas vivas con `seq` mayor que el plazo del préstamo (caso: el dispositivo perdedor había creado cuotas que el ganador no conocía). Los pagos siguen apuntando a la misma cuota porque el `id` no cambia. El índice único `(user_id, loan_id, seq)` deja de chocar y no hace falta volverlo parcial; las cuotas existentes con `id` v7 se migran a `id` v5 en la migración local (con sus referencias en `loan_payments`) antes de la primera subida.
- **Restaurar respaldo** (`json_backup_service.dart`): hoy borra y reescribe tablas. Con sync: las filas que no están en el respaldo quedan como tombstones y las restauradas se escriben con `updated_at = ahora` (re-selladas) y `sync_state = 1`. Así el respaldo restaurado gana en la nube y resuelve el caso de préstamos de ARCHITECTURE §6.2 (R30). `user_settings` conserva el `id` de la fila existente (no se crea otra).
- **Fusionar respaldo** (*decisión del diseño*): conserva su sentido LWW (no se re-sella); solo cambia que los borrados físicos pasan a tombstones. Un préstamo del respaldo que gana se reescribe completo con `updated_at = ahora` (préstamo como unidad, igual que ARCHITECTURE §9/R30), así sus cuotas no pierden contra versiones más nuevas de la nube.
- **Respaldo de otra cuenta** (*decisión del diseño*): si el respaldo trae `user_id` distinto del de la sesión (o no trae ninguno y esta base no tiene filas con esos `id`: es de antes de las cuentas y no lo adoptó esta), restaurar y fusionar **regeneran todos los `id`** (con sus referencias) antes de escribir. Los datos entran como nuevos en esta cuenta.

### 5.4b Filas con distinto `id` y la misma clave natural
Varias tablas tienen índices únicos que no son el `id` (p. ej. ocurrencia de recurrencia por regla + fecha, `user_settings` por usuario, tasa de ahorro por día, cambio de tasa de préstamo por día, nota de estado de cuenta, aporte a meta, rol de compra, garantía). Dos dispositivos pueden crear la misma "cosa" con `id` distintos. *Decisiones del diseño:*
1. **Evitarlo con `id` deterministas** donde la fila nace de una regla: ocurrencias de recurrencias (UUID v5 de `"<ruleId>:<dueOn>"`), cuotas (§5.4), pagos automáticos de cuotas de tarjeta con sus movimientos, categorías que crea la app y `user_settings` (UUID v5 del `user_id`). Lo generado lleva un sello bajo, derivado de su vencimiento, para no pisar nunca una edición del usuario (ARCHITECTURE §6.2). Así ambos dispositivos generan la misma fila y aplica el LWW normal; nunca se cuenta un monto dos veces.
2. **El generador de recurrencias no publica** ocurrencias de una cuenta hasta terminar el primer pull de la sesión (y, al volver a primer plano, el ciclo de ese momento), para ver primero lo que otro dispositivo ya publicó.
3. **Para el resto, gana la fila del servidor**: si el push recibe violación de unicidad (23505) o el pull trae una fila que choca con una local de otro `id`, la fila local se marca tombstone, sus referencias se re-apuntan a la del servidor y se guarda la del servidor. Es un camino esperado y probado, no un error; `sync_state = 2` queda solo para rechazos de validación reales.
   - *Excepción (2026-12-22): el enlace de un gasto a una compra en línea.* Un gasto que el servidor ya conoce existe por sí mismo: si pierde el choque, solo pierde el enlace, nunca se borra. El que se creó sin conexión al recibir la compra sí queda tombstone, para no contarlo dos veces.
   - *Una fila ya sincronizada que pierde el choque no se sube:* en el servidor ya no tiene esa clave y su versión nueva viene en camino.

### 5.5 Pantalla y avisos
- **Más > Cuenta** muestra el estado: "Sincronizado hace X min", "N cambios por subir", o "N cambios no se pudieron subir" (filas con error). Botón "Sincronizar ahora".
- El aviso "Sin conexión" existente ya promete que los cambios se suben al volver; con esta parte se cumple.
- Primera vez con cuenta que tiene datos: indicador de carga "Bajando tus datos…" hasta terminar el pull inicial.
- Textos nuevos en `app_es.arb`.

### 5.6 Servidor (migraciones nuevas)
- `server_now()` (§5.3).
- Revisar que los índices únicos de claves naturales del servidor coincidan con los locales, para que §5.4b detecte el choque igual en ambos lados.
- Ninguna tabla nueva en el servidor. Si se añadiera alguna, seguir la regla de ARCHITECTURE §5.5 (`delete_my_account`, test de aislamiento, test de paridad).

## 6. Restricciones
- Reglas duras de CLAUDE.md: dinero en `int`, sin `double`; RLS; sin `DELETE` desde cliente; consultas tipadas; logs sin datos sensibles; sin paquetes nuevos sin permiso (no se necesitan).
- Cambio de esquema local: subir `schemaVersion` (hoy 6), migración y test de migración.
- Web: `int` exacto hasta 2^53; los montos están limitados a 10^15 por `CHECK`, así que caben.
- Capa gratuita: 500 MB, pausa del proyecto tras 7 días sin actividad (§5.4 de ARCHITECTURE).
- Tablas solo locales (no se sincronizan): `recurring_pending_notices`, `app_meta`, `sync_cursors`.

## 7. Pruebas
- Motor contra un servidor falso en memoria que imita LWW, `server_updated_at` y RLS por usuario.
- Convergencia: dos dispositivos falsos editan la misma transacción sin conexión, sincronizan en distinto orden y terminan iguales (criterio del ROADMAP).
- Adopción: cuenta vacía + base heredada; cuenta vacía sin base heredada; cuenta con datos (sin seed, sin duplicar categorías); base heredada ya adoptada por otra cuenta.
- Cambio de cuenta: A cierra sesión, entra B, B no ve nada de A; vuelve A y ve lo suyo sin conexión.
- Cuotas: dos dispositivos regeneran el mismo préstamo sin conexión y convergen; migración de `id` v7 → v5 con pagos re-apuntados.
- Recurrencias con publicación automática en dos dispositivos: una sola transacción por ocurrencia.
- Choque de clave natural (push 23505 y pull): gana el servidor, la local queda tombstone y sus referencias apuntan a la del servidor.
- Restaurar y fusionar respaldo con tombstones; respaldo de otra cuenta con `id` regenerados.
- Cerrar sesión con y sin borrar datos; cuenta borrada desde otro dispositivo.
- Filas rechazadas no bloquean al resto.
- Migración local v6 → v7 y prueba de paridad con el servidor.

## 8. Lo que queda al implementador
- Forma exacta del mapeo fila Drift ↔ JSON de Supabase (genérico por tabla o explícito), siempre que el test de paridad lo cubra.
- Dónde guardar cursores y `clock_skew`, y la marca de "base heredada adoptada".
- Tamaños de lote y tiempos exactos dentro de lo descrito.
- Orden de tareas del plan.
