# Fase 5, parte 4: leer mejor en el dispositivo

Fecha: 2026-12-26. Estado: aprobado por Eduardo el 2026-12-26. El paso 3 queda solo para Chrome: no hay un teléfono compatible para probar en Android.

## Intención

Eduardo descartó definitivamente la IA en la nube y pidió mejorar lo local: reglas que aprenden de su historial en todos los equipos y, si se puede, la IA que ya trae el equipo como ayuda extra, «aunque no se note mucho».

## Situación actual

Medido con las 20 alertas de la prueba del 2026-12-22 (casi todas inventadas; los lectores se ajustaron con ellas, así que las cifras son optimistas):

- Tipo, monto y moneda: 19/20. Fecha: 12/14. Comercio: 6/10. Últimos 4 dígitos: 9/17.
- Sin los 4 dígitos no se reconoce la cuenta y el pendiente no se puede aprobar directo.
- Los pendientes nunca llevan categoría: lo aprobado directo queda «Sin categoría» y le quita datos al asistente.
- El correo de consumo del Banco Popular se lee completo cuando llega como texto. En una captura, la moneda y el comercio salen partidos en dos líneas dentro de su celda. Con tres simulaciones de esa partición, el comercio se perdió en una, quedó cortado en otra y salió con palabras de más en la tercera. Falta medirlo con una captura real.

## Objetivos

1. Reconocer más cuentas, fechas y comercios.
2. Leer bien la tabla del Popular en una captura.
3. Proponer la categoría que la persona ya usa en ese comercio.
4. Usar la IA del equipo, donde exista, para completar lo que las reglas no encontraron.

## No objetivos

IA en la nube, un modelo dentro de la app, leer el correo, más avisos en «El asistente notó» (va aparte) y sugerir fuentes de ingreso.

## Anti-objetivos

- Que la IA cambie un monto, una moneda o un tipo que las reglas ya leyeron.
- Que alguien sin IA en su equipo tenga una app peor o vea opciones que no le sirven.
- Que algo se guarde sin aprobarlo en la bandeja.

## Enfoques

1. **Solo reglas.** Funciona en todos los equipos y no pesa, pero no entiende frases raras.
2. **Modelo dentro de la app.** Unos 640 MB y peor que las reglas en monto (13/20). Descartado.
3. **Reglas como base e IA del equipo como ayuda (elegido por Eduardo, 2026-12-26).** Todos reciben las reglas; algunos equipos reciben además la ayuda.

## Dónde funciona la IA del equipo

Documentación oficial consultada el 2026-12-26.

| Equipo | ¿Sirve? | Motivo |
|---|---|---|
| Galaxy S24 y anteriores | No | No están en la lista de Google; en la serie Galaxy S empieza en la S25. |
| Android compatible (Galaxy S25/S26, Pixel 9 a 11, otros) | Podría, pero queda fuera | Gemini Nano con ML Kit (`genai-prompt` 1.0.0). No hay un teléfono compatible para probarlo. |
| Finan Web en Chrome de escritorio | Sí, según el equipo | Chrome 148 o posterior, con español desde la 149; 22 GB libres y más de 4 GB de memoria gráfica, o 16 GB de RAM y 4 núcleos. |
| Finan Web en el teléfono | No | Chrome para Android no la ofrece. |
| Finan para Windows | No por ahora | Fuera de los PC Copilot+ es experimental, y exige una identidad de paquete que nuestro instalador no da. |

Sin IA, la app usa solo las reglas y no muestra nada de IA.

Fuentes: https://developers.google.com/ml-kit/genai · https://developer.chrome.com/docs/ai/get-started · https://learn.microsoft.com/windows/ai/apis/phi-silica

## Diseño

### Paso 1. Lectores

- **Últimos 4 dígitos:** aceptar también `*5566`, `TC*8080`, `...1357`, «terminada 4321», «ending 7788» y «cuenta 0099» o «tarjeta 7777». Un número suelto sin una de esas pistas no cuenta. Si aparecen dos cuentas distintas, queda vacío.
- **Fechas:** meses en texto, en español e inglés (`21-DIC-2026`, `Dec 20, 2026`).
- **Comercio:** etiqueta `Comercio:`, `at …` y «pago de servicio …».
- **Tabla del Popular en capturas:** «Pegar alerta» usa `readLines`, que ya existe para facturas. Con la posición de los encabezados se arma cada columna y se unen las celdas partidas. El texto que se muestra para revisar queda en una fila por movimiento.

#### Medido (0.9.1)

50 alertas nuevas (44 movimientos y 6 textos que no lo son), congeladas en `test/features/inbox/fixtures/alert_corpus.json`. Algunos nombres de empresas son públicos y reales; montos, tarjetas, fechas y personas son inventados.

| Medida | Antes | Después |
|---|---|---|
| Tipo, monto y moneda correctos | 33/44 | 33/44 |
| Últimos 4 dígitos | 16/32 | 26/32 |
| Fecha | 22/27 | 25/27 |
| Comercio | 7/29 | 9/29 |

