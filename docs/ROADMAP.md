# Roadmap — Finan

Cada fase termina con: `flutter analyze` sin issues, `flutter test` en verde y build debug exitoso en Android, Windows y Web. Ninguna fase arranca sin aprobación explícita del usuario. Instalación de paquetes: se lista y se confirma antes de ejecutar.

---

## Fase 1 — Base, tema, DB local y núcleo contable (MVP)

Estado: implementada el 2026-12-10. La extracción de textos a ARB se movió a la Fase 2 y se terminó el 2026-12-22.

**Objetivo:** app compilable en las 3 plataformas donde se pueden crear cuentas y registrar ingresos, gastos y transferencias, 100 % offline.

Tareas
1. `git init`, `.gitignore` ampliado (`env/*.json` salvo `example.json`, `.env`), primer commit.
2. Confirmar e instalar paquetes de Fase 1 (ARCHITECTURE §1); verificar compatibilidad con `material_ui`.
3. `analysis_options.yaml` estricto; estructura de carpetas (ARCHITECTURE §2); `bootstrap`, `env.dart`, `AppLogger`, `Result/Failure`, `Clock`, `IdGenerator` (UUID v7).
4. `core/money`: `Currency` (tabla ISO), `Money`, `MoneyParser`, `MoneyFormatter`, `FxConverter` con `BigInt` + tests exhaustivos.
5. `core/theme`: tokens claro/oscuro, Inter empaquetada, estilos de monto tabulares, verificación de contraste AA.
6. Shell adaptativo (`NavigationBar` / `NavigationRail` / barra lateral) con `go_router`.
7. Drift: `AppDatabase` multiplataforma (nativo + WASM; copiar `sqlite3.wasm` y `drift_worker.js` a `web/`), tablas `user_settings`, `accounts`, `categories`, `income_sources`, `counterparties`, `tags`, `transaction_tags`, `transactions`, `exchange_rates` con columnas de sync desde el día 1; semilla de categorías.
8. Feature **Cuentas**: CRUD, tipos (efectivo, banco, tarjeta con límite/corte/pago, ahorro/alcancía, inversión), saldo derivado, archivar.
9. Feature **Ingresos**: fuentes configurables (alquiler, freelance, salario, ventas, comisiones, dividendos, reembolsos, regalos, otros), pagador, etiquetas, notas.
10. Feature **Gastos**: categoría/subcategoría, comercio, método de pago, nota.
11. Feature **Transferencias**: entre cuentas (incluido pago de tarjeta), con monto destino si las monedas difieren; excluidas de ingresos/gastos.
12. Lista de movimientos con búsqueda simple, edición y borrado lógico con "deshacer".
13. Configuración mínima: moneda base, monedas secundarias, tema.

Criterios de aceptación
- Ningún `double` en código de dinero (verificable con búsqueda en `lib/`).
- Saldo de cada cuenta = cálculo manual en tests con casos de ingreso, gasto, transferencia y ajuste.
- Pagar la tarjeta no altera totales de ingresos ni gastos.
- La app abre y persiste datos tras reinicio en Android, Windows y Web (Chrome/Edge).

---

## Fase 2 — Dashboard, reportes, multimoneda y exportación

Estado: implementada el 2026-12-10. Los textos de todas las pantallas están en el ARB desde el 2026-12-22 (regla en CLAUDE.md: todo texto nuevo va al ARB); los nombres de tipos, los mensajes de validación de `domain` y `data` y los avisos de archivo demasiado grande siguen en Dart. Atajos: `Ctrl+N` nuevo movimiento y `/` buscar en Movimientos.

**Objetivo:** visión clara del dinero y portabilidad de datos.

Tareas
1. Dashboard: patrimonio neto, saldos por tipo de cuenta, ingresos vs. gastos del mes, próximos vencimientos de tarjetas.
2. Reportes: gastos por categoría, ingresos por fuente, evolución mensual, flujo de caja; gráficos con `fl_chart` usando la paleta semántica.
3. Multimoneda completa: historial de tasas, sugerencia de última tasa, edición de tasa por transacción, totales en moneda base y desglose por moneda original.
4. Filtros avanzados: rango de fechas, cuentas, categorías, fuentes, etiquetas, contraparte, tipo, monto.
5. Vista de tabla en escritorio/web con columnas ordenables; paneles lista/detalle.
6. Extraer los textos de la UI a ARB (`gen-l10n`).
7. Exportación/importación JSON versionada (con dry-run y validación) y CSV (con mapeo de columnas, dedupe y neutralización de CSV injection).

