# Fase 4, parte 3: bloqueo de la app y privacidad

Estado: aprobado por Eduardo el 2026-12-20, con los dos paquetes nuevos. En construcción en la rama `feat/app-lock`.

## Para qué
Que quien coja el teléfono o se siente en la PC no vea las finanzas con solo abrir Finan. A Eduardo no le preocupa nadie en concreto: quiere una protección normal en Android, Windows y Web.

**Objetivos:** PIN en las tres plataformas; huella o rostro en Android; bloqueo automático; recuperar un PIN olvidado sin perder datos; funcionar sin conexión.

**Fuera de alcance:** cifrar la base local (parte 4), Windows Hello, sincronizar el PIN, borrar datos por intentos fallidos.

**Sería un fracaso si:** deja fuera a la persona sin salida, pierde datos, o molesta tanto que se acaba apagando.

**Límite conocido:** bloquea la pantalla, no los archivos. Quien pueda copiar la base de datos o manipular el almacenamiento del navegador puede saltárselo. Más > Seguridad lo dice en una línea.

## Alternativas
- **A. PIN propio (elegida por Eduardo el 2026-12-20).** Igual en las tres plataformas y no toca los datos.
- B. PIN y base cifrada. Protege también los archivos, pero obliga a convertir la base y en Web no sirve igual.
- C. Bloqueo del dispositivo. Lo más simple, pero deja fuera la Web y lo abre quien sepa el PIN del teléfono.

## Decidido por Eduardo
- Alternativa A, con lo que se le propuso junto a ella: opcional, en Más > Seguridad; bloqueo al minuto, ajustable; el PIN olvidado se recupera con el código del correo.

## Cómo se ve
```
   Bloqueo                          Más > Seguridad
 ┌──────────────────┐   ┌────────────────────────────────┐
 │      (logo)      │   │ Bloquear con PIN          [●]  │
 │ Escribe tu PIN   │   │ Cambiar PIN                 >  │
 │   ● ● ● ○ ○ ○    │   │ Huella o rostro (Android) [●]  │
 │   1   2   3      │   │ Bloquear al salir     1 minuto │
 │   4   5   6      │   │ Ocultar al cambiar de          │
 │   7   8   9      │   │   ventana (Windows/Web)   [●]  │
 │  (huella) 0  ⌫   │   │ Impedir capturas (Android)[○]  │
 │ Olvidé mi PIN    │   └────────────────────────────────┘
 └──────────────────┘
```
PIN equivocado: «PIN incorrecto. Te quedan 2 intentos antes de esperar.» En espera: «Demasiados intentos. Prueba de nuevo en 0:28.», con el teclado desactivado.

## Comportamiento
**Activar, cambiar y quitar**
- Activar pide el PIN dos veces: 6 dígitos. Se rechazan los de un solo dígito repetido y las escaleras (123456, 654321).
- Cambiarlo, quitarlo o activar la huella pide antes el PIN actual. Los fallos cuentan igual que en la pantalla de bloqueo.

**Cuándo se bloquea**
- Siempre al arrancar el proceso o recargar la página. El estado se lee antes del primer fotograma: nunca se ve un instante de Inicio.
- Al volver, si pasó el tiempo elegido: al momento, 1 minuto (por defecto), 5 o 15. En Android cuenta desde que la app deja de verse; en Windows y Web, desde que la ventana pierde el foco.
- En Windows y Web, también tras 5 minutos sin tocar teclado ni ratón con Finan delante. Es el caso de dejar la PC sola.
- Se mide con la hora del dispositivo. Si la hora retrocede, se bloquea.
- El diálogo de huella no cuenta como salir de la app.

**Desbloquear**
- Al abrir, Android ofrece la huella una vez; cancelar deja el teclado. Solo biometría, no el PIN del teléfono. Sirve cualquier huella registrada en el teléfono, y la opción lo avisa.
- En Windows y Web se puede teclear el PIN con el teclado físico.
- Al desbloquear se vuelve a donde se estaba, con los formularios a medias intactos.

**Intentos fallidos**
- Cinco seguidos sin espera. Después: 30 s, 1 min, 5 min, 15 min y 1 h en cada fallo siguiente. Nunca se borran datos.
- El intento se guarda antes de comprobar el PIN, para que cerrar la app no lo perdone. Contador y espera sobreviven al reinicio. Si la hora retrocede durante una espera, la espera empieza de nuevo. Adelantar el reloj la salta: aceptado.
- Durante la espera la huella sigue disponible. Acertar por cualquier vía pone el contador a cero.

**PIN olvidado**
- «Olvidé mi PIN» envía un código al correo de la cuenta en sesión; el correo se muestra en parte oculto y no se puede cambiar. Con el código correcto se crea otro PIN. Los datos no se tocan.
- Sin conexión, lo dice y deja reintentar.
- En una compilación sin nube no hay recuperación: se avisa al activar y la opción no aparece. Las versiones publicadas tienen nube.

