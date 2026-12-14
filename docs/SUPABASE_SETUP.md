# Configuración de Supabase (Fase 4, parte 1)

Proyecto: "Finan", ref `qzwlixitfherrdesthan`, región `us-east-2`. Este documento lista lo que debe hacer el usuario en el panel y cómo verificar. No contiene claves ni contraseñas y no debe contenerlas nunca.

## 1. Claves en `env/dev.json`

1. Copia `env/example.json` a `env/dev.json` (está en `.gitignore`; nunca se versiona).
2. En el panel: Project Settings -> API (o API Keys). Copia:
   - `SUPABASE_URL`: la "Project URL".
   - `SUPABASE_ANON_KEY`: la clave **publicable** (anon). Es pública por diseño; la protección es RLS.
3. **Nunca** uses ni copies la clave `service_role` o `secret` al cliente, al repo o a un chat.
4. Ejecuta con `flutter run --dart-define-from-file=env/dev.json`. Con alguna clave vacía la app arranca en Modo Solo Local (sin sección Cuenta).

## 2. SMTP de Gmail (correo del código)

El SMTP integrado de Supabase tiene un límite muy bajo, así que se usa SMTP propio con la cuenta `finan.app.2026@gmail.com`.

1. En la cuenta de Google activa la verificación en dos pasos y crea una **contraseña de aplicación**. La escribes tú directamente en el panel; nunca en el repo ni en un chat.
2. Panel -> Authentication -> Emails -> SMTP Settings -> Enable custom SMTP:
   - Host `smtp.gmail.com`, puerto `465`.
   - Usuario: la dirección de Gmail. Contraseña: la contraseña de aplicación.
   - Remitente (sender email): la misma dirección; nombre "Finan".
3. Límite práctico de Gmail: unos 500 correos al día. Supabase también limita el envío por usuario (HTTP 429; la app muestra espera de 60 s).

## 3. Plantilla del código

1. Panel -> Authentication -> Emails -> Templates -> "Magic Link".
2. El cuerpo debe mostrar el código con `{{ .Token }}` (no el enlace `{{ .ConfirmationURL }}`).
3. Authentication -> Sign In / Providers -> Email: longitud del código (OTP length) = `6`.

## 4. Pruebas manuales (las haces tú)

En Android, Windows y Web, con `env/dev.json` real:
- Pedir código, recibirlo por correo, entrar.
- Cerrar sesión: los datos locales siguen ahí.
- Eliminar cuenta: la cuenta desaparece del servidor; los datos locales siguen.
- Arranque sin red con una sesión guardada: la app abre en local sin error.
- Sesión guardada corrupta (borra o altera el valor en el almacén seguro): la app arranca en estado local sin error visible.

## 5. Probar el aislamiento (RLS)

No hay Supabase CLI, Docker ni `psql`. Se ejecuta con el conector MCP de Supabase: envía todo `supabase/tests/isolation_test.sql` en una sola llamada `execute_sql`. Resultado esperado: `[{"result":"ISOLATION OK"}]`; el script corre en una transacción y hace `rollback`. Detalle y comprobación de que no queda nada: `supabase/tests/README.md`.

Tras cualquier migración, revisa también el Security Advisor (`get_advisors`). El WARN 0029 sobre `delete_my_account` es intencional (ver `docs/ARCHITECTURE.md` §5.5).

## 6. Al añadir una tabla sincronizable

Nueva migración que reemplace `delete_my_account`, actualizar los arrays del test de aislamiento y el test de paridad (`test/supabase/schema_parity_test.dart`). Nunca editar una migración ya aplicada.
