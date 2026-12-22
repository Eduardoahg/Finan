# Lector de capturas en la web (Tesseract.js copiado)

Archivos de terceros que usa `lib/features/inbox/data/image_text_reader_web.dart`
para leer el texto de una captura dentro del navegador. Se sirven desde este
mismo sitio (sin CDN; la CSP de `web/index.html` no cambia) y se cargan solo la
primera vez que alguien lee una captura. Los datos de idioma quedan después en
IndexedDB (`cacheMethod: 'write'`).

No hay `package.json` ni dependencia npm en el repo: se descargaron con
`npm pack` (sin ejecutar scripts) y se copiaron solo los archivos que hacen
falta en tiempo de ejecución. No editar a mano; `.gitattributes` los marca
`-text` para que git no cambie sus finales de línea y los hashes sigan valiendo.

Descargado el 2026-12-21.

## Origen y licencia

| Paquete | Versión | Origen | Licencia |
|---|---|---|---|
| tesseract.js | 7.0.0 | https://registry.npmjs.org/tesseract.js/-/tesseract.js-7.0.0.tgz (sha256 del tgz `9a93bf51c3387f945d10a24bf8b3a4bf2e45c7c7161b8242aafbaf9d3c4b606a`) | Apache-2.0 (`LICENSE-tesseract.js.md`) |
| tesseract.js-core | 7.0.0 (la que pide tesseract.js 7.0.0: `^7.0.0`) | https://registry.npmjs.org/tesseract.js-core/-/tesseract.js-core-7.0.0.tgz (sha256 del tgz `ba584355515eaff877552022853c0e71f2cb70466e759d1d6940484929718ee0`) | Apache-2.0 (`LICENSE-tesseract.js-core.txt`) |
| tessdata_fast (`spa`, `eng`) | etiqueta 4.1.0 | https://github.com/tesseract-ocr/tessdata_fast/raw/4.1.0/spa.traineddata y `.../eng.traineddata` | Apache-2.0 (`LICENSE-tessdata_fast.txt`, mismo origen) |

## Archivos

| Archivo | Viene de | sha256 |
|---|---|---|
| `tesseract.min.js` | tesseract.js `dist/tesseract.min.js` | `000c27d9cd0def655f77b36c72a389c0ab13793aa31cb4d7aab56d09c0afbc7e` |
| `tesseract.min.js.LICENSE.txt` | tesseract.js `dist/tesseract.min.js.LICENSE.txt` | `cdf963ced7d25a0f98901a547647b4d6e2dbe0197fd78c87a059a87b0e542fe2` |
| `worker.min.js` | tesseract.js `dist/worker.min.js` | `576b7df7e3393e137e51849357c9adb53fe7ac1bb69bfa06cf3d61520f182c6d` |
| `worker.min.js.LICENSE.txt` | tesseract.js `dist/worker.min.js.LICENSE.txt` | `45f54171aeaa1d10c0c1a66f374b7bba1f02472b1487fbe892eec04f840002ac` |
| `LICENSE-tesseract.js.md` | tesseract.js `LICENSE.md` | `b40930bbcf80744c86c46a12bc9da056641d722716c378f5659b9e555ef833e1` |
| `tesseract-core-relaxedsimd-lstm.wasm.js` | tesseract.js-core (mismo nombre) | `861a536cf9ef8e63cb644d57bab39c388f37f7d6b6f60024b741c5f6b39a59b3` |
| `tesseract-core-simd-lstm.wasm.js` | tesseract.js-core (mismo nombre) | `c58b46a4c796c0b8afccf77591d5b875b6896b45d402bbce8caa6f5362447b38` |
| `tesseract-core-lstm.wasm.js` | tesseract.js-core (mismo nombre) | `eef5f8b2f8e20e150680b20adaec4a60babafee3adbe8a94583c81fee46e8680` |
| `LICENSE-tesseract.js-core.txt` | tesseract.js-core `LICENSE` | `c6596eb7be8581c18be736c846fb9173b69eccf6ef94c5135893ec56bd92ba08` |
| `spa.traineddata.gz` | tessdata_fast `spa.traineddata` (sha256 `6f2e04d02774a18f01bed44b1111f2cd7f3ba7ac9dc4373cd3f898a40ea6b464`), comprimido con `gzip -9 -n` | `f06d57281e3b57df60e979937b8c0eaa56038c38c16b3d24ada9f550b8a3bb63` |
| `eng.traineddata.gz` | tessdata_fast `eng.traineddata` (sha256 `7d4322bd2a7749724879683fc3912cb542f19906c83bcc1a52132556427170b2`), comprimido con `gzip -9 -n` | `2a66ec904bc0e7657b27e200a874c01e1bc8a58b756cbbaa9afbae736fa50edc` |
| `LICENSE-tessdata_fast.txt` | tessdata_fast `LICENSE` (etiqueta 4.1.0) | `cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30` |

## Por qué tres núcleos

El worker se crea con `OEM 1` (solo LSTM) y `corePath` apuntando a esta
carpeta, así que `worker.min.js` elige el núcleo según lo que soporte el
navegador: `relaxedsimd-lstm` (Chrome, Edge y Firefox actuales), `simd-lstm`
y, sin SIMD, `lstm`. Cada `.wasm.js` lleva el `.wasm` incrustado, por eso no
se copian los `.wasm` sueltos. No se copian los núcleos con el motor «legacy»
ni los mapas de fuente (`*.map`).

## Actualizar

1. `npm pack tesseract.js@<versión> --ignore-scripts` y el `tesseract.js-core`
   que pida su `package.json`, en una carpeta temporal fuera del repo.
2. Copiar los mismos archivos, revisar en `worker.min.js` los nombres de núcleo
   que elige y volver a calcular los sha256 de esta tabla.
3. `flutter build web --no-web-resources-cdn` y leer una captura en el
   navegador sin errores de CSP en la consola.
