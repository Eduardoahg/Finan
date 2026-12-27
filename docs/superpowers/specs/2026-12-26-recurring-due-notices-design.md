# Avisos de recurrencias el día que toca, con hora opcional

Pedido por el usuario el 2026-12-26: «los avisos de las recurrentes» no funcionan, y quiere poder poner una hora además de la fecha, opcional.

## Causa

Los avisos solo existían para lo que ya estaba en "Por confirmar", a los 15, 25, 30 y 45 días. El día de la ocurrencia no se programaba nada, y una regla automática no avisaba nunca. Además:

- "Hacer recurrente" no volvía a programar los avisos.
- El permiso de Android se pide una sola vez, al guardar la primera regla. Si se negó, o si la regla llegó de otro dispositivo, no había aviso ni forma de saberlo en la app.

## Qué cambia

1. **Aviso el día que toca**, para reglas automáticas y de confirmar. Se programan por adelantado las próximas 5 ocurrencias de cada regla, dentro del límite común de 64 avisos. Se renuevan cada vez que se abre la app.
2. **Hora del aviso (opcional)** por regla: `recurring_rules.notice_minute`, minutos desde medianoche en hora local (0–1439), null = 09:00. Solo gobierna el aviso: el movimiento se sigue registrando por fecha, al abrir la app.
3. **Tarjeta en Recurrencias** cuando Android tiene bloqueados los avisos, con un botón que abre los ajustes del sistema. No se pide el permiso al abrir la app (decisión de la fase 3).

Los recordatorios de 15/25/30/45 días no cambian y siguen a las 09:00.

## Reglas

- Pausada, borrada o terminada: sin aviso. Registrar o saltar una ocurrencia de una regla de confirmar cancela su aviso.
- Regla automática ya registrada hoy: el aviso de hoy se mantiene si su hora no ha pasado, incluso si era la última ocurrencia. Si no, crear una regla que empieza hoy y abrir la app dejaría la prueba sin aviso.
- El movimiento original de "Hacer recurrente" no avisa: ya lo registró el usuario.
- Sin montos en el texto: solo nombre y fecha.
- Android usa alarmas inexactas (sin permiso de alarmas exactas): el sistema puede retrasar el aviso hasta una hora si se programó con días de antelación (visto en el emulador: `window=+1h`); el campo de la hora lo dice. Windows avisa a la hora indicada. En Web no hay avisos con la pestaña cerrada.

## Sincronización

- Local: esquema v10, columna nullable. La migración borra el cursor de `recurring_rules` para volver a bajar las reglas: sin eso, una hora puesta en otro dispositivo mientras este tenía la versión vieja no llegaría nunca.
- Supabase: `20261227000100_recurring_notice_minute.sql`, columna nullable con `CHECK`. **Se aplica antes de publicar** una versión con la columna: sin ella, el servidor rechaza las reglas de la versión nueva.
- Versiones anteriores: siguen sincronizando. No envían la columna, así que no borran la hora guardada.

## Avisos puntuales (0.9.6)

Pedido por el usuario el 2026-12-26: «Sí, que sean puntuales». Reemplaza la decisión de usar solo alarmas inexactas.

- Permiso `SCHEDULE_EXACT_ALARM`. En Android 14 o más nuevo lo da el usuario en los ajustes del sistema. No se usa `USE_EXACT_ALARM`: no pide nada, pero está reservado a apps de alarma y calendario.
- Sin el permiso todo sigue como antes: alarmas inexactas, hasta una hora tarde.
- Vale para todos los avisos (recurrencias, préstamos, tarjetas y metas): comparten el programador.
- El permiso se consulta en cada sincronización y forma parte del `payload`, así que al darlo o quitarlo se reprograma lo pendiente al volver a la app.
- Recurrencias muestra una tarjeta «Los avisos pueden llegar tarde» con «Permitir» y «Ahora no» (se recuerda por dispositivo). El texto del campo de la hora solo habla de retraso si el permiso falta.
- Límite de Android: si el usuario quita el permiso, el sistema borra las alarmas exactas. Los avisos vuelven, inexactos, la próxima vez que abra Finan.
