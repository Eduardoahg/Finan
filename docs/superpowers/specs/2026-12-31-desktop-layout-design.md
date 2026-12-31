# Diseño: Finan en pantalla grande (Web y Windows)

Estado: opción A elegida por Eduardo el 2026-12-31. Este documento espera su aprobación. El arreglo de la sincronización (§6) ya está aprobado.

## 1. Por qué

Eduardo probó la web y le pareció «la misma app del cell». Desde 1024 dp hay barra lateral, pero lleva los 5 destinos del teléfono: préstamos, metas, recurrentes y pendientes quedan a dos o tres clics, dentro de «Más». Cuentas es una columna de 820 dp y los formularios ocupan toda la pantalla.

**Objetivo**: en una pantalla de 1024 dp o más, llegar con un clic a lo que más se mira y ver lista y detalle a la vez.

**Fuera de alcance**: el teléfono y las ventanas de menos de 1024 dp, que no cambian; funciones nuevas; paquetes nuevos; cambios de esquema o de servidor; publicar.

**Sería un fracaso** si se pierde lo que cada persona ya eligió en Apariencia (tarjetas de Inicio ocultas u ordenadas, color de la app), o si Web y Windows acaban con código distinto.

## 2. Opciones consideradas

- **A. Escritorio completo (elegida)**: barra con las secciones que más se miran, Inicio en tablero, Cuentas con detalle al lado, formularios en ventana. Más trabajo; aprovecha la pantalla.
- **B. Solo la barra lateral**: poco trabajo, pero las pantallas seguirían siendo las del teléfono.

## 3. Barra lateral (≥ 1024 dp)

Siete opciones, a petición de Eduardo (2026-12-31: menos opciones, y la configuración como está):

**Inicio, Movimientos, Cuentas, Reportes, Préstamos, Metas y Más.** Abajo, ocultar montos y el estado de la sincronización.

Criterio: va en la barra lo que se abre para mirar cómo va el dinero; se queda en «Más» lo que se configura de vez en cuando.

| Sección | Dónde | Por qué |
|---|---|---|
| Préstamos, Metas | Barra | Se consultan a menudo y hoy están a tres clics |
| Pendientes de revisión | «Más», con el número a la vista en la barra | Solo importa cuando hay algo |
| Próximos | Inicio, en su tarjeta | Ya se llega con un clic |
| Recurrentes, Compras en línea, Categorías, Fuentes de ingreso | «Más» → Otras opciones | Se tocan de vez en cuando |
| Ajustes y todo lo suyo | «Más» → Ajustes | Queda como está |

- «Más» y sus menús no cambian; las rutas tampoco. Préstamos y Metas siguen también en Otras opciones.
- La sección marcada se deduce de la dirección actual, también dentro de un detalle; lo demás que vive en «Más» marca «Más».
- Una sección abierta desde la barra no muestra la flecha de volver; un detalle o formulario, sí.
- Si la ventana es baja, la barra se desplaza; lo de abajo queda siempre visible.
- El estado de la sincronización dice cuándo fue la última y, al tocarlo, sincroniza. Sin nube no aparece.
- Se maneja con teclado y lector de pantalla; `Ctrl+N` y `/` siguen igual.
- El tutorial no cambia: sus pasos siguen en los mismos sitios.

Al estrechar la ventana por debajo de 1024 dp vuelve la navegación actual, en la misma pantalla.

## 4. Pantallas

**Inicio**
- Arriba, una fila de resúmenes: patrimonio neto, ingresos del mes, gastos del mes y por pagar en 7 días. Cuatro en fila desde 1280 dp; dos por fila antes.
- Debajo, dos columnas. Ancha: ingresos y gastos de 6 meses y tabla de últimos movimientos. Estrecha: próximos 7 días, cuentas por tipo y las demás tarjetas.
- Lo que la persona ocultó en Apariencia sigue oculto, y dentro de cada columna se respeta su orden. La gráfica acompaña a la tarjeta «mes»; «por pagar» acompaña a «semana».
- La búsqueda de arriba lleva a Movimientos con el cursor en el buscador (lo mismo que `/`).

**Cuentas**
- Lista a la izquierda, agrupada por tipo como ahora; detalle de la elegida a la derecha, con sus acciones y movimientos. Mismo patrón que Préstamos y Metas (`embedded`).
- Sin selección, el panel invita a elegir una cuenta.

**Formularios** (movimiento, cuenta, préstamo, meta, recurrente, compra, fuente de ingreso)
- Se abren en una ventana centrada, con la pantalla anterior detrás. Un clic fuera no la cierra, para no perder lo escrito; se cierra con su botón o `Esc`.
- Las rutas son las mismas: un enlace directo o recargar la página abre el formulario igual.

Movimientos, Préstamos, Metas, Próximos y Reportes ya usan la pantalla grande y no cambian, salvo la flecha de volver.

## 5. Límites

- Montos solo con `AmountText`/`CountingAmount`: ocultar montos funciona en todo lo nuevo.
- Solo colores, espacios y radios de `core/theme`. Textos nuevos, en `app_es.arb`.
- Un solo diseño por ancho, no por plataforma.

Decisiones mías, que se pueden cambiar: qué va en la barra (tabla de §3), el corte de 1280 dp para los cuatro resúmenes y que el clic fuera no cierre los formularios.

## 6. Sincronización (aprobado)

Con la app a la vista, los cambios de otros equipos solo se buscaban cada 5 minutos, y volver a la ventana sin haberla tapado no contaba como volver.

- Un ciclo cada **30 segundos** mientras la app está a la vista, en las tres plataformas.
- Un ciclo al recuperar el foco la ventana.
- Nada en segundo plano, como hasta ahora. Los reintentos tras un fallo siguen creciendo hasta 5 minutos.

Costo: un ciclo sin novedades son 24 peticiones de cerca de 1 KB; unos 3 MB por hora con la app a la vista. Si crece el número de personas, conviene una sola consulta que diga si hay novedades (pide una función nueva en el servidor).

## 7. Orden

1. Sincronización.
2. Barra lateral.
3. Inicio y Cuentas.
4. Formularios en ventana.

Cada parte termina con análisis limpio y pruebas en verde, con pruebas de widget a 1440, 1024 y 400 dp de ancho: la última confirma que el teléfono no cambió.