Criterios de aceptación
- Reportes excluyen transferencias y ajustes (test dedicado).
- Exportar → borrar datos → importar restaura exactamente el mismo estado (test de ida y vuelta).
- Una transacción en USD conserva su `baseAmountMinor` aunque se registre una nueva tasa.

---

## Fase 3 — Préstamos, metas de ahorro y recurrencias

**Objetivo:** planificación y compromisos financieros.

Tareas
1. Tablas `loans`, `loan_installments`, `loan_payments`, `savings_goals`, `goal_contributions`, `recurring_rules` + migración Drift con test.
2. **Deudas que debo**: alta con capital, tasa (bp), método (sin interés, interés fijo, francés), plazo, frecuencia; calendario de cuotas; registrar pago dividiendo capital (transferencia) e interés (gasto); capital restante.
3. **Dinero que me deben**: préstamo a terceros, abonos parciales, saldo pendiente, intereses cobrados como ingreso.
4. Metas: objetivo, fecha límite, progreso visual, aportes/retiros vinculados a transacciones reales, ritmo sugerido para llegar a tiempo.
5. Recurrencias: alquileres, suscripciones, nómina, cuotas; modo automático o "preguntar"; generador idempotente al abrir la app; vista de próximos movimientos. Extras acordados (2026-12-10): saldo proyectado a 90 días, costo anual de suscripciones, detector de cambio de precio, selector de gráfica. "Por confirmar" con avisos a los 15/25/30/45 días (en la app y notificación del sistema en Android/Windows) y salto automático 48 h después del último. Diseño: `docs/superpowers/specs/2026-12-10-phase3-recurrences-design.md`.
6. Alertas locales en la app (cuota próxima, tarjeta por vencer, meta atrasada) con color ámbar.

**Estado:** Parte 1 (recurrencias) implementada el 2026-12-10. Parte 2 (préstamos: deudas que debo y dinero que me deben) implementada el 2026-12-10. Diseño: `docs/superpowers/specs/2026-12-10-phase3-loans-design.md`.
**Parte 3 (implementada el 2026-12-11):** ahorro y metas: rendimiento de cuentas de ahorro (tasa con historial, interés simple/compuesto, retención, certificados, estimado vs. real, proyección), metas con aportes vinculados a transferencias, ritmo sugerido y alertas (meta atrasada, certificado por vencer). Proyección con horizontes de 3/6/12/24 meses y libre de 1 a 600 meses. Esquema v4. Diseño: `docs/superpowers/specs/2026-12-11-phase3-savings-goals-design.md`.
**Parte 4 (implementada el 2026-12-12; fusionada en `main` y subida):** préstamos estilo RD: tasa mensual, solo rédito, tasa variable, seguros, mora, penalidad y garantía en ahorros. Esquema v5 y respaldo v5. Diseño: `docs/superpowers/specs/2026-12-12-phase3-rd-loans-design.md`. Plan: `docs/superpowers/plans/2026-12-12-phase3-rd-loans.md`.
**Parte 5 (implementada y fusionada en main el 2026-12-13):** tarjetas y compras en línea: ciclo de tarjeta (corte, pago, pago mínimo), cuotas y extrafinanciamientos con su plan, couriers, calculadora de aduana y compras en línea (estimado vs. real, recibir paquete). Esquema v6. Diseño: `docs/superpowers/specs/2026-12-12-phase3-cards-online-purchases-design.md`. Plan: `docs/superpowers/plans/2026-12-12-phase3-cards-online-purchases.md`.
**Fase 3 completa y fusionada en `main`.** El san y el impuesto 0.20 % a transferencias se quitaron del alcance (decisión del usuario, 2026-12-12: detalle de banco; ver el diseño de la parte 5).

Criterios de aceptación
- Suma de cuotas generadas = capital + intereses exactos al centavo.
- Pagar una cuota actualiza capital restante, cuota y transacciones en una sola transacción SQL.
- Ejecutar el generador de recurrencias dos veces no duplica movimientos.

