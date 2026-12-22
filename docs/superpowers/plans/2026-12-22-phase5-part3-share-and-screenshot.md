# Fase 5 parte 3: compartir texto y leer capturas — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Que la persona mande alertas a Finan compartiendo texto o imágenes (Android) o leyendo una captura (Android, Windows, Web), y que todo llegue a «Pegar alerta» ya escrito para revisarlo antes de «Leer».

**Architecture:** Dos interfaces de dominio (`ShareInbox`, `ImageTextReader`) con implementaciones por plataforma en `data` (canales propios `finan/share` y `finan/ocr`; Tesseract.js por `dart:js_interop` en Web). `PasteAlertPage` recibe `PasteAlertArgs` por `extra` y es el único destino; un `ShareRunner` lleva lo compartido a esa pantalla cuando la app está lista y desbloqueada. Nada se guarda.

**Tech Stack:** Flutter 3.50 / Dart 3.14, Riverpod 3 (generator), go_router 18, Kotlin + ML Kit `com.google.mlkit:text-recognition:16.0.1`, C++/WinRT `Windows.Media.Ocr`, Tesseract.js 7.0.0 vendido en `web/ocr/`, `file_picker` (ya en el proyecto).

**Spec:** `docs/superpowers/specs/2026-12-22-phase5-part3-share-and-screenshot-design.md`

## Global Constraints

- Dependencias nuevas: **solo** `com.google.mlkit:text-recognition:16.0.1` (Gradle, Android) y Tesseract.js `7.0.0` con núcleo WASM y `spa`/`eng` «fast» copiados en `web/ocr/`. Ningún paquete de pub nuevo.
- Ni la imagen ni el texto se guardan en base, archivos ni logs. `AppLogger` solo con tipos de error.
- Nada crea pendientes sin que la persona toque «Leer» (`addFromPaste` solo desde ese botón).
- Texto que entra al campo: recorte a `AlertReaders.maxInputChars` (10 000).
- Imagen: rechazo si pesa más de **10 MB** (10 * 1024 * 1024 bytes) o no se puede decodificar; Android lo comprueba también en Kotlin para imágenes compartidas.
- Sin CDN; la CSP de `web/index.html` **no** se modifica.
- Textos nuevos en `lib/l10n/app_es.arb` (claves `inboxShare*` / `inboxOcr*`); `material_ui`, tokens de tema.
- Texto compartido o leído viaja en `extra` de go_router, nunca en la URL.
- Compartir no abre una segunda `MainActivity`: los `intent-filter` `SEND` van en `ShareReceiverActivity`.
- Terminar con `dart run build_runner build`, `flutter analyze` (0 issues), `flutter test` en verde y `flutter build apk --debug`, `flutter build windows --debug`, `flutter build web --no-web-resources-cdn`.

## Review Focus

1. Compartir con la app bloqueada con PIN o sin sesión → no navega hasta desbloquear/entrar; después abre Pegar alerta una sola vez.
2. Compartir dos veces seguidas (o girar la pantalla / volver a la app) → no repite el último compartido.
3. Imagen sin texto (foto de un paisaje) → mensaje «No encontramos texto…», campo sin cambios.
4. Pegar alerta con texto escrito a mano y llega un compartido o se lee una captura → pregunta antes de reemplazar; «Cancelar» deja el texto.
5. Texto compartido de más de 10 000 caracteres → se recorta, no rompe.

Cada línea tiene su test en la tarea dueña (Tareas 2 y 3).

---

### Task 1: Contratos, argumentos de Pegar alerta y documentos

**Files:**
- Create: `lib/features/inbox/domain/image_text_reader.dart`, `lib/features/inbox/domain/share_inbox.dart`, `lib/features/inbox/presentation/paste_alert_args.dart`
- Modify: `lib/core/result/result.dart` (nuevo `ImageTextFailure`), `lib/features/inbox/providers.dart`, `lib/features/inbox/presentation/paste_alert_page.dart`, `lib/app/router.dart` (ruta `paste` pasa `state.extra as PasteAlertArgs?`)
- Modify: `docs/ROADMAP.md` (Fase 5 tarea 4 y orden de partes), `docs/ARCHITECTURE.md` (§2 tabla de paquetes, §7.1 diagrama, §7.2)
- Test: `test/features/inbox/presentation/paste_alert_page_test.dart`, `test/features/inbox/presentation/fake_image_text_reader.dart`, `test/features/inbox/presentation/fake_share_inbox.dart`

