# Fase 5, parte 3: compartir texto y leer capturas (en lugar de conectar Gmail)

Fecha: 2026-12-22. Estado: aprobado por Eduardo el 2026-12-22 («Apruebo el diseño, sigue»).

## Intención

Las alertas del banco también llegan por correo (Gmail) y no todas las personas reciben notificaciones de la app del banco. La idea original era conectar Gmail con el permiso `gmail.readonly`, pero ese permiso es **restringido**: para el público exige verificación de Google y una auditoría de seguridad de pago, y en modo de prueba solo admite 100 cuentas agregadas a mano y obliga a reconectar cada 7 días. Eso choca con la regla de costo $0 y con que Finan sea para cualquiera.

Eduardo eligió (2026-12-22) que la persona **mande ella misma** la alerta a Finan, sin conectar Gmail:

- **A. Compartir texto a Finan** (Android): desde Gmail, WhatsApp, Mensajes o cualquier app, seleccionar el texto, tocar Compartir y elegir Finan.
- **B. Leer una captura** (Android, Windows y Web): elegir una imagen (captura del correo, de un SMS, de la app del banco) y Finan lee su texto en el dispositivo.

En los dos casos el texto termina en la pantalla existente **Pegar alerta**, ya escrito, para que la persona lo revise (y corrija si el lector de la imagen se equivocó) antes de tocar «Leer». De ahí sigue el camino de la parte 1 (`addFromPaste` → lector general / Popular → Pendientes).

## Objetivos

- Compartir texto desde otra app a Finan en Android y que abra Pegar alerta con ese texto.
- Compartir una imagen desde otra app a Finan en Android (p. ej. desde la galería) y que abra Pegar alerta con el texto leído.
- Botón «Leer de una captura» en Pegar alerta, en las tres plataformas.
- Leer la imagen siempre en el dispositivo, sin internet y gratis.

## No objetivos

- Conectar Gmail (OAuth, `gmail.readonly`). Se retira del ROADMAP con el motivo.
- Leer capturas de facturas para llenar un gasto («Escanear factura», idea pendiente). El lector queda reutilizable, pero esa pantalla no entra aquí.
- Compartir a Finan en Windows o Web (no tienen un menú Compartir equivalente; ahí siguen pegando texto o subiendo la captura).
- Lectores nuevos por banco. Esta parte solo trae el texto; quién lo entiende sigue siendo el lector de la parte 1.

## Anti-objetivos

- Guardar la imagen o el texto compartido en la base, en archivos o en logs. Ni la imagen ni el texto se persisten: el texto vive solo en el campo de Pegar alerta, como hoy.
- Que algo compartido cree un pendiente sin que la persona toque «Leer».
- Mandar la imagen a un servicio en la nube.

## Restricciones

- Reglas de `CLAUDE.md`: sin `double` para dinero, textos en `app_es.arb`, tokens de tema, `AppLogger` sin contenido, todo lo que llega de fuera es no confiable.
- Dependencias aprobadas por Eduardo el 2026-12-22 («Ok a todo»), y **solo** estas:
  - Android: ML Kit Text Recognition **empaquetado** (latín), dependencia Gradle `com.google.mlkit:text-recognition:16.0.1`, llamada desde Kotlin propio (sin plugin de Flutter). Funciona sin internet y sin descargar modelos.
  - Web: Tesseract.js `7.0.0` (Apache-2.0) **copiado dentro de `web/`** con su núcleo WASM y los datos de idioma `spa` y `eng` en su versión «fast». Sin CDN (la CSP de `web/index.html` no lo permite). Se carga solo la primera vez que alguien lee una captura.
  - Windows: el lector del sistema `Windows.Media.Ocr` (Windows 10+), llamado desde C++/WinRT propio en `windows/runner`. Sin paquete.
- La CSP actual ya permite `'wasm-unsafe-eval'`, `worker-src 'self' blob:` y `connect-src 'self'`: alcanza si los archivos de Tesseract se sirven desde el mismo origen. No se afloja la CSP.
- El texto que entra a Pegar alerta se recorta a `AlertReaders.maxInputChars` (10 000), como hoy.
- Imagen: se rechaza si pesa más de **10 MB** o no es PNG/JPEG/WebP (Android también acepta lo que la galería comparta como `image/*` y ML Kit pueda abrir).

## Approaches (cómo se construye)

