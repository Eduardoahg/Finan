# Más en dos menús y accesos directos — diseño corto

Aprobado por el usuario el 2026-12-21 («Así está bien, hazlo»). Va **antes** de programar la Fase 5 parte 2.

## Para qué

Hoy Más es una lista larga donde las funciones ("Organización") quedan encima de los ajustes ("App"), y eso se ve desordenado. Además, para llegar a Recurrentes y similares siempre hay que entrar a Más.

## Qué cambia

1. **Más** queda con tres filas:
   - **Pendientes de revisión** (con su contador), arriba como hoy.
   - **Otras opciones** → pantalla nueva con Categorías, Fuentes de ingreso, Recurrentes, Préstamos, Metas y Compras en línea.
   - **Configuración** → pantalla nueva con Cuenta, Seguridad, Preferencias, Tasas de cambio, Respaldo e importación, y Ocultar montos.
   - Debajo, la versión de la app como hoy.
2. **Movimientos**: fila de accesos (chips con desplazamiento horizontal) bajo el buscador: Pendientes (con contador si hay), Recurrentes, Compras en línea, Categorías, Fuentes de ingreso.
3. **Cuentas**: fila de accesos arriba de la lista: Préstamos y Metas.
4. Todo sigue disponible desde Más > Otras opciones.

## Enfoques considerados

- **Dos pantallas nuevas bajo Más** (elegido): es lo que pidió el usuario: un mini menú "Otras opciones" y otro "Configuración", separados.
- Dos secciones con un separador en la misma pantalla: no resuelve que las funciones queden encima de los ajustes.

## Rutas

Las rutas actuales (`/more/recurring`, `/more/preferences`, …) **no cambian**, para no romper enlaces ni la ruta de edición de pendientes. Se agregan `/more/options` y `/more/settings` como pantallas de lista; los accesos de Movimientos y Cuentas hacen `push` a las rutas existentes.

## Restricciones

- Textos nuevos en el ARB; tokens de tema; responsivo como el resto (en ≥ 1024 dp los chips caben en una línea).
- Sin cambios de datos ni de paquetes.

## Tests

- Más muestra Pendientes, Otras opciones y Configuración, y cada una abre su pantalla con sus filas.
- Movimientos muestra los chips y cada uno navega a su ruta; el de Pendientes muestra el contador.
- Cuentas muestra Préstamos y Metas.
- Los tests de widgets existentes que tocaban filas de Más se ajustan a la nueva navegación.

## Decisiones mías (para revisar)

1. Pendientes se queda en Más arriba (además del chip en Movimientos).
2. Las rutas viejas se conservan; solo se agregan dos.
3. Los chips de Movimientos se muestran también en pantallas anchas.
