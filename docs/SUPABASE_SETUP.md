# Configuración de Supabase (Fase 4, parte 1)

Proyecto: "Finan", ref `qzwlixitfherrdesthan`, región `us-east-2`. Este documento lista lo que debe hacer el usuario en el panel y cómo verificar. No contiene claves ni contraseñas y no debe contenerlas nunca.

## 1. Claves en `env/dev.json`

1. Copia `env/example.json` a `env/dev.json` (está en `.gitignore`; nunca se versiona).
2. En el panel: Project Settings -> API (o API Keys). Copia:
   - `SUPABASE_URL`: la "Project URL".
   - `SUPABASE_ANON_KEY`: la clave **publicable** (anon). Es pública por diseño; la protección es RLS.
3. **Nunca** uses ni copies la clave `service_role` o `secret` al cliente, al repo o a un chat.
4. Ejecuta con `flutter run --dart-define-from-file=env/dev.json`. Con alguna clave vacía la app arranca en Modo Solo Local (sin puerta de entrada, sin aviso de conexión ni sección Cuenta); ese modo es solo para desarrollo y tests.

## 2. SMTP de Gmail (correo del código)

El SMTP integrado de Supabase tiene un límite muy bajo, así que se usa SMTP propio con la cuenta `finan.app.2026@gmail.com`.

1. En la cuenta de Google activa la verificación en dos pasos y crea una **contraseña de aplicación**. La escribes tú directamente en el panel; nunca en el repo ni en un chat.
2. Panel -> Authentication -> Emails -> SMTP Settings -> Enable custom SMTP:
   - Host `smtp.gmail.com`, puerto `465`.
   - Usuario: la dirección de Gmail. Contraseña: la contraseña de aplicación.
   - Remitente (sender email): la misma dirección; nombre "Finan".
3. Límite práctico de Gmail: unos 500 correos al día. Supabase también limita el envío por usuario (HTTP 429; la app muestra espera de 60 s).

## 3. Plantilla del código

La app llama a `signInWithOtp` con `shouldCreateUser: true` desde "Crear cuenta" y con `shouldCreateUser: false` desde "Iniciar sesión" (un correo sin cuenta no se registra: la app muestra "No encontramos una cuenta con ese correo"). Un correo **nuevo** que crea cuenta recibe la plantilla "Confirm signup"; uno **ya registrado** recibe "Magic Link". Hay que editar las dos, o los correos nuevos reciben un enlace sin código.

1. Panel -> Authentication -> Emails -> Templates -> "Magic Link" y también "Confirm signup".
2. En ambas, el cuerpo debe mostrar el código con `{{ .Token }}` (no el enlace `{{ .ConfirmationURL }}`). Mismo texto corto en las dos, por ejemplo: "Tu código de Finan es: {{ .Token }}".
3. Authentication -> Sign In / Providers -> Email: longitud del código (OTP length) = `6`.
4. En el mismo lugar, "Email OTP Expiration": la documentación indica que el máximo es 86400 s. Recomendado: `600` (10 minutos); cualquier valor entre 600 y 3600 es razonable. Cuanto más largo, más tiempo para adivinar el código.
5. "URL permitidas" (Authentication -> URL Configuration) no hace falta: el login no usa redirección.

Nota: la documentación de Supabase (guía "Passwordless email logins" y la referencia de `signInWithOtp`) confirma que un usuario nuevo se registra automáticamente y que el correo lleva código si la plantilla contiene `{{ .Token }}` y enlace si contiene `{{ .ConfirmationURL }}`. La guía solo nombra la plantilla "Magic Link"; que un correo nuevo use "Confirm signup" es el comportamiento del servidor de auth, por eso se comprueba con el punto de abajo.

## 4. Pruebas manuales (las haces tú)

