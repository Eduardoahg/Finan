# Fase 5, parte 2: leer notificaciones de Android — diseño

Escrito y aprobado por el usuario el 2026-12-21.

## Para qué

El Banco Popular avisa cada compra con una notificación de su app. Hoy hay que copiar ese texto y pegarlo en Finan, o escribir el movimiento a mano. Esta parte deja que Finan, en Android, lea sola las notificaciones de las apps que el usuario elija y las mande a la bandeja "Pendientes de revisión" de la parte 1. Ahí el usuario aprueba, edita o descarta, igual que con un pegado.

Debe servir para cualquier banco de RD: las notificaciones pasan por los mismos lectores de la parte 1 (general + Popular). Los SMS del banco entran igual, porque la app de mensajes también publica notificaciones; no hace falta el permiso `READ_SMS`.

## Metas

- Interruptor "Leer notificaciones del banco", apagado por defecto, solo en Android.
- El usuario elige de una lista qué apps se escuchan. Las demás se ignoran en el acto.
- Las notificaciones llegan aunque Finan esté cerrada y no se pierden.
- Lo que el lector entiende queda como borrador en Pendientes, igual que un pegado.
- Lo que no entiende pero parece un movimiento va a Pendientes como «No la entendí», con su texto, para llenarlo a mano (opción B, elegida por el usuario el 2026-12-21).
- Sin paquetes nuevos: código propio en Kotlin (elegido por el usuario el 2026-12-21).

## No metas (esta parte)

- Gmail (pasa a la parte 3, con su propio diseño) e IA (parte 4).
- Windows y Web: ahí no existen las notificaciones del teléfono. Siguen con "Pegar alerta".
- Un lector específico para las notificaciones del Popular: no hay ejemplos (tampoco publicados en internet). Se escribe después con los primeros «No la entendí» reales, anonimizados.
- Aprobar automáticamente: nada entra al libro sin que el usuario lo apruebe.

## Lo que haría que fracase aunque funcione

- Que Finan guarde notificaciones de apps que el usuario no eligió (WhatsApp, correo, etc.).
- Que guarde códigos de verificación (OTP) o mensajes personales.
- Que una misma notificación cree dos pendientes (Android la vuelve a publicar al actualizarla).
- Que se pierdan las notificaciones que llegan con la app cerrada.
- Que algo entre al libro sin aprobación.
- Que el texto o los montos aparezcan en logs.

## Restricciones

- Reglas de CLAUDE.md (dinero en `int`, `AppLogger` sin datos, textos en el ARB, tokens de tema, `AmountText`).
- El texto de una notificación es **no confiable**: tamaño máximo, sin evaluar nada, mismos lectores acotados de la parte 1.
- Sin paquetes nuevos. El código nativo sigue el patrón de `ApkInstaller.kt` (`MethodChannel` con nombre `finan/...`).
- Cambio de esquema Drift: `schemaVersion` 8 → 9, migración y test.
- Se distribuye por GitHub, no por Play Store: la política de Play sobre `NotificationListenerService` no aplica hoy. Si algún día se publica en Play, hay que revisarla.

## Enfoques considerados

1. **Servicio propio en Kotlin con cola nativa** (elegido por el usuario). Un `NotificationListenerService` filtra por app, guarda lo necesario en una cola privada y Dart la vacía al abrir Finan. No suma paquetes y no pierde nada con la app cerrada.
2. **Paquete de pub.dev**. Menos código, pero casi todos entregan los avisos solo mientras el motor de Flutter corre: con la app cerrada se pierden. Suma una dependencia que vería todas las notificaciones del teléfono.

## Cómo funciona

### Activar

1. **Más > Pendientes de revisión > Leer notificaciones** (solo se muestra en Android).
2. Pantalla que explica qué hace, en lenguaje simple: "Finan leerá solo las notificaciones de las apps que elijas. Lo que encuentre irá a Pendientes; nada se registra sin tu aprobación."
3. Botón **Dar acceso** → abre `Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS`. Al volver, la pantalla comprueba si el acceso está dado.
4. **Elegir apps**: lista de apps instaladas que se pueden abrir (nombre e ícono), con buscador. Se obtiene con `<queries>` de `MAIN/LAUNCHER`, sin `QUERY_ALL_PACKAGES`. El usuario marca, por ejemplo, "Popular" y "Mensajes".
5. Con acceso dado y al menos una app marcada, el interruptor queda encendido.