**Interfaces:**
- Produces:
  - `enum ImageTextError { tooLarge, unreadable, noText, noOcrLanguage, needsConnection }` y `final class ImageTextFailure extends Failure { const ImageTextFailure(this.reason); final ImageTextError reason; }` en `result.dart`.
  - `abstract interface class ImageTextReader { bool get supported; Future<Result<String>> read(Uint8List bytes); }` y `const int kMaxImageBytes = 10 * 1024 * 1024;`.
  - `sealed class SharedPayload` con `SharedText(String text)` y `SharedImage()`; `abstract interface class ShareInbox { bool get supported; Future<SharedPayload?> takePending(); Future<Result<String>> readSharedImage(); Stream<void> get onShared; }`.
  - `sealed class PasteAlertArgs` con `PasteAlertArgs.text(String text)` y `PasteAlertArgs.sharedImage()`.
  - Providers `@Riverpod(keepAlive: true) ImageTextReader imageTextReader(Ref)` y `@Riverpod(keepAlive: true) ShareInbox shareInbox(Ref)`: por ahora devuelven implementaciones no soportadas (`UnsupportedImageTextReader`, `UnsupportedShareInbox` en `data/`); las Tareas 4–6 cambian la selección por plataforma.
  - `PasteAlertPage({PasteAlertArgs? args, super.key})`.

- [ ] **Step 1: Tests que fallan** en `paste_alert_page_test.dart`:
  - `testWidgets('text args prefill the field', …)` → `find.text('RD\$ 500 Consumo')` en el `TextField`.
  - `testWidgets('long shared text is cut to 10000 chars', …)` → args con 12 000 caracteres; `controller.text.length == 10000`.
  - `testWidgets('shared image args read the image and fill the field', …)` con `FakeShareInbox(readResult: Ok('RD\$ 900'))` → campo `RD$ 900` y aviso `l10n.inboxOcrCheckNumbers` visible.
  - `testWidgets('shared image with no text shows a message and keeps the field', …)` con `Err(ImageTextFailure(ImageTextError.noText))` → `l10n.inboxShareNoText`.
- [ ] **Step 2: Corre** `flutter test test/features/inbox/presentation/paste_alert_page_test.dart` → FAIL (no existe `PasteAlertArgs`).
- [ ] **Step 3: Implementa** contratos, providers no soportados, `PasteAlertArgs`, prefill en `initState` (lectura de imagen compartida tras el primer frame, con indicador de progreso) y la ruta con `extra`. Claves ARB: `inboxOcrCheckNumbers` = «Revisa el monto y la fecha: el lector de imágenes puede confundir números.», `inboxShareNoText` = «No encontramos texto en lo que compartiste.», `inboxOcrReading` = «Leyendo la captura…».
- [ ] **Step 4: Actualiza los documentos** según la sección «Documentos» del spec (Gmail con OAuth descartado, motivo y enlace al spec; paquetes ML Kit y Tesseract.js; diagrama Compartir/Captura).
- [ ] **Step 5: Corre** el test → PASS; `dart run build_runner build`; `flutter analyze` → `No issues found!`.
- [ ] **Step 6: Commit** `feat(inbox): paste alert accepts shared text and images`

### Task 2: Botón «Leer de una captura»

**Files:**
- Modify: `lib/features/inbox/presentation/paste_alert_page.dart`, `lib/features/backup/presentation/file_io.dart` (nuevo `pickImageBytes`)
- Test: `test/features/inbox/presentation/paste_alert_page_test.dart`

**Interfaces:**
- Consumes: Task 1 (`ImageTextReader`, `imageTextReaderProvider`, `ImageTextFailure`, `kMaxImageBytes`).
- Produces: `Future<Uint8List?> FileIo.pickImageBytes({int maxBytes = kMaxImageBytes})` — `FilePicker` tipo imagen con extensiones `png, jpg, jpeg, webp`; null si se cancela; lanza `FormatException` si pasa de `maxBytes`. La página recibe la elección de imagen a través de un `fileIoProvider` sobrescribible (ya existe).