En Android, Windows y Web, con `env/dev.json` real:
- La app abre en Bienvenida (sin sesión guardada), con el logo y los botones "Iniciar sesión" y "Crear cuenta".
- Crear cuenta con un correo nuevo: recibir el código de 6 dígitos (no un enlace) y entrar. Repetir con un correo ya registrado: también debe recibir código y entrar.
- Iniciar sesión con un correo desconocido: debe salir "No encontramos una cuenta con ese correo" con el botón "Crear cuenta", que abre crear cuenta con el correo ya escrito.
- Iniciar sesión con un correo registrado: recibir el código y entrar a Inicio.
- Con sesión guardada, cerrar y abrir la app: entra directo a Inicio. Sin red, debe salir el aviso "Sin conexión…" arriba y desaparecer al volver la conexión.
- Cerrar sesión: vuelve a Bienvenida y los datos locales siguen ahí.
- Eliminar cuenta: la cuenta desaparece del servidor, la app vuelve a Bienvenida y los datos locales siguen.
- Sincronización entre dos dispositivos (primero con la misma cuenta en Windows y Web; **documentada, aún no ejecutada**):
  1. Crear un gasto en Windows y comprobar que aparece en Web (tras unos segundos o al volver a primer plano).
  2. Cortar la red en ambos, editar el mismo movimiento en cada uno, volver a conectar y comprobar que en los dos queda la edición más reciente.
  3. Cerrar sesión, entrar con otra cuenta y comprobar que no se ven los datos de la primera.
  4. Volver a entrar con la primera cuenta, sin conexión, y comprobar que sus datos están ahí (base local por cuenta).
  5. Opcional: cerrar sesión marcando "Borrar también los datos de este dispositivo" y comprobar que al volver a entrar con conexión los datos bajan de nuevo.
- Arranque sin red con una sesión guardada: la app abre en local sin error.
- Sesión guardada corrupta (borra o altera el valor en el almacén seguro): la app arranca en estado local sin error visible.

## 5. Migraciones ya aplicadas

Las 13 migraciones de `supabase/migrations/` ya están aplicadas en el proyecto. Para comprobarlo: Panel -> Database -> Migrations (lista de migraciones aplicadas; debe coincidir con los archivos de la carpeta POR NOMBRE, no por versión: se aplicaron por MCP y las versiones del servidor difieren de las marcas de tiempo de los archivos; ver tabla en `docs/ARCHITECTURE.md` §5.0). No hace falta volver a aplicarlas. La última, `user_settings_appearance` (aspecto de la app sincronizado), se aplicó el 2026-12-27. `server_now` (función RPC que da la hora del servidor al motor de sync) la puede ejecutar `authenticated` y `anon` no (verificado).

## 6. Probar el aislamiento (RLS)

No hay Supabase CLI, Docker ni `psql`. Se ejecuta con el conector MCP de Supabase: envía todo `supabase/tests/isolation_test.sql` en una sola llamada `execute_sql`. Resultado esperado: `[{"result":"ISOLATION OK"}]`; el script corre en una transacción y hace `rollback`. Detalle y comprobación de que no queda nada: `supabase/tests/README.md`.

Tras cualquier migración, revisa también el Security Advisor (`get_advisors`). Avisos conocidos:
- 0029 sobre `delete_my_account`: intencional (ver `docs/ARCHITECTURE.md` §5.5).
- Los de `bug_reports` (RLS sin políticas y función `security definer` ejecutable por `anon`): intencionales (ver `docs/ARCHITECTURE.md` §5.0).
- `auth_leaked_password_protection` ("Leaked password protection is currently disabled"): es un ajuste del panel de Auth, sin relación con las migraciones. La app no usa contraseñas (solo OTP). Conocido; pendiente de que el usuario decida si lo activa.

## 7. Al añadir una tabla sincronizable

Nueva migración que reemplace `delete_my_account`, actualizar los arrays del test de aislamiento y el test de paridad (`test/supabase/schema_parity_test.dart`). Nunca editar una migración ya aplicada.