---

## Fase 4 — Autenticación, seguridad avanzada y sincronización Supabase

La fase se parte en 4 partes:
1. **Servidor y cuentas** (implementada y fusionada en main el 2026-12-13): proyecto Supabase, 23 tablas con RLS, `sync_guard`, `assert_same_owner`, `delete_my_account`, test de aislamiento, inicio de sesión por OTP de correo, cerrar sesión y eliminar cuenta. Sin sync. Diseño: `docs/superpowers/specs/2026-12-13-phase4-part1-server-accounts-design.md`. Plan: `docs/superpowers/plans/2026-12-13-phase4-part1-server-accounts.md`. Configuración: `docs/SUPABASE_SETUP.md`.
   - **Puerta de entrada y mejoras de uso** (fusionada en main el 2026-12-14): con la nube configurada la app abre en Bienvenida (Iniciar sesión / Crear cuenta en pantallas separadas; con sesión guardada entra directo a Inicio, también sin conexión), aviso arriba de toda la app cuando no hay conexión (sonda al servidor, sin paquetes nuevos), formulario de movimiento con "Entre mis cuentas" y guía para registrar pagos por transferencia como gasto, selector visual de categorías, navegación por pestañas que siempre abre la página de inicio de cada una, vista previa de recientes oculta en Android y firma de release con `android/key.properties` (ignorado por git; el keystore se guarda fuera del repositorio y debe respaldarse, nunca versionarse; sin él, el release usa las claves de debug). Logo `assets/branding/logo_app.png` en Bienvenida; el icono de app se añadió el 2026-12-14 y los colores a elegir, el 2026-12-27 (ver «Apariencia»). Diseño: `docs/superpowers/specs/2026-12-13-login-gate-transfer-categories-design.md`.
   - **Aviso de actualización** (fusionado en main el 2026-12-20): busca versiones nuevas al abrir y desde Más; Android descarga e instala, Windows abre el instalador, Web recarga. Cómo publicar: `docs/RELEASES.md`.
2. **Sincronización** (implementada y fusionada en main el 2026-12-20; falta la prueba manual con dos dispositivos, `docs/SUPABASE_SETUP.md` §4): una base local por cuenta, activación de nube, adopción de datos locales, motor push/pull, LWW, tombstones, cursores. Notas heredadas de la parte 1 en `ARCHITECTURE.md` §5.5. Diseño: `docs/superpowers/specs/2026-12-15-phase4-part2-sync-design.md`.
3. **Bloqueo y privacidad** (implementada y fusionada en main el 2026-12-20): PIN, huella o rostro en Android, auto-bloqueo, límite de intentos, recuperación por correo, impedir capturas, ocultar al cambiar de ventana. Diseño: `docs/superpowers/specs/2026-12-20-phase4-part3-app-lock-design.md`.
4. **Endurecimiento** (implementada y fusionada en main el 2026-12-20; publicada en la v0.0.9): CSP, respaldo JSON cifrado y datos fuera de la copia de Android. Se evaluó SQLCipher y la base local queda sin cifrar.

Las tareas de abajo son el alcance total de la fase.

**Objetivo:** proteger la app y sincronizar entre dispositivos a costo $0.

Tareas
1. Proyecto Supabase gratuito; migraciones SQL en `supabase/migrations/` con tablas, `CHECK`, triggers `sync_guard` y `assert_same_owner`, RLS explícito por tabla; script de pruebas RLS con dos usuarios.
2. Config por `--dart-define-from-file`; `env/example.json` versionado.
3. Auth: email + contraseña / OTP por correo, PKCE; sesión en secure storage (A/W).
4. Activación de nube desde Modo Solo Local, adopción de datos locales, cierre de sesión con opción de conservar/borrar datos.
5. Motor de sync (push/pull incremental, LWW, tombstones, cursores, corrección de desfase de reloj, backoff) + tests contra fake.
6. Realtime opcional como "poke" de sync.
7. Bloqueo de app: PIN (Argon2id), biometría Android, Windows Hello opcional, auto-bloqueo, límite de intentos.
8. Privacidad: modo ocultar saldos, `FLAG_SECURE` en Android, overlay al perder foco en Windows/Web.
9. CSP en `web/index.html`; evaluación de SQLCipher para cifrado local en A/W; respaldo JSON cifrado. Hecho el 2026-12-20: respaldo cifrado, CSP y datos fuera de la copia de Android; la base local queda sin cifrar por decisión de Eduardo.