- [ ] **Step 1: Tests que fallan:**
  - `testWidgets('the screenshot button is hidden when unsupported', …)` → sin `l10n.inboxOcrButton`.
  - `testWidgets('reading a screenshot fills the field and shows the check notice', …)`.
  - `testWidgets('reading a screenshot over typed text asks before replacing', …)` → diálogo `l10n.inboxOcrReplaceTitle`; «Cancelar» deja el texto escrito; «Reemplazar» lo cambia.
  - `testWidgets('a too large image shows its message', …)` → `pickImageBytes` lanza `FormatException` → `l10n.inboxOcrTooLarge`.
  - `testWidgets('each reader error shows its message', …)` → `unreadable` → `inboxOcrUnreadable`, `noText` → `inboxShareNoText`, `noOcrLanguage` → `inboxOcrNoLanguage`, `needsConnection` → `inboxOcrNeedsConnection`.
  - `testWidgets('reading a screenshot never adds a pending item', …)` → el repositorio falso no recibe `addFromPaste`.
  - `testWidgets('a share arriving over typed text asks before replacing', …)` (Review Focus 4, con args al reconstruir con nuevos `PasteAlertArgs`).
- [ ] **Step 2: Corre** → FAIL.
- [ ] **Step 3: Implementa** el `OutlinedButton.icon` (ícono de imagen) junto a «Leer», solo si `supported`; progreso durante la lectura; diálogo de reemplazo si el campo no está vacío; recorte a 10 000. Textos ARB: `inboxOcrButton` «Leer de una captura», `inboxOcrReplaceTitle` «¿Reemplazar el texto?», `inboxOcrReplaceBody` «El texto que escribiste se cambiará por el de la captura.», `inboxOcrReplace` «Reemplazar», `inboxOcrTooLarge` «La imagen es muy grande o no se puede abrir.», `inboxOcrUnreadable` (mismo texto), `inboxOcrNoLanguage` «Windows no tiene un idioma con reconocimiento de texto. Agrégalo en Configuración > Hora e idioma.», `inboxOcrNeedsConnection` «Necesitas conexión la primera vez que lees una captura en la web.».
- [ ] **Step 4: Corre** `flutter test test/features/inbox` → PASS.
- [ ] **Step 5: Commit** `feat(inbox): read the text of a screenshot into paste alert`

### Task 3: `ShareRunner` y canal `finan/share` (Dart)

**Files:**
- Create: `lib/features/inbox/data/share_inbox_channel.dart`, `lib/features/inbox/presentation/share_runner.dart`
- Modify: `lib/features/inbox/providers.dart` (`shareInbox` devuelve `MethodChannelShareInbox` en Android, no-op fuera), `lib/app/app.dart` (envolver junto a `NotificationRunner`)
- Test: `test/features/inbox/data/share_inbox_channel_test.dart`, `test/features/inbox/presentation/share_runner_test.dart`

**Interfaces:**
- Consumes: Task 1 (`ShareInbox`, `SharedPayload`, `PasteAlertArgs`), `notificationDrainReadyProvider`, `isAppLockedProvider`, `routerProvider`, `Routes.pasteAlert`.
- Produces (contrato del canal `finan/share`, lo implementa la Tarea 4):
  - `takePending` → `null` | `{'type': 'text', 'text': String}` | `{'type': 'image'}`; entrega una vez y borra.
  - `readSharedImage` → `String`, o `PlatformException` con `code` `tooLarge` | `unreadable` | `noText` (mapeados a `ImageTextFailure`).
  - Nativo → Dart: método `onShared` sin argumentos.

- [ ] **Step 1: Tests que fallan:**
  - Canal: `test('takePending maps text, image and null', …)`, `test('readSharedImage maps error codes to ImageTextFailure', …)`, `test('a malformed map is treated as nothing shared', …)`.
  - Runner (con `FakeShareInbox` y router de prueba): `testWidgets('opens paste alert with the shared text', …)` → ruta `/more/inbox/paste` y `extra` `PasteAlertArgs.text`; `testWidgets('waits while locked and opens once unlocked', …)` (Review Focus 1); `testWidgets('waits until the account database is ready', …)`; `testWidgets('a shared item is opened only once', …)` (Review Focus 2: dos `resumed` seguidos → una sola navegación); `testWidgets('onShared while running opens the new item', …)`.
- [ ] **Step 2: Corre** → FAIL.
- [ ] **Step 3: Implementa** `MethodChannelShareInbox` (texto recortado a 10 000 al mapear) y `ShareRunner` (mismo patrón que `NotificationRunner`: primer frame, `resumed`, `onShared`, y `ref.listen` de `isAppLockedProvider`/`notificationDrainReadyProvider`; navega con `router.push(Routes.pasteAlert, extra: args)`; sin texto ni bytes en logs).
- [ ] **Step 4: Corre** `flutter test test/features/inbox` → PASS.
- [ ] **Step 5: Commit** `feat(inbox): open shared text and images in paste alert`

