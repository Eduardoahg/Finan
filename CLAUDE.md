# Finan — Reglas del proyecto

App de finanzas personales Flutter, offline-first, para **Android, Windows y Web** desde un solo código.
Documentos fuente de verdad: `docs/ARCHITECTURE.md` (diseño técnico) y `docs/ROADMAP.md` (fases).
Si una decisión contradice esos documentos, se actualiza el documento primero.

## Entorno

- Flutter 3.50.x stable, Dart SDK `^3.14`. Paquete raíz: `finan_app`.
- Material está desacoplado del framework: importar `package:material_ui/material_ui.dart`, **no** `package:flutter/material.dart`.
- Idioma de UI: español. Textos en `lib/l10n/app_es.arb` (`gen-l10n`), se leen con `context.l10n`. Todo texto nuevo va al ARB; solo los nombres de tipos y mensajes de validación de `domain`/`data` siguen en Dart. Código, identificadores y commits en inglés.
- Localización Material: `GlobalMaterialLocalizations.delegates` de `material_ui`.
- Android necesita el NDK que pide Flutter (`ndkVersion = flutter.ndkVersion`); se instala con `android sdk install ndk/<versión>`.

## Flujo de trabajo

1. Trabajar por fases (`docs/ROADMAP.md`). No adelantar funcionalidades de fases futuras.
2. **No instalar paquetes ni cambiar dependencias sin confirmación explícita del usuario.**
3. Antes de declarar algo terminado: `dart run build_runner build`, `flutter analyze` (0 issues) y `flutter test` en verde. Reportar la salida real.
4. Cada fase termina compilando en las 3 plataformas: `flutter build apk --debug`, `flutter build windows --debug`, `flutter build web --no-web-resources-cdn` (la CSP de `web/index.html` no permite el CDN).
5. Cambios de esquema Drift: subir `schemaVersion`, escribir migración y test de migración. Nunca editar una migración ya publicada.
6. Commits pequeños con Conventional Commits. No hacer commit de `env/*.json`, `.env` ni claves.

## Arquitectura (resumen)

- Feature-first: `lib/features/<feature>/{data,domain,presentation}`. Código transversal en `lib/core/`.
- `domain`: Dart puro (sin Flutter, sin Drift, sin Supabase). Entidades inmutables + interfaces de repositorio.
- `data`: DAOs Drift, DTOs de sync, implementaciones de repositorio. Única capa que toca la DB o la red.
- `presentation`: widgets + providers Riverpod. Los widgets nunca llaman a la DB ni a la red directamente.
- Estado: Riverpod 3 con `riverpod_generator`. Lecturas reactivas vía `Stream` de Drift (`watch`). Mutaciones: los widgets llaman a métodos del repositorio expuesto por provider, que validan y devuelven `Result`. `Notifier` solo para estado de UI (p. ej. modo privacidad).
- Navegación: `go_router`. Rutas declaradas en `lib/app/router.dart`.
- Errores: tipos `Result<T>` / `Failure` sellados en el dominio; no lanzar excepciones a través de capas.

## Dinero (regla dura)

- **Prohibido `double`/`float`/`num` para dinero**, tasas o porcentajes. Ni en DB, ni en dominio, ni en UI.
- Montos: `int` en unidad mínima (`amountMinor`) + código ISO-4217 (`currencyCode`). Usar el value object `Money`.
- Exponente por moneda desde la tabla ISO de `core/money` (DOP=2, USD=2, JPY=0, KWD=3). Nunca asumir 2.
- Tasas de cambio: `int` escalado 1e8 (`fxRateE8`). Intereses: puntos básicos (`int`, 1 % = 100 bp).
- Multiplicaciones/divisiones de dinero con `BigInt` y redondeo half-even explícito (en Web `int` es exacto solo hasta 2^53).
- Parsear entrada del usuario como texto → `int` (sin pasar por `double`). Formatear con `MoneyFormatter`, nunca `toStringAsFixed`.
- Cada transacción guarda moneda original + tasa del momento + `baseAmountMinor`. El historial no se recalcula si la tasa cambia.
- Transferencias (incluye pago de tarjeta, aporte a ahorro, abono de capital de préstamo) **nunca** cuentan como ingreso ni gasto.

## Seguridad (regla dura)

- Cero secretos en el código. Config vía `--dart-define-from-file=env/<entorno>.json` (en `.gitignore`). En cliente solo va la clave pública/anon de Supabase; **jamás** la `service_role`.
- Tokens y PIN hash solo en `flutter_secure_storage` (ver limitaciones Web en ARCHITECTURE §6).
- Supabase: RLS activo en todas las tablas (`auth.uid() = user_id`). Sin `DELETE` desde cliente (borrado lógico).
- Solo consultas parametrizadas (API tipada de Drift / query builder de Supabase). Prohibido concatenar SQL.
- Validar toda entrada en cliente (dominio) y servidor (`CHECK` + triggers).
- Logs: usar `AppLogger`, nunca `print`. Nada de montos, nombres de cuentas, correos, tokens ni trazas en logs de release.
- Sin IA en la nube: ni proveedores ni claves de IA (decisión del usuario, 2026-12-26).
- Contenido de alertas, capturas, CSV importados y respuestas de una IA del dispositivo = **no confiable** y se valida contra un esquema estricto; todo lo detectado va a la bandeja "Pendientes de revisión", nunca directo al libro.
- Exportación CSV: neutralizar celdas que empiecen por `= + - @ \t \r` (CSV injection).

## Diseño

- Fintech sereno y humano. Prohibido: degradados morados/cian, neón, glassmorphism, sombras pesadas, emojis decorativos en títulos.
- Usar solo los tokens de `lib/core/theme/` (colores semánticos, espaciado, radios). Nada de colores hex sueltos en widgets.
- Semántica de color: verde bosque = ingreso (y acento por defecto; el acento se elige en Apariencia y no cambia el significado de los demás); terracota = gasto; azul pizarra = ahorro/transferencia; ámbar = alertas/préstamos. El color nunca es el único indicador (signo, icono o texto).
- Montos siempre con `FontFeature.tabularFigures()` (estilo `AppTextStyles.amount*`). Contraste WCAG AA mínimo.
- Responsivo: < 600 dp `NavigationBar` inferior; 600–1023 dp `NavigationRail`; ≥ 1024 dp barra lateral + paneles lista/detalle.
- Modo privacidad: todo monto se renderiza mediante `AmountText`, que respeta el flag de ocultar saldos.

## Convenciones Dart

- `analysis_options.yaml` estricto; sin `// ignore` salvo con comentario que lo justifique.
- Archivos `snake_case.dart`; clases `PascalCase`; un widget público por archivo.
- Entidades con `freezed`; JSON con `json_serializable`. No editar archivos `*.g.dart` / `*.freezed.dart`.
- IDs: UUID v7 generados en cliente. Fechas: UTC en ms (`int`) + `occurredOn` local `YYYY-MM-DD` para reportes.
- Widgets `const` cuando se pueda; nada de lógica de negocio en `build`.
- Tests: `test/` espeja `lib/`. Obligatorios para `core/money`, cálculo de saldos, sync, parsers de alertas y validador de borradores.
- Widget tests con Drift: `NativeDatabase.memory()` + override de `appDatabaseProvider`. Las lecturas directas a la DB y `db.close()` se hacen bombeando el reloj fake (ver helpers en `test/app_smoke_test.dart`); `runAsync` se cuelga.
