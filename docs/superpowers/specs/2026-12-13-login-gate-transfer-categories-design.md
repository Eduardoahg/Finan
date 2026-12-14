# Login obligatorio, aviso sin conexión, pago por transferencia y selector de categorías — Diseño

Fecha: 2026-12-13. Aprobado por el usuario (mensajes del 2026-12-14 UTC: "si, a las dos cosas (el login y la transferencia)" y "Sí, arranca" al selector de categorías).

## Intención

Tras probar la parte 1 de la Fase 4, el usuario pidió:

1. Que lo primero al abrir la app sea iniciar sesión (hoy abre en Inicio y la cuenta está escondida en Más > Cuenta).
2. Dos caminos separados: **Iniciar sesión** y **Crear cuenta**, en dos pantallas.
3. Un aviso arriba cuando la app se usa sin conexión.
4. Que pagar algo por transferencia (p. ej. una compra cara) se entienda como **gasto**: hoy el botón "Transferencia" del formulario significa mover dinero entre cuentas propias y confunde.
5. Un selector de categorías más agradable que el desplegable largo.

## Decisiones del usuario

- **Primer uso:** requiere internet e iniciar sesión. **Con sesión guardada** la app entra directo a Inicio aunque no haya conexión. **Sin sesión:** Bienvenida → Iniciar sesión / Crear cuenta (obligatorio).
- **Dos pantallas** separadas para iniciar sesión y crear cuenta.
- **Aviso sin conexión** arriba en toda la app.
- **Transferencia:** aprobada la propuesta (renombrar, aviso con atajo a Gasto, "Pagado a", nota de seguridad).
- **Categorías:** aprobado el selector visual (buscador, recientes, cuadrícula, subcategorías como chips).
- **Sin paquetes nuevos:** la conexión se detecta probando el servidor (no `connectivity_plus`).

## Diseño

### 1. Puerta de entrada (solo con nube configurada)

- `cloudEnabled == false` (sin claves en `env/*.json`): todo sigue como hoy (Modo Solo Local, sin puerta, sin aviso). Queda **solo para desarrollo y tests**.
- `cloudEnabled == true`: el router redirige toda ruta a `/welcome` si no hay sesión, y `/welcome…` a `/` si la hay. El estado se lee **síncrono** del repositorio (`AuthRepository.current`) para que el primer frame ya decida bien; el router se refresca con cada cambio de `authStateProvider`.
- Rutas nuevas (fuera del shell, sin barra de navegación): `/welcome`, `/welcome/sign-in`, `/welcome/sign-up`, `/welcome/code` (correo y modo viajan en `extra`, nunca en la URL; sin `extra` → `/welcome`). Se eliminan `/more/account/email` y `/more/account/code`.
- **Bienvenida:** logo `assets/branding/logo.png`, botón principal "Iniciar sesión", botón secundario "Crear cuenta".
- **Iniciar sesión:** título, campo correo, botón "Enviar código". Envía el OTP con `shouldCreateUser: false`. Si el correo no tiene cuenta → "No encontramos una cuenta con ese correo" con botón "Crear cuenta" (lleva a crear cuenta con el correo ya escrito).
- **Crear cuenta:** igual, con `shouldCreateUser: true`. Si el correo ya existía, el código igual le deja entrar.
- **Código:** la pantalla de 6 dígitos actual, reutilizada para ambos modos (reenviar usa el mismo modo).
- **Más > Cuenta:** solo muestra el correo, "Cerrar sesión" y "Borrar cuenta". Al cerrar sesión o borrar la cuenta la puerta lleva a Bienvenida; los datos locales se conservan.
- Sin conexión en Bienvenida: el envío falla con `NetworkFailure` ("Sin conexión…"); no hace falta lógica extra.

**Riesgo aceptado (mi decisión):** el mensaje "No encontramos una cuenta" revela si un correo está registrado (enumeración). Se acepta por usabilidad, como pidió el usuario; el límite de envíos de Supabase lo frena.

### 2. Aviso sin conexión

- `ConnectivityMonitor` (core, Dart puro + `Timer`): ejecuta una sonda inyectada al arrancar, cada 60 s si hay conexión y cada 15 s si no, y bajo demanda (`checkNow`, al volver la app a primer plano). Emite `bool` solo cuando cambia.
- Sonda Supabase: `from('accounts').select('id').limit(1)` con límite de 5 s. Cualquier respuesta del servidor (incluido un error `PostgrestException`, p. ej. sin sesión) = hay conexión; error de transporte o tiempo agotado = sin conexión.
- `OfflineBanner` arriba de toda la app (también en Bienvenida), solo con nube configurada. Texto: **"Sin conexión. Tus datos se guardan en este dispositivo y se subirán cuando vuelva la conexión."** Color de alerta (ámbar), icono `cloud_off` + texto (el color no es el único indicador).
- **Aviso al usuario:** la subida real llega con la sincronización (parte 2). Hasta entonces el texto adelanta un comportamiento que aún no existe; el usuario fue avisado.

### 3. Pago por transferencia (formulario de movimiento)

- El segmento "Transferencia" se muestra como **"Entre mis cuentas"** (solo en el formulario; el enum y los listados no cambian — mi decisión, para no tocar reportes ni filtros).
- Con "Entre mis cuentas" elegido, aparece un aviso: "¿Le pagaste a alguien por transferencia? Regístralo como gasto." con botón **"Registrar como gasto"**, que cambia a Gasto con método "Transferencia bancaria" y conserva monto y cuenta origen.
- En Gasto con método "Transferencia bancaria": el campo de contraparte se llama **"Pagado a (opcional)"** (en vez de "Comercio (opcional)") y bajo Descripción sale la ayuda: **"Por seguridad, anota solo los últimos 4 dígitos de la cuenta a la que transferiste."**

### 4. Selector de categorías

- `CategoryPickerField` reemplaza el desplegable del formulario de movimiento: muestra icono (`AppIcons.of`), color (`TokenAvatar`) y nombre de la elegida, o "Sin categoría".
- Al tocarlo abre `showCategoryPicker`: hoja inferior (< 600 dp) o diálogo (≥ 600 dp), con:
  1. Buscador (sin distinguir mayúsculas ni tildes) que filtra principales y subcategorías.
  2. **Recientes:** hasta 6 categorías usadas en los últimos movimientos no borrados de ese tipo (ingreso/gasto), más reciente primero.
  3. **Cuadrícula** de categorías principales (icono + nombre). Sin subcategorías → se elige y cierra. Con subcategorías → se despliegan debajo como chips, el primero "<Nombre> (general)" elige la principal.
  4. "Sin categoría" al final.
- Cancelar (cerrar sin elegir) no cambia la selección.
- Solo el formulario de movimiento en esta entrega (las reglas recurrentes conservan su desplegable).

### 5. Logo

- `assets/branding/logo.png` (2048×2048, fondo blanco) se declara en `pubspec.yaml` y se muestra en Bienvenida sobre una tarjeta blanca redondeada (se ve bien en modo oscuro). El icono de app y la nueva paleta llegan en otra entrega, cuando el usuario cierre la paleta.

## No objetivos

- Sincronización de datos (parte 2).
- Icono de app, paleta nueva, cambios a otros formularios de categoría.
- Paquetes nuevos.

## Documentos a actualizar

ARCHITECTURE §5/§6 (puerta de entrada, Modo Solo Local solo para desarrollo, aviso sin conexión), ROADMAP (Fase 4), `docs/SUPABASE_SETUP.md` (flujo de prueba nuevo).