Criterios de aceptación
- Usuario A no puede leer ni modificar filas de B (test SQL).
- Editar la misma transacción en dos dispositivos sin conexión converge al mismo estado tras sync.
- Ninguna clave/token aparece en código fuente, logs ni en `pubspec`/assets.

---

## Transversal — Reportar un problema

Pedido por el usuario el 2026-12-22, fuera de las fases: pantalla en Configuración para mandar un reporte anónimo (tipo, texto, versión y plataforma) a una tabla de Supabase que los clientes no pueden leer. El aviso por correo queda pendiente de una clave de servicio de correo. Diseño: `docs/superpowers/specs/2026-12-22-bug-report-design.md`.

## Transversal — Tutorial de primera vez

Pedido por el usuario el 2026-12-22 para la 0.9.0, fuera de las fases: una guía de ocho pasos que señala los botones reales de la app. Sale una vez por dispositivo, también a quien actualiza, y se repite desde Configuración. Diseño: `docs/superpowers/specs/2026-12-22-first-run-tutorial-design.md`.

## Transversal — Animaciones

Pedido por el usuario el 2026-12-27, fuera de las fases: animaciones breves para mejorar la estética, sin paquetes nuevos. Reglas en `docs/ARCHITECTURE.md` §8.5. Revisadas en el emulador de Android; falta verlas en un teléfono y en Windows.

## Transversal — Apariencia

Pedido por el usuario el 2026-12-27, fuera de las fases (0.9.10): 20 colores y 54 íconos, color de la app a elegir y tarjetas de Inicio que se ocultan y se ordenan. Sin paquetes nuevos ni cambios en la base de datos o Supabase. En la 0.9.11: el aspecto se sincroniza entre dispositivos (esquema v11 y migración `user_settings_appearance`), ícono a elegir en cuentas y metas, y color e ícono propios en las subcategorías. Reglas en `docs/ARCHITECTURE.md` §8.1.

## Transversal — Pantalla grande y web publicada

Pedido por el usuario el 2026-12-31, fuera de las fases (0.9.12): barra lateral con Préstamos y Metas, Inicio en tablero, Cuentas con el detalle al lado y formularios en ventana desde 1024 dp; la sincronización busca cambios cada 30 s; los formularios empiezan en la última cuenta usada y «Aportar» a una meta ofrece todas las cuentas. Web en `https://finan-rd.pages.dev` (Cloudflare Pages gratis, pasos en `docs/RELEASES.md`). Sin paquetes nuevos ni cambios en la base de datos o Supabase. Diseño: `docs/superpowers/specs/2026-12-31-desktop-layout-design.md`.

## Fase 5 — Captura de movimientos con bandeja de revisión

**Estado (2026-12-27):** las cuatro partes están publicadas (la última mejora, en la 0.9.9), igual que la primera parte del asistente local. Falta probarlas en un teléfono con notificaciones y capturas reales. La IA en la nube (2026-12-26) y la de Chrome (2026-12-27) se descartaron por decisión del usuario. Diseño: `docs/superpowers/specs/2026-12-26-phase5-part4-local-reading-design.md`.

**Objetivo:** capturar movimientos automáticamente sin perder control ni seguridad.

Tareas
1. Tablas locales `pending_items` y `processed_messages`; bandeja "Pendientes de revisión" (aprobar, editar, descartar, aprobar en lote).
2. Entrada manual: pegar texto de alerta bancaria y subir extracto CSV. El CSV ya existe desde la Fase 2 (asistente de mapeo, vista previa con duplicados) y se queda así: no pasa por la bandeja (decisión del usuario, 2026-12-20). Parte 1 (bandeja + pegar + lectores general y Banco Popular): `docs/superpowers/specs/2026-12-20-phase5-part1-inbox-paste-design.md`.
   Orden de partes: 1 = bandeja + pegar, 2 = notificaciones de Android, 3 = compartir texto y leer capturas, 4 = mejorar la lectura en el dispositivo.