1. **Texto compartido y capturas van a Pegar alerta para revisar (elegido).** Un solo destino: el campo de texto ya existente. La persona ve el texto, lo corrige si hace falta y toca «Leer». Reutiliza toda la parte 1, y la revisión del texto protege contra errores del lector de imágenes (un 8 leído como 3).
2. **Mandarlo directo a Pendientes.** Más rápido (un toque menos), pero un error del lector de imágenes llega a la bandeja sin que nadie vea el texto, y lo no entendido necesitaría guardar el texto (como «No la entendí»), cosa que la parte 1 evita. Descartado.
3. **Conectar Gmail con OAuth.** Descartado por costo y límites de Google (ver Intención).

Dentro de B: ML Kit en Android (mejor precisión, sin internet), lector del sistema en Windows (sin dependencia) y Tesseract.js en Web (la única opción sin nube; más lento). Eduardo eligió esta combinación.

## Diseño

### A. Compartir texto e imágenes a Finan (Android)

- `AndroidManifest.xml`: en la actividad principal, `intent-filter` con `android.intent.action.SEND` para `text/plain` y para `image/*` (categoría `DEFAULT`). Sin `SEND_MULTIPLE`.
- Kotlin (`ShareChannel`, canal propio `finan/share`): al recibir el intent (arranque en frío por `getIntent()` y en caliente por `onNewIntent`) guarda **en memoria** un único «compartido pendiente»:
  - texto: `EXTRA_TEXT` (y `EXTRA_SUBJECT` delante si existe, separado por salto de línea), recortado a 10 000 caracteres;
  - imagen: el `Uri` de `EXTRA_STREAM`; se lee con `contentResolver` solo cuando Dart lo pide.
  - Métodos: `takePending()` → `{type: 'text', text}` | `{type: 'image'}` | `null` (lo entrega una vez y lo borra), `readSharedImageText()` → texto leído de la imagen pendiente (ML Kit) o error. Evento `onShared` para avisar a Dart en caliente.
  - Tras entregarlo, borra el intent (`setIntent(Intent())`) para que girar la pantalla o volver a la app no lo repita.
- Dart (`lib/features/inbox/`): un `ShareInbox` (interfaz en domain, canal en data, no-op fuera de Android) y un runner en presentation que, cuando la app ya pasó Bienvenida, el bloqueo con PIN y tiene base de datos lista (mismas condiciones que el runner de notificaciones), toma el pendiente y navega a Pegar alerta con el texto (`extra` de go_router, nunca en la URL). Si es imagen, abre Pegar alerta en estado «leyendo la captura…» y rellena el campo con el resultado.
- Si el texto llega vacío o la imagen no se puede leer, Pegar alerta abre igual y muestra un mensaje («No encontramos texto en lo que compartiste»).

### B. Leer una captura (las tres plataformas)

- Interfaz de dominio `ImageTextReader { bool get supported; Future<Result<String>> read(Uint8List bytes); }` con tres implementaciones en data:
  - Android: canal `finan/ocr`, método `readImage(bytes)` → ML Kit (`TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)`, `InputImage.fromBitmap`). El bitmap se decodifica con `inSampleSize` para que el lado mayor no pase de ~2 000 px.
  - Windows: mismo canal `finan/ocr` desde C++/WinRT: `BitmapDecoder` → `SoftwareBitmap` → `OcrEngine::TryCreateFromUserProfileLanguages()`; si devuelve nulo, intenta `es` y luego `en`; si no hay ninguno, error `noOcrLanguage` (mensaje: instalar un idioma con reconocimiento de texto en Windows). Imagen más grande que `OcrEngine::MaxImageDimension` se reduce antes.
  - Web: interop `dart:js_interop` con Tesseract.js copiado en `web/ocr/` (`tesseract.min.js`, `worker.min.js`, núcleo `tesseract-core*.wasm(.js)`, `spa.traineddata.gz`, `eng.traineddata.gz`). Se inyecta el `<script>` la primera vez que se usa; `createWorker(['spa','eng'], 1, {workerPath, corePath, langPath, workerBlobURL: false, cacheMethod: 'write'})`; el worker se reutiliza en la sesión y se termina al salir de la pantalla.
- Pegar alerta: botón secundario «Leer de una captura» (ícono de imagen) junto a «Leer», visible si `supported`. Usa `file_picker` (ya en el proyecto, tipo imagen, `withData: true`). Muestra progreso mientras lee; al terminar **reemplaza** el texto del campo (si el campo tenía texto, pregunta antes de reemplazar). No llama a `addFromPaste` sola: la persona revisa y toca «Leer».
- Aviso fijo bajo el campo cuando el texto vino de una imagen: «Revisa el monto y la fecha: el lector de imágenes puede confundir números.»
- Ningún log con texto ni bytes; errores con `AppLogger` solo con el tipo.

