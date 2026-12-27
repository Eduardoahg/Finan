# Aviso de actualización dentro de la app — diseño

Aprobado por el usuario el 2026-12-19 (diseño corto) y arrancado el 2026-12-20.

## Qué hace
- Al abrir la app (y al volver a ella otro día), en compilaciones de release, revisa si hay versión nueva. No bloquea y falla en silencio.
- Aviso con versión, novedades, "Ahora no" (no vuelve a salir solo hasta el día siguiente) y "Actualizar".
- **Más > Buscar actualización** hace lo mismo a pedido y sí dice si ya está al día o si falló.
- Android: descarga el APK con progreso y abre la confirmación del sistema. Si falta el permiso "instalar apps desconocidas", lo explica y abre los ajustes.
- Windows: descarga el instalador, lo abre y cierra Finan. El instalador vuelve a abrir la app.
- Web: compara con el `version.json` que publica `flutter build web` y recarga la página.

## De dónde sale
- Repositorio público `Eduardoahg/Finan`, el mismo del código. La 0.0.6 usaba `Finan-descargas`, cuando el del código era privado.
- Cada release `vX.Y.Z` lleva `finan-update.json` (lo crea `tool/make_update_manifest.dart`), el APK y, cuando exista, el instalador de Windows. La app lee `releases/latest/download/finan-update.json`; una pre-release no cuenta como "latest".

```json
{"format": "finan-update", "version": "0.0.6", "notes": "- …",
 "files": {"android": {"name": "finan-0.0.6.apk", "size": 123, "sha256": "…"}, "windows": {"name": "finan-0.0.6-setup.exe", "size": 123, "sha256": "…"}},
 "signature": "…"}
```

- Una plataforma que no está en `files` no recibe aviso.

## Seguridad
- El manifiesto es contenido no confiable: tamaño máximo, formato, versión `X.Y.Z`, nombre de archivo con lista blanca de caracteres y extensión de la plataforma. La URL nunca viene en él: se arma con el repositorio fijo, la versión y el nombre.
- Solo HTTPS, también en cada redirección. La descarga se corta si pasa del tamaño anunciado y se rechaza si no llega a él.
- Android solo instala encima si la firma es la misma. Windows no comprueba firmas (un certificado costaría dinero), así que lo hace la app desde la 0.9.8: el manifiesto va firmado con Ed25519 y lleva el SHA-256 de cada archivo; sin firma válida o con otro contenido no se instala nada. La clave privada no está en GitHub, así que controlar la cuenta no basta. Las versiones anteriores no lo comprueban. La cuenta debe tener igualmente verificación en dos pasos.
- La petición no lleva ningún dato del usuario.

## Decisiones
- Sin paquetes nuevos: `dart:io` para la red, `PackageInstaller` de Android por un `MethodChannel`, `fetch` en Web.
- La versión vive en `lib/core/app_version.dart`; un test exige que coincida con `pubspec.yaml`.
- "Ahora no" se guarda por dispositivo en el almacenamiento seguro, no en la base de la cuenta: el aviso también sale sin sesión.
- La 0.0.5 no sabe actualizarse: la siguiente se instala a mano.
