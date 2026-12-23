# Tutorial sobre la app real (0.9.0)

**Pedido de Eduardo (2026-12-22):** un tutorial para quien abre la app por primera vez, que también salga a quien actualiza desde una versión más baja; que esa versión sea la 0.9.0. Eligió la guía que señala los botones de la app real ("Haz la 2").

## Qué ve la persona
La pantalla se oscurece, queda iluminado un botón real y una tarjeta explica para qué sirve. Una presentación y ocho pasos: Cuentas, Movimientos, Reportes, Pendientes de revisión, Otras opciones, Configuración, ocultar montos y, al final, crear la primera cuenta (o "Nuevo", si ya tiene cuentas).

- Botones: Omitir (siempre), Atrás y Siguiente. Tocar lo iluminado también avanza; en el último paso hace lo que haría de verdad.
- Teclado: Esc omite, flechas y Enter. El botón Atrás de Android vuelve un paso; en la presentación omite.
- Se puede repetir desde Más > Configuración > "Ver el tutorial".

## Cuándo sale
Una vez por dispositivo, a quien no lo haya visto: la app no sabe desde qué versión se actualizó, y no hace falta, porque ninguna anterior tenía tutorial. Se marca visto al terminarlo u omitirlo; si se cierra la app a medias, vuelve a salir. Si no se puede leer la marca, no sale.

Vive dentro del `AdaptiveShell`: nunca tapa el inicio de sesión, la preparación de la cuenta, el PIN ni un diálogo.

## Enfoques
1. Pantallas cortas: más barato y estable. Descartado por Eduardo.
2. **Guía sobre la app real (elegido).** Con código propio, sin paquete nuevo. Cada botón señalado se envuelve en `TutorialTarget`; la capa mide su posición. Si un botón no aparece, la tarjeta sale centrada: el tutorial nunca se traba.

## Límites
- Sin cambio de base de datos ni de servidor; la marca va en el almacenamiento seguro del dispositivo, como la del aviso de actualización.
- No crea datos ni toca los del usuario.
