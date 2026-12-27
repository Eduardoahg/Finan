# Reportar un problema (diseño corto)

Estado: pedido por Eduardo el 2026-12-22 («Créale un apartado para reportar problemas o bugs, que sea anónimo, desde la misma app, y que llegue al correo o no sé»). Eduardo dejó las decisiones en mis manos («Decide tú y empieza»); todo lo de abajo es decisión mía.

## Intención

Que cualquier persona pueda avisar de un fallo o proponer una idea desde Finan, sin identificarse, y que el aviso le llegue a Eduardo.

## Alcance

- Pantalla Más > Configuración > «Reportar un problema». Solo aparece con la nube configurada (sin Supabase no hay a dónde mandarlo).
- El reporte lleva: tipo (Error, Idea u Otro), el texto (10 a 2000 caracteres), la versión de la app y la plataforma (android, windows o web). Nada más: ni usuario, ni correo, ni id del equipo, ni IP.
- Se avisa en pantalla que no escriba montos, números de cuenta, nombres ni correos, y se muestra qué datos se envían.
- Sin conexión: falla con el aviso de siempre y el texto se queda en la pantalla. No hay cola para mandarlo después.
- Límite en la app: como máximo 5 reportes enviados en 24 horas desde cada equipo (decisión de Eduardo, 2026-12-22: «Opción 1, 5 por día»). Se cuenta en `app_meta` (`feedback.sent`, solo las horas de envío), así que sigue siendo anónimo; frena a una persona, no a un script que llame al servidor con la clave pública. Eduardo rechazó exigir sesión y un límite por cuenta en el servidor («No, déjalo anónimo»): acepta que con la clave pública alguien pueda llenar el tope global de 60 por hora.

Fuera de alcance: responder a quien reporta, adjuntar capturas, leer los reportes dentro de la app.

## Enfoques

1. Tabla en Supabase que solo se llena mediante una función. Simple y gratis; se leen en el panel de Supabase. **Elegido**, y se le suma el 2 cuando haya clave de correo.
2. Lo mismo, y además un correo por reporte (función Edge de Supabase y un servicio de correo como Resend). Necesita una clave en el servidor que tiene que crear Eduardo.
3. Descartados: Issues de GitHub (el repositorio es público, los reportes serían públicos) y abrir la app de correo del equipo (deja ver el correo de quien reporta: no es anónimo).

## Servidor

- Migración `20261222000100_bug_reports`: tabla `bug_reports` con RLS activo y sin políticas; los clientes no la pueden leer, cambiar ni borrar.
- Función `submit_bug_report(kind, message, app_version, platform)`, `security definer`, permitida para `anon` y `authenticated`. Valida con los `CHECK` de la tabla y limita a 60 reportes por hora en total (si la clave pública se filtra, no pueden llenar la tabla; el costo es que un ataque bloquea los reportes legítimos durante una hora). Desde `20261227000300_bug_report_daily_cap`, además, 100 cada 24 horas como máximo, y cada reporte se borra a los 45 días.
- Prueba: `supabase/tests/bug_report_test.sql` (se ejecuta con `execute_sql` y hace rollback).

## Correo (pendiente)

Para recibir un correo por reporte hace falta: una cuenta de Resend (gratis hasta 3000 correos al mes) o una contraseña de aplicación de la cuenta de Gmail de Finan; guardar esa clave como secreto de la función Edge; y un Database Webhook de Supabase en `insert` sobre `bug_reports` que llame a la función con un secreto compartido. Nada de eso va en el repositorio ni en la app.
