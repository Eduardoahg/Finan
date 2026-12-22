# Escanear factura para llenar un gasto

Fecha: 2026-12-22. Estado: opción 1 (directo al formulario) aprobada por Eduardo el 2026-12-22 («Sí, opción 1»). Idea suya del 2026-12-15, para quien no quiera escribir el gasto a mano.

## Objetivos

- En un gasto nuevo, botón «Escanear factura»: Tomar foto (Android) o Elegir imagen (Android, Windows y Web).
- Llenar monto, fecha y comercio. La persona revisa y guarda.
- Leer siempre en el dispositivo, gratis y sin paquetes nuevos.

## No objetivos

- Guardar la foto como comprobante, leer productos, categoría o método de pago, facturas en PDF, escanear varias facturas a la vez, IA en la nube.
- Mostrar el botón al editar un movimiento, en ingresos o transferencias, ni al revisar un pendiente o una recurrencia.

## Anti-objetivos

- Que algo se guarde sin tocar «Guardar».
- Que un monto dudoso aparezca como si fuera bueno: ante la duda, el campo queda como estaba y se avisa.
- Que la foto, su texto o el comercio terminen en la base, en logs o en un servicio externo (salvo lo que la persona guarda en el formulario).

## Enfoques

1. **Directo al formulario (elegido).** Pocos toques; la revisión es el propio formulario.
2. **Pasar por Pendientes.** Sirve para acumular facturas, pero añade pasos para un solo gasto.
3. **IA en la nube.** Entiende facturas raras, pero necesita internet, una clave y mandar la foto fuera.

## Diseño

### Leer la imagen por filas

El texto plano que da hoy el lector no basta: Android agrupa por bloques y Windows separa las columnas, así que «TOTAL» y su monto salen lejos uno de otro (comprobado en Windows con una factura inventada). `ImageTextReader` gana `readLines(bytes)`, que devuelve cada línea con su caja y su inclinación. Dart une en filas las líneas que están a la misma altura (`TextRows.join`), corrigiendo la inclinación de la foto. Posiciones e inclinación van en enteros, por la regla de no usar `double` en dominio ni datos. `read` y Pegar alerta siguen igual.

- Android: líneas de ML Kit (`line.boundingBox`, y `line.angle` pasado a milésimas).
- Windows: `OcrResult.Lines()`; sus cajas ya vienen enderezadas, inclinación 0.
- Web: Tesseract.js con salida `blocks`; inclinación desde `baseline`.

En Android la decodificación cambia para fotos y capturas: respeta la orientación EXIF y reduce al lado máximo de 2 400 px exactos. Antes reducía a la mitad hasta bajar de 2 000 px, y una foto de 4 032 px quedaba en 1 008 px.

### Entender la factura (`ReceiptParser`, Dart puro)

- **Monto:** fila con «total» o «a pagar». «Total a pagar», «total general» y similares ganan a «total» solo (propina incluida). Se ignoran subtotal, ITBIS, impuestos, descuento, propina, efectivo, recibido, cambio, devuelta y cantidad de artículos. En una fila con varios montos vale el de la derecha (columna Valor). Si la etiqueta está sola, vale la fila siguiente si solo tiene un monto.
- **Duda, y entonces sin monto:** totales distintos del mismo rango, un total preferente ilegible, letras mezcladas con los dígitos (salvo «oo» en los centavos), dígitos sueltos pegados al monto, monto negativo o ningún total.
- **Moneda:** la que diga la fila del total; sin símbolo o con `$` es la moneda principal. Si no coincide con la cuenta elegida, el monto no se llena y se avisa.
- **Fecha:** primero la fila con «fecha». `D/M/A`, `D-M-A`, `D.M.AAAA`, `AAAA-MM-DD` y `21 DIC 2026`. Se ignoran vencimientos, validez del NCF y fechas futuras.
- **Comercio:** primera fila del encabezado que parezca un nombre (no RNC, NCF, teléfono, dirección, web ni «factura»). Máximo 80 caracteres.
- Entrada acotada: 400 filas de 200 caracteres. Todo es contenido no confiable; solo llena campos que ya valida el formulario.

### Formulario

- `ReceiptScanSection` va bajo el selector de tipo, solo en un gasto nuevo sin prellenar y si hay lector. Muestra progreso y bloquea «Guardar» mientras lee.
- Si va a cambiar un monto o comercio ya escritos, o una fecha ya cambiada, pregunta antes. Lo que no se encontró no se toca.
- Al terminar avisa «Revisa el monto y la fecha antes de guardar.» y nombra lo que no encontró.

### Cámara (Android)

Kotlin propio, canal `finan/camera`: abre la app de cámara con `ACTION_IMAGE_CAPTURE` y un `FileProvider` propio, sin el permiso `CAMERA`. La foto va a la caché privada, se endereza y reduce, se entrega y se borra. Las sobras se borran al abrir Finan. Algunas apps de cámara guardan además su copia en la galería; eso Finan no lo controla.

Al abrir la cámara, el bloqueo con PIN puede activarse; el formulario se conserva debajo. Si Android cierra Finan mientras la cámara está abierta, se pierde lo escrito, igual que hoy al salir de la app.

## Pruebas

- Dart: filas (columnas separadas, foto inclinada), parser (facturas inventadas y casos de duda), canales y formulario.
- Kotlin, C++ y Web: sin tests automáticos; se compilan y se prueban a mano.
- Manual (Eduardo): foto vertical de una factura real en el teléfono, imagen en Windows y en la web.