### Textos (ARB, claves `inboxShare*` / `inboxOcr*`)

Botón, progreso, aviso de revisión, «no encontramos texto», «la imagen es muy grande o no se puede abrir», «falta idioma de reconocimiento en Windows», confirmación de reemplazo.

### Documentos

- ROADMAP Fase 5, tarea 4: cambiar «Conexión opcional de Gmail…» por «Compartir texto a Finan (Android) y leer capturas (Android, Windows, Web) en el dispositivo; Gmail con OAuth descartado por el scope restringido (2026-12-22)», con enlace a este diseño, y el orden de partes (3 = compartir + capturas).
- ARCHITECTURE: §2 (tabla de paquetes) quitar `google_sign_in`/loopback de Gmail y añadir ML Kit (Gradle) y Tesseract.js (vendido en `web/ocr/`); §7.1 diagrama (Gmail → Compartir/Captura); §7.2 reemplazar por esta sección con el motivo del descarte.
- `web/ocr/README.md`: origen, versión y licencia de cada archivo copiado.

## Pruebas

- Dart: `ShareInbox` y `ImageTextReader` falsos; widget tests de Pegar alerta (botón visible solo si `supported`; texto leído rellena el campo; pregunta antes de reemplazar; aviso de revisión; errores muestran su mensaje; recorte a 10 000).
- Runner de compartir: entrega el pendiente solo con sesión, desbloqueo y base lista; una sola vez; navega con `extra`.
- Kotlin y C++ sin tests automáticos (no hay JUnit ni framework aprobado); se verifican compilando el APK y Windows y con prueba manual. Web: build `--no-web-resources-cdn` y prueba manual en navegador.
- Prueba manual (Eduardo): compartir texto desde Gmail y desde WhatsApp; compartir una captura desde la galería; botón de captura en Android, Windows y Web con una captura anonimizada de una alerta del Popular.

## Decisiones del diseñador (tras la revisión del constructor)

Decisiones mías, no de Eduardo; él puede corregirlas al aprobar.

1. **Archivos de Tesseract en git.** Se copian en `web/ocr/` y se versionan (unos 8–12 MB en total; Cloudflare Pages, el hosting recomendado en ARCHITECTURE, admite archivos de hasta 25 MB). Así el build no depende de la red. Se usa la variante SIMD-LSTM del núcleo con respaldo LSTM.
2. **Compartir no abre una segunda copia de Finan.** La actividad principal usa `singleTop` con `taskAffinity=""`. Un `SEND` desde otra app abriría otra `MainActivity` con otro motor de Flutter y otra conexión a la misma base. Por eso los `intent-filter` de compartir van en una actividad aparte, `ShareReceiverActivity`: sin interfaz, guarda lo compartido en un contenedor estático del proceso (texto, o el `Uri` con permiso de lectura persistido solo mientras dure), abre `MainActivity` con `FLAG_ACTIVITY_NEW_TASK | FLAG_ACTIVITY_CLEAR_TOP | FLAG_ACTIVITY_SINGLE_TOP` y se cierra. `MainActivity` avisa a Dart (`onShared`). La captura de notificaciones no cambia.
3. **Pegar alerta recibe datos por `extra`.** `PasteAlertPage({PasteAlertArgs? args})`, con `PasteAlertArgs.text(String)` o `PasteAlertArgs.sharedImage()`. Si la pantalla ya está abierta con texto y llega otro compartido, pregunta antes de reemplazar, igual que el botón de captura.
4. **Límite de 10 MB también para imágenes compartidas,** comprobado en Kotlin antes de decodificar, con el mismo mensaje. Un `Uri` que ya no se puede abrir (por ejemplo, después de que Android cerró el proceso) cuenta como «no se puede abrir».
5. **Windows:** `windows/runner/CMakeLists.txt` enlaza `windowsapp.lib` para C++/WinRT (el proyecto ya compila en C++17). Es parte del lector del sistema aprobado, no una dependencia nueva.
6. **Web sin conexión:** si los archivos del lector no se pueden descargar la primera vez, se muestra «Necesitas conexión la primera vez que lees una captura en la web». Después quedan en la caché del navegador.

## Lo que queda al constructor

- Nombres exactos de clases y archivos dentro de esta estructura.
- Cómo se empaqueta exactamente Tesseract.js (qué variante del núcleo WASM: preferir la SIMD-LSTM con respaldo LSTM si el navegador no tiene SIMD).
- Tamaño máximo de lado para reducir imágenes en cada plataforma, dentro de lo dicho.