3. Parsers locales deterministas por banco con fixtures sintéticos y límites de tamaño.
   Notificaciones de Android (incluye SMS sin `READ_SMS`), opcional y apagada por defecto: un `NotificationListenerService` lee solo las apps que el usuario elige y lo entendido va a la bandeja (parte 2). Diseño: `docs/superpowers/specs/2026-12-21-phase5-part2-android-notifications-design.md`.
4. Compartir texto a Finan (Android) y leer capturas (Android, Windows, Web) en el dispositivo; todo llega a «Pegar alerta» para revisarlo antes de «Leer» (parte 3). Gmail con OAuth descartado por el scope restringido (2026-12-22). Diseño: `docs/superpowers/specs/2026-12-22-phase5-part3-share-and-screenshot-design.md`.
5. Mejorar la lectura en el dispositivo (parte 4): últimos 4 dígitos, fechas, comercios y tablas de capturas; categoría sugerida según el historial. Nada sale del dispositivo. Paso 1 (0.9.1): en 50 alertas inventadas, sin ajustar nada a ellas, los últimos 4 dígitos pasan de 16/32 a 26/32, las fechas de 22/27 a 25/27 y los comercios de 7/29 a 9/29, sin ningún dato equivocado en esos tres campos. Paso 2 (0.9.2): la bandeja propone la categoría de ese comercio que aparece en 2 de los 3 últimos gastos; si solo hay uno o dos, desde la 0.9.3, la del más reciente, así una corrección en «Editar» cuenta enseguida (decisión del usuario, 2026-12-26). En la 0.9.3, los avisos que solo traen el balance no se vuelven un gasto y se leen comercios como «en Tienda Ejemplo»: en las mismas 50 alertas, los comercios pasan de 9/29 a 14/29. En la 0.9.9, una transferencia recibida es ingreso aunque el aviso no diga «has recibido», y se leen comercios escritos en minúsculas si empiezan por un tipo de negocio («en farmacia demo»); en las mismas 50 alertas, tipo, monto y moneda pasan de 33/44 a 35/44, sin datos equivocados en dígitos, fecha y comercio. Paso 3 (IA de Chrome): probado el 2026-12-27 y descartado (decisión del usuario): completó 22 de 22 datos, pero inventó 8 comercios.
6. Texto no confiable: límites de tamaño, validador estricto en Dart y ninguna acción sin pasar por la bandeja.
7. Asistente: resúmenes y detección de fugas calculados localmente, sin IA. Primera parte hecha el 2026-12-22: tarjeta «El asistente notó» en Inicio (gasto grande, categoría que subió, posible suscripción, gastos pequeños frecuentes), todo local y sin IA. La IA local se probó ese día y leyó alertas peor que los lectores, así que se mejoraron los lectores en su lugar. Diseño: `docs/superpowers/specs/2026-12-22-insights-assistant-design.md`.
8. Retiros a la cartera (pedido el 2026-12-26, 0.9.4): la bandeja ofrece crear «Cartera/monedero» si no hay cuenta de efectivo y permite elegir la principal si hay varias. Diseño: `docs/superpowers/specs/2026-12-26-wallet-withdrawals-design.md`.
9. Avisos de recurrencias el día que toca, con hora opcional (pedido el 2026-12-26). Diseño: `docs/superpowers/specs/2026-12-26-recurring-due-notices-design.md`.

Criterios de aceptación
- Ningún flujo de captura crea transacciones sin aprobación en la bandeja (test).
- Batería de tests de inyección (correos que piden "ignora instrucciones", JSON malformado, montos absurdos, claves extra) → todos descartados o neutralizados.
- Sin IA en el equipo, pegar texto, leer capturas en el dispositivo y CSV funcionan completos offline (en Web, la primera lectura de una captura necesita conexión para descargar el lector).

---

## Ideas pendientes (sin fase asignada)

- **Escanear factura para llenar un gasto** (idea del usuario, 2026-12-15; implementada y publicada en la v0.7.0 el 2026-12-22; falta probarla en un teléfono con una factura real): en un gasto nuevo, tomar una foto o elegir una imagen de la factura y llenar monto, fecha y comercio, todo en el dispositivo. La persona revisa y guarda en el mismo formulario. Diseño: `docs/superpowers/specs/2026-12-22-receipt-scan-design.md`.