Después: ningún dato equivocado en 4 dígitos, fecha ni comercio (lo que falla queda vacío), y 5 de los 6 textos que no son movimientos se ignoran. El comercio sigue siendo lo más flojo.

En la 0.9.3 (pedido por el usuario el 2026-12-26) el comercio llega a 14/29, por los nombres con iniciales en mayúscula después de `en`, y se ignoran los 6 textos que no son movimientos. Sigue sin haber datos equivocados en 4 dígitos, fecha ni comercio.

La tabla del Popular en capturas está probada con líneas simuladas, no con capturas reales. Si el lector junta los encabezados en una sola línea (posible en Web), el texto queda como se leyó.

### Paso 2. Categoría sugerida

- Solo gastos. Se busca el comercio (sin distinguir mayúsculas ni espacios repetidos) en los gastos anteriores con categoría.
- Se propone la categoría que aparece en al menos 2 de los 3 gastos más recientes de ese comercio. Si solo hay uno o dos, la del más reciente (cambio pedido por el usuario el 2026-12-26). Si no, queda vacía.
- Se guarda en el borrador al crearlo, para que se apruebe lo que se vio. `PendingDraftCodec` pasa a la versión 2 con `categoryId` opcional y sigue leyendo la 1. Sin cambio de esquema en la base.
- La bandeja la muestra como «Categoría sugerida» y se puede cambiar en Editar. Si la categoría ya no existe al aprobar, se guarda sin categoría.
- Aprende sola: corregirla cambia el historial, que es de donde sale la siguiente sugerencia.

### Paso 3. IA del equipo (solo Chrome de escritorio)

- Interfaz `DeviceTextAi` en `inbox/domain`: `status` y `complete(texto, camposFaltantes, categorías)`. Implementaciones: JS interop en Web y «no disponible» en el resto.
- Se llama solo si las reglas dejaron vacíos los 4 dígitos, la fecha, el comercio o la categoría. **Nunca** para monto, moneda o tipo.
- Lo que no se entendió sigue como «No la entendí»: la IA no crea borradores.
- Lo que devuelve es no confiable: JSON con claves fijas; los 4 dígitos y el comercio deben aparecer tal cual en la alerta; la fecha debe ser real y corresponder a una escrita en el texto; la categoría debe ser una de las existentes. Lo que no cumpla se ignora.
- El campo se marca como «Completado por la IA del equipo» y la persona aprueba como siempre.
- Solo con la app abierta. Si tarda más de 10 s, falla o se agota el cupo, queda lo que leyeron las reglas.
- Interruptor en Configuración, visible solo si el equipo es compatible y apagado por defecto: la primera vez puede descargar un modelo de varios GB y necesita conexión.
- **Puerta de entrada:** antes de programarlo se prueba la IA de Chrome en un PC compatible con las mismas alertas. Se sigue solo si completa bien al menos la mitad de lo que las reglas dejen vacío y no pone ningún dato falso que pase la validación.
- **Resultado (2026-12-27, Chrome 159 de escritorio): no pasa.** Con las 50 alertas, las reglas dejan vacíos 22 datos que sí están en el texto. La IA completó bien los 22: 6 de 6 en los últimos 4 dígitos, 2 de 2 fechas y 14 de 14 comercios, en 0,8 s de mediana y 1,6 s como máximo. Pero puso 8 comercios falsos que pasan la validación, todos en avisos que no son compras ni pagos a un comercio: el cajero de un retiro, el banco de un depósito o la persona de una transferencia. En dígitos y fechas no puso ningún dato falso. La categoría no se midió. El paso 3 queda fuera (decisión del usuario, 2026-12-27).
- **Android** queda fuera hasta tener un teléfono compatible. Necesitaría una dependencia nueva de Gradle (`com.google.mlkit:genai-prompt:1.0.0`), con aprobación aparte, y Android 8 (API 26); Finan admite hoy desde Android 7 (API 24).

## Pruebas

- Alertas nuevas, escritas antes de tocar los lectores y separadas de las 20 de la prueba, para no medir con lo que se usó para ajustar.
- El correo del Popular con datos inventados: como texto y como captura con celdas partidas.
- Categoría: comercio nuevo, una sola categoría, empate, categoría borrada, borradores de la versión 1.
- IA con un sustituto en los tests: dato inventado, claves extra, instrucciones dentro de la alerta, demora y error.

## Orden de entrega

Paso 1, paso 2 y paso 3, cada uno terminado y probado por separado. Los pasos 1 y 2 no dependen del 3.

## Decisiones de Claude, aprobadas con el diseño

- La IA solo completa campos vacíos y va apagada por defecto.
- La regla de 2 de los 3 gastos más recientes (con uno o dos gastos, decisión del usuario: la del más reciente).
- Windows queda fuera de la ayuda de IA por ahora.
- La medida mínima para seguir con el paso 3.