```
Leer notificaciones                        [ ● ]
Acceso del sistema: dado ✓
Apps que Finan escucha
  [x] Popular
  [x] Mensajes
  [ ] WhatsApp
  …
[Abrir ajustes de Android]
```

**Apagar**: el servicio deja de guardar, la cola se borra y se ofrece abrir los ajustes de Android para quitar el acceso (una app no puede quitárselo sola).

### Servicio nativo (`android/.../NotificationCapture*.kt`)

- `NotificationListenerService` declarado en el `AndroidManifest` con `BIND_NOTIFICATION_LISTENER_SERVICE`.
- `onNotificationPosted`: si el interruptor está apagado o la app no está en la lista, retorna sin leer nada más.
- Ignora notificaciones `ongoing`, resúmenes de grupo (`FLAG_GROUP_SUMMARY`) y las de la propia Finan.
- Toma `title`, `text` y `bigText`, los une y recorta a **2 000 caracteres**.
- **Descarta siempre** las que parecen códigos de verificación: palabras «código», «clave», «OTP», «token», «contraseña», «PIN», «verificación», «code», «passcode», «password» (sin importar mayúsculas ni tildes). Así nunca se guarda un OTP.
- **Enmascara** cualquier secuencia de 8 o más dígitos, con separadores sueltos de espacio, guion, punto o barra (`[ \-./]`), dejando los últimos 4 (números de cuenta o tarjeta completos). Las fechas como 17/12/2026 o 17.12.2026 también se enmascaran (aceptado por el usuario, 2026-12-21).
- Guarda en la cola: id local, paquete, nombre visible de la app, `postTime` (ms UTC), clave de la notificación y el texto.
- **Cola**: archivo privado de la app (almacenamiento interno, otras apps no lo leen). Tope 200 entradas y 30 días; al pasarse, se borran las más viejas.
- La lista de apps y el interruptor viven en `SharedPreferences` privadas; Dart los escribe por el canal.

### Canal `finan/notifications`

- `status()` → `{accessGranted, enabled}`.
- `openAccessSettings()`.
- `listLaunchableApps()` → `[{package, label, iconPng}]`.
- `setConfig({enabled, packages})`.
- `drain()` → entradas de la cola (no las borra).
- `ack(ids)` → borra esas entradas. Se llama solo después de guardarlas en la base: si la app se cierra a mitad, no se pierde nada y la deduplicación evita repetir.
- `clear()`.

### Pasar la cola a Pendientes (Dart)

- Al iniciar la app y al volver a primer plano (después de desbloquear si hay PIN): `drain()`, procesar cada entrada, `ack()`.
- Cada entrada:
  1. Deduplicación por notificación: `message_id_hash` = SHA-256 de `paquete|clave|postTime` en `processed_messages` (la tabla que la parte 1 dejó vacía). Si ya está, se ignora.
  2. Se pasa el texto por `AlertReaders.read` (los mismos de la parte 1). Si no trae fecha, se usa la fecha local de `postTime`, no la de hoy.
  3. **Entendida** (hay monto) → borrador normal con `source = notification`. Duplicados, "Listo", cuenta por `last4` y declinadas: exactamente como en la parte 1. El texto no se guarda.
  4. **No entendida pero parece un movimiento** → pendiente «No la entendí» con el texto (ya recortado y enmascarado). "Parece un movimiento" = contiene una pista de dinero: `RD`, `US$`, `$`, `DOP`, `USD`, «pesos», «dólares», «monto», «consumo», «compra», «débito», «crédito», «transferencia», «depósito» o «retiro».
  5. **Sin pista de dinero** → se ignora. Así no se guardan mensajes personales de la app de SMS ni publicidad.
- `source_ref_hash` = SHA-256 del texto normalizado, como en el pegado: la misma alerta repetida no crea otro elemento.

### «No la entendí» en la bandeja

```
(?) No la entendí · Popular            19/12 3:41 p. m.
    "Consumo aprobado por 649.98 en HELADOS …"
    [Llenar a mano] [Descartar]
```

- **Llenar a mano** abre el formulario de movimiento vacío, con la fecha de la notificación y el texto visible arriba como referencia. Al guardar, el pendiente queda aprobado.
- No entra en "Aprobar listos".
- El texto se borra **al aprobar o descartar**. Si nadie lo decide, se purga a los 30 días con el resto.
- Mientras exista, el texto se muestra solo dentro de Finan y respeta el modo privacidad (se oculta como los montos).