### Task 4: Android nativo (compartir + ML Kit)

**Files:**
- Create: `android/app/src/main/kotlin/com/finanapp/finan_app/ShareReceiverActivity.kt`, `SharedHolder.kt`, `ShareChannel.kt`, `OcrChannel.kt`, `lib/features/inbox/data/image_text_reader_channel.dart`
- Modify: `android/app/build.gradle.kts` (o `build.gradle`: `implementation("com.google.mlkit:text-recognition:16.0.1")`), `AndroidManifest.xml`, `MainActivity.kt`, `lib/features/inbox/providers.dart` (`imageTextReader` → `MethodChannelImageTextReader` en Android y Windows)
- Test: `test/features/inbox/data/image_text_reader_channel_test.dart`

**Interfaces:**
- Consumes: contrato `finan/share` (Task 3).
- Produces: canal `finan/ocr`, método `readImage` con `Uint8List` → `String`, o `PlatformException` `tooLarge` | `unreadable` | `noText` | `noOcrLanguage`. Mismo contrato en Windows (Task 5).

- [ ] **Step 1: Test Dart que falla:** `test('readImage maps text and every error code', …)`, `test('bytes over 10 MB are refused before calling native', …)`.
- [ ] **Step 2: Corre** → FAIL.
- [ ] **Step 3: Implementa Dart** `MethodChannelImageTextReader` (comprueba `kMaxImageBytes` antes de enviar; texto vacío o solo espacios → `noText`).
- [ ] **Step 4: Implementa Kotlin:**
  - `ShareReceiverActivity` (`exported=true`, tema translúcido `@android:style/Theme.Translucent.NoTitleBar`, `excludeFromRecents=true`, `noHistory=true`), `intent-filter` `SEND` + `DEFAULT` para `text/plain` y para `image/*`. Guarda en `SharedHolder` (objeto con `@Volatile` y `@Synchronized`): texto (`EXTRA_SUBJECT` + `\n` + `EXTRA_TEXT`, recortado a 10 000) o `Uri` de `EXTRA_STREAM`; abre `MainActivity` con `FLAG_ACTIVITY_NEW_TASK | FLAG_ACTIVITY_CLEAR_TOP | FLAG_ACTIVITY_SINGLE_TOP` y `finish()`. Lo vacío no se guarda.
  - `MainActivity.onNewIntent` y `onResume`: si `SharedHolder` tiene algo, `ShareChannel.notifyShared()` (`invokeMethod("onShared", null)`).
  - `ShareChannel`: `takePending` (entrega y vacía el texto; para imagen entrega `{'type':'image'}` y conserva el `Uri` hasta `readSharedImage`), `readSharedImage` (en hilo de fondo: tamaño por `OpenableColumns.SIZE` o lectura acotada → `tooLarge` si > 10 MB; `SecurityException`/`IOException`/bitmap nulo → `unreadable`; luego OCR; vacía el `Uri` siempre).
  - `OcrChannel.readImage(bytes)` y el OCR compartido: `BitmapFactory` con `inSampleSize` hasta lado mayor ≤ 2 000 px, `InputImage.fromBitmap(bitmap, 0)`, `TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)`, `Tasks.await` en hilo de fondo, respuesta en el hilo principal, texto vacío → `noText`. Sin `Log` con contenido.
- [ ] **Step 5: Corre** `flutter test test/features/inbox` → PASS y `flutter build apk --debug` → `✓ Built build/app/outputs/flutter-apk/app-debug.apk`.
- [ ] **Step 6: Commit** `feat(android): share text and images to Finan and read screenshots`

### Task 5: Windows (lector del sistema)

**Files:**
- Create: `windows/runner/ocr_channel.cpp`, `windows/runner/ocr_channel.h`
- Modify: `windows/runner/flutter_window.cpp` (registrar el canal `finan/ocr` con `flutter::MethodChannel` y `StandardMethodCodec`), `windows/runner/CMakeLists.txt` (añadir `ocr_channel.cpp`; `target_link_libraries(... "windowsapp.lib")`)

**Interfaces:**
- Consumes: contrato `finan/ocr` (Task 4); `MethodChannelImageTextReader` ya se usa en Windows por la Tarea 4.