**Cuentas**
- El PIN es de una cuenta en un dispositivo. Cerrar sesión o eliminar la cuenta lo borra. Entrar con otra cuenta borra el de la anterior.
- Si la sesión caduca sola, la app muestra Bienvenida y el PIN se conserva para cuando vuelva la misma cuenta.

**Privacidad**
- Ocultar al cambiar de ventana: cubre Finan mientras no tenga el foco. Solo con el bloqueo activo; encendido por defecto y se puede apagar para copiar datos de otra ventana.
- Impedir capturas (Android 13 o posterior): activa `FLAG_SECURE`; apagado por defecto. La vista de apps recientes sigue oculta siempre. En Android 12 o anterior las capturas ya están bloqueadas y la opción no aparece.
- «Ocultar montos» se recuerda entre aperturas, por dispositivo.
- Con el bloqueo activo, los avisos del sistema no muestran montos.

## Cómo se construye
- **`lib/features/app_lock/`.** Dominio: `PinPolicy` (PIN válido), `AttemptPolicy` (esperas), `AutoLockPolicy`, `LockSettings`, interfaces `LockRepository`, `PinHasher`, `BiometricAuth`. Datos: almacén seguro, Argon2id, `local_auth`. Presentación: `AppLockGate`, pantalla de bloqueo, página de Seguridad, recuperación.
- **`AppLockGate`** va en el `builder` de `MaterialApp.router`, por fuera de todo lo demás. Bloqueada, mantiene vivo el contenido pero sin pintarlo, sin foco, sin accesibilidad y sin atajos; también tapa diálogos y mensajes. No es una ruta: así no se pierde dónde se estaba. Necesita su propio `Navigator` para el campo del código. La sincronización y las recurrencias siguen funcionando debajo.
- **Arranque.** `bootstrap` lee el bloqueo y lo pasa como override. Se aplica si la cuenta en sesión es la del PIN.
- **Guardado.** Un registro JSON en `flutter_secure_storage`: versión, cuenta, sal, hash y sus parámetros, intentos, espera y ajustes. Nunca el PIN, nunca en Drift, respaldos, sync ni logs. Si existe pero no se puede leer, la app queda bloqueada y solo vale la recuperación por correo; nunca se abre sola.
- **Hash.** Argon2id con sal aleatoria de 16 bytes y comparación en tiempo constante. Parámetros de partida: 19 MiB, 2 pasadas, 1 hilo. En Android y Windows corre en un isolate. Se mide en Android y en Web: si supera 1 s se baja la memoria, y los parámetros guardados permiten cambiarlos después. Medido el 2026-12-20: 19 MiB tardaba 1,0–1,8 s; quedó en 8 MiB, unos 0,47 s en Web y en el emulador. Con 6 dígitos, el hash no resiste un ataque a los archivos copiados; lo que protege son las esperas.
- **Recuperación.** No puede usar `requestCode`/`verifyCode` tal cual: cambian el estado de la sesión y el router saltaría a Bienvenida. `AuthRepository` gana dos métodos para confirmar la identidad de la cuenta en sesión, que no emiten estados y comprueban que el usuario devuelto es el mismo.
- **Android.** `MainActivity` pasa a `FlutterFragmentActivity`, permiso `USE_BIOMETRIC` y tema `AppCompat`; lo exige `local_auth`. Hay que volver a probar el instalador de actualizaciones, que usa esa actividad.

## Paquetes nuevos (requieren el OK de Eduardo)
| Paquete | Versión | Para |
|---|---|---|
| `cryptography` | 2.9.0 | Argon2id, en Dart puro. Servirá para el respaldo cifrado de la parte 4. |
| `local_auth` | 3.0.4 | Huella y rostro en Android. |

Ambos estaban previstos en `ARCHITECTURE.md` §1. Sin cambios de esquema ni en Supabase.

## Pruebas
- Dominio: PIN válido, esperas, reloj que retrocede, bloqueo por tiempo e inactividad.
- Datos: el PIN no aparece en lo guardado; registro ilegible deja bloqueado; el intento se guarda antes de comprobar.
- Widgets: no se ve contenido antes del PIN; tapa diálogos; conserva un formulario a medias; recuperación con otra cuenta rechazada; cerrar sesión borra el PIN; cambio de cuenta.
- En dispositivo: huella en emulador Android, actualización dentro de la app tras cambiar la actividad, teclado en Windows y Web, tiempo del hash.

## Decisiones mías, para revisar
6 dígitos (venía de `ARCHITECTURE.md`); las esperas; los 5 minutos de inactividad en Windows y Web; ocultar al cambiar de ventana encendido; capturas permitidas por defecto; PIN por cuenta y borrado al cerrar sesión; avisos sin montos.

## Al terminar
Actualizar `ARCHITECTURE.md` §6.4 y `ROADMAP.md`. Publicar una versión nueva requiere otro OK.