### Aprobar

- Igual que en la parte 1. La transacción lleva `externalRef = 'notification|' + id del pendiente` y `origin = paste` (ver Decisiones 3).

## Datos

Migración v8 → v9 (tabla solo local):

- **`pending_items.source`**: el `CHECK` pasa a `email|paste|csv|ai|notification`. SQLite no cambia un `CHECK` en sitio: se reconstruye `pending_items` con `TableMigration` (tabla pequeña y local).
- **`pending_items.raw_text`**: text nullable, máx. 2 000. Solo lo llenan los «No la entendí»; se pone `NULL` al decidir.
- **`pending_items.source_label`**: text nullable, máx. 60 (nombre de la app, p. ej. "Popular").
- `processed_messages` no cambia; ahora sí se usa.

Las transacciones **no** cambian: no hay migración en Supabase.

Hay que actualizar:
- **ROADMAP, Fase 5**: nueva tarea "Notificaciones de Android (incluye SMS sin `READ_SMS`), opcional y apagada por defecto". Reordenar partes: 2 = notificaciones, 3 = Gmail, 4 = IA.
- **ARCHITECTURE §4** (columnas nuevas y `source`) y **§7** (módulo de notificaciones: servicio, cola, canal, filtros, privacidad).

## Seguridad y privacidad

- Solo se leen apps elegidas. Las demás se descartan antes de tocar el texto.
- Nunca se guardan OTP: filtro en el servicio nativo, antes de escribir la cola.
- Números largos enmascarados antes de escribir la cola.
- Texto guardado solo en «No la entendí», y solo hasta que se decide.
- Cola y preferencias en almacenamiento privado de la app.
- Nada de texto, montos, paquetes ni nombres de apps en `AppLogger` (ni en Kotlin: sin `Log.d` con contenido).
- Ninguna notificación crea transacciones: solo aprobar las crea (test).

## Tests

- **Dart, procesamiento de la cola** (con un canal falso): entendida → borrador; sin monto con pista de dinero → «No la entendí»; sin pista → nada; misma notificación dos veces → un pendiente; `ack` solo después de guardar; fecha desde `postTime` cuando el texto no trae fecha; nunca crea transacciones.
- **Filtros** (en Dart puro, espejo de las reglas nativas, para documentarlas con tests): OTP descartado, enmascarado de 8+ dígitos, recorte a 2 000.
- **Kotlin**: tests unitarios JVM del filtro (app no elegida, `ongoing`, OTP, enmascarado, tope de la cola) si el proyecto Android los admite sin dependencias nuevas; si no, se prueba a mano y se deja anotado.
- **Repositorio**: `raw_text` se borra al aprobar y al descartar; purga a los 30 días.
- **Migración 8 → 9**: datos existentes intactos, `source = notification` aceptado.
- **Widgets**: pantalla de ajustes (acceso dado / no dado, lista de apps), tarjeta «No la entendí» con Llenar a mano y Descartar, la opción no aparece fuera de Android.
- **Prueba manual en el teléfono**: activar, marcar "Popular", hacer una compra, abrir Finan y ver el pendiente.

## Lo que queda al constructor

- Nombres exactos de clases, archivos Kotlin y providers; orden de los commits.
- Formato de la cola (JSON por línea o similar), mientras respete topes y escritura atómica.
- Textos exactos en el ARB.
- Tamaño de los íconos de apps en la lista.

## Decisiones tomadas por mí (para revisar)

1. La lista de apps sale de las apps que se pueden abrir (`MAIN/LAUNCHER`), sin el permiso `QUERY_ALL_PACKAGES`.
2. Filtros fijos: OTP descartado siempre, números de 8+ dígitos enmascarados y texto recortado a 2 000 caracteres.
3. Las transacciones aprobadas desde una notificación usan `origin = paste` ("vino de una alerta"). Agregar `notification` obligaría a reconstruir la tabla de transacciones y a migrar Supabase. `externalRef` sí distingue el origen (`notification|…`).
4. «No la entendí» solo para textos con pista de dinero; el resto se ignora para no guardar mensajes personales.
5. La cola se procesa al abrir Finan o al volver a ella, no en segundo plano.
6. Gmail pasa a ser la parte 3 y la IA la parte 4.
7. Sin fecha en el texto, se usa la fecha de la notificación.