- [ ] **Step 1: Implementa** `readImage`: bytes → `InMemoryRandomAccessStream` → `BitmapDecoder::CreateAsync` → `GetSoftwareBitmapAsync(BitmapPixelFormat::Bgra8, BitmapAlphaMode::Premultiplied)`; si un lado pasa de `OcrEngine::MaxImageDimension()`, reescala con `BitmapTransform` al decodificar; `OcrEngine::TryCreateFromUserProfileLanguages()`, si es nulo prueba `Language(L"es")` y `Language(L"en")`; sin motor → `noOcrLanguage`; error al decodificar → `unreadable`; texto vacío → `noText`; une `OcrResult.Lines()` con `\n`. El trabajo corre fuera del hilo de la UI y la respuesta vuelve al hilo de la plataforma (p. ej. `PostMessage` a la ventana o la cola de tareas del motor). `winrt::init_apartment` donde haga falta.
- [ ] **Step 2: Compila** `flutter build windows --debug` → `√ Built build\windows\x64\runner\Debug\finan_app.exe`.
- [ ] **Step 3: Comprueba a mano** en Windows con una captura de prueba (sin datos reales) que el campo se llena; anótalo en el informe de la tarea.
- [ ] **Step 4: Commit** `feat(windows): read screenshots with the system text recognizer`

### Task 6: Web (Tesseract.js vendido)

**Files:**
- Create: `web/ocr/` (`tesseract.min.js`, `worker.min.js`, `tesseract-core-simd-lstm.wasm.js`, `tesseract-core-lstm.wasm.js` con sus `.wasm` si la versión los separa, `spa.traineddata.gz`, `eng.traineddata.gz`, `README.md` con origen, versión 7.0.0 / tessdata_fast y licencia Apache-2.0), `lib/features/inbox/data/image_text_reader_web.dart`
- Modify: `lib/features/inbox/providers.dart` (`kIsWeb` → `TesseractImageTextReader`; import condicional para no romper Android/Windows)

**Interfaces:**
- Consumes: Task 1 (`ImageTextReader`, `ImageTextFailure`).

- [ ] **Step 1: Descarga** los archivos de npm (`tesseract.js@7.0.0`, `tesseract.js-core` de la versión que pida 7.0.0) y de `tessdata_fast`; verifica cada archivo con `sha256sum` y anota los hashes en `web/ocr/README.md`.
- [ ] **Step 2: Implementa** `TesseractImageTextReader`: inyecta `<script src="ocr/tesseract.min.js">` la primera vez; `Tesseract.createWorker(['spa','eng'], 1, {workerPath: 'ocr/worker.min.js', corePath: 'ocr/', langPath: 'ocr/', workerBlobURL: false, cacheMethod: 'write'})`; reutiliza el worker; `recognize(Blob)` → `data.text`; texto vacío → `noText`; fallo al cargar script/worker/idioma → `needsConnection`; error al leer la imagen → `unreadable`; `terminate()` cuando `PasteAlertPage` se cierra (método `dispose()` opcional en la implementación web, llamado desde la página vía `ref.onDispose` o un `close()`).
- [ ] **Step 3: Compila** `flutter build web --no-web-resources-cdn` → `√ Built build\web`; comprueba que `build/web/ocr/` tiene los archivos y que `web/index.html` no cambió.
- [ ] **Step 4: Comprueba a mano** sirviendo `build/web` en local (p. ej. `python -m http.server`) en Chrome: leer una captura de prueba llena el campo y la consola no muestra errores de CSP. Anótalo en el informe.
- [ ] **Step 5: Commit** `feat(web): read screenshots in the browser with bundled Tesseract.js`

### Task 7: Verificación final

- [ ] **Step 1:** `dart run build_runner build` → sin errores.
- [ ] **Step 2:** `flutter analyze` → `No issues found!`
- [ ] **Step 3:** `flutter test` → todos en verde; anota el total.
- [ ] **Step 4:** `flutter build apk --debug`, `flutter build windows --debug`, `flutter build web --no-web-resources-cdn` → los tres compilan.
- [ ] **Step 5: Prueba manual (Eduardo):** compartir texto desde Gmail y WhatsApp; compartir una captura desde la galería; botón de captura en Android, Windows y Web con una captura anonimizada del Popular; compartir con la app bloqueada.
- [ ] **Step 6:** Actualizar la memoria del proyecto con el resultado.
