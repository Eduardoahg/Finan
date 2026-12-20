# Fase 4, parte 4: endurecimiento

Estado: alcance elegido por Eduardo el 2026-12-20 (opción A). Diseño pendiente de su aprobación.

## Para qué
Que los datos no queden legibles fuera de la app: en un archivo de respaldo, en la copia automática de Android o por código ajeno en la versión Web.

**Objetivos:** respaldo cifrado con contraseña en las tres plataformas; datos de Finan fuera de la copia de Android; la Web solo carga código propio y solo se conecta a lo necesario.

**Fuera de alcance:** cifrar la base local; cifrar el CSV; guardar o recuperar la contraseña del respaldo; respaldos automáticos; publicar la Web.

**Sería un fracaso si:** un respaldo correcto no se puede abrir, un respaldo antiguo deja de funcionar, o la Web deja de arrancar.

**Límite conocido:** la base del dispositivo sigue sin cifrar. Quien pueda copiar ese archivo lo lee.

## Alternativas
- **A. Sin cifrar la base (elegida por Eduardo el 2026-12-20).** No toca los datos actuales.
- B. Todo lo de A y cifrar la base en Android y Windows. Protege el archivo copiado a otro equipo, pero obliga a convertir la base y, si se pierde la clave, se pierde lo no sincronizado. Se puede añadir después.

## 1. Respaldo cifrado
```
 Exportar
 ┌──────────────────────────────────────────┐
 │ Respaldo cifrado                         │
 │   Todo, protegido con una contraseña     │
 │ Respaldo sin cifrar (JSON)               │
 │   Cualquiera que tenga el archivo lo lee │
 │ Movimientos (CSV)                        │
 │   Para Excel. Sin cifrar                 │
 └──────────────────────────────────────────┘
```
**Crear**
- Pide la contraseña dos veces, con opción de mostrarla. Mínimo 10 caracteres, sin otras reglas. Se usa tal como se escribe, sin recortar espacios.
- Avisa antes de guardar: «Si olvidas esta contraseña, nadie podrá abrir este respaldo. Finan no la guarda».
- El archivo se llama `finan-respaldo-cifrado-AAAA-MM-DD.json`.
- El respaldo sin cifrar pide confirmación antes de guardarse.

**Restaurar**
- La misma opción de hoy acepta ambos archivos. Si está cifrado, pide la contraseña y sigue con el resumen habitual.
- Si no abre: «Contraseña incorrecta o archivo dañado». Deja reintentar, sin límite de intentos. No cambia ningún dato.
- Los respaldos sin cifrar, antiguos o nuevos, se siguen importando igual.
- Las versiones 0.0.8 y anteriores no abren respaldos cifrados; el texto de la versión nueva lo dirá.

**Formato**
- JSON: `format` = `finan-backup-encrypted`, `version` = 1, `kdf` (nombre, memoria, iteraciones, hilos, sal), `cipher` (nombre, nonce) y `data` en base64. Dentro va el respaldo JSON actual completo, sin cambios.
- Cifrado AES-256-GCM. Clave con Argon2id: 19 MiB, 2 iteraciones, 1 hilo. Sal de 16 bytes y nonce de 12, nuevos en cada archivo. La cabecera va autenticada: cambiarla impide abrir el archivo.
- La cabecera es entrada no confiable. Antes de calcular nada se rechaza otra versión, otro algoritmo, más de 64 MiB de memoria, más de 10 iteraciones, más de 4 hilos o tamaños de sal y nonce distintos.
- El límite de 20 MB se mantiene para el contenido descifrado. El archivo cifrado puede llegar a 28 MB por el base64.
- El cálculo corre fuera del hilo de la interfaz en Android y Windows. En Web la página se detiene mientras calcula la clave; antes se muestra «Cifrando…» o «Abriendo…».
- Ni la contraseña ni la clave se guardan ni se registran en logs.

## 2. Copia automática de Android
- El manifiesto desactiva la copia (`allowBackup="false"`) y unas reglas de extracción excluyen todos los datos, tanto de la copia en la nube como del traspaso directo entre teléfonos (Android 12 o posterior).
- Consecuencia: al cambiar de teléfono los datos no pasan solos. Se recuperan iniciando sesión, si la sincronización está al día, o con un respaldo.

## 3. Web
- Política de seguridad (CSP) en `web/index.html`: por defecto solo el propio sitio. Sin scripts incrustados ni `unsafe-eval`; se permite WebAssembly (`wasm-unsafe-eval`), que Flutter y la base necesitan, y estilos incrustados, que usa Flutter.
- Conexiones permitidas: el propio sitio, `https://*.supabase.co` y `wss://*.supabase.co`. El comodín evita escribir la dirección del proyecto en un repositorio público; a cambio, no distingue entre proyectos de Supabase.
- El motor gráfico se sirve desde el propio sitio: la compilación Web pasa a ser `flutter build web --no-web-resources-cdn`. Se actualizan `CLAUDE.md` y `docs/`.
- Flutter descarga de `fonts.gstatic.com` los signos que Inter no tiene, como emojis. Se permite solo ese sitio; bloquearlo mostraría cuadros vacíos en notas con emojis.
- En desarrollo (`flutter run -d chrome`) la recarga en caliente puede necesitar permisos que esta política niega. Si ocurre, la política se añade solo al compilar, no se relaja la publicada.
- Impedir que otra página incruste Finan (`frame-ancestors`) exige una cabecera del servidor; una etiqueta HTML no sirve. Queda anotado para cuando se publique la Web.

## Cómo se construye
- `lib/features/backup/domain/`: interfaz `BackupCipher`, regla de contraseña y límites de la cabecera. `data/`: implementación con `cryptography` 2.9.0, ya instalado. Sin paquetes nuevos.
- `JsonBackupService` no cambia: recibe el texto ya descifrado.
- Los textos nuevos van a `app_es.arb`, y los de la pantalla de respaldo se migran al tocarla.
- No cambia el esquema de la base ni Supabase.

## Cómo se prueba
- Cifrar y abrir devuelve el mismo texto; dos archivos del mismo respaldo son distintos; contraseña errónea, un byte cambiado o cabecera alterada fallan sin tocar datos.
- Cabeceras fuera de límites se rechazan sin calcular la clave. Un archivo fijo de ejemplo debe seguir abriéndose en versiones futuras.
- Respaldo antiguo sin cifrar: se importa igual. Contraseñas con tildes, espacios y emojis.
- Pantallas: contraseñas distintas o cortas, cancelar, reintentar.
- Android: comprobar en el emulador que el sistema no copia los datos de Finan.
- Web: compilar, abrir en un navegador, crear datos, recargar, cifrar y restaurar, sin errores de CSP en la consola.
- `flutter analyze`, todas las pruebas y las tres compilaciones.

## Decisiones mías, para revisar
Mínimo de 10 caracteres; respaldo sin cifrar disponible con confirmación; archivo `.json` en lugar de una extensión propia, para que los selectores de archivos lo reconozcan; 19 MiB para la clave; permitir `fonts.gstatic.com`.
