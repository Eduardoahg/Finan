# Publicar una versión

La app busca versiones en el repositorio público `Eduardoahg/Finan` (diseño: `docs/superpowers/specs/2026-12-20-app-update-design.md`). Publicar requiere el OK explícito de Eduardo.

1. Subir la versión en `pubspec.yaml` (`X.Y.Z+N`; `N` siempre mayor, Android no instala un código menor) y en `lib/core/app_version.dart`.
2. Android, con `android/key.properties` presente (misma firma de siempre; con otra firma Android rechaza la actualización):
   `flutter build apk --release --dart-define-from-file=env/<entorno>.json` y renombrar a `finan-X.Y.Z.apk`.
3. Windows: `flutter build windows --release --dart-define-from-file=env/<entorno>.json` y luego Inno Setup 6:
   `iscc /DAppVersion=X.Y.Z /DRuntimeDir="<Visual Studio>\VC\Redist\MSVC\<versión>\x64\Microsoft.VC145.CRT" windows\installer\finan.iss`
   Sale `build/installer/finan-X.Y.Z-setup.exe`.
4. Manifiesto: `dart run tool/make_update_manifest.dart --notes notas.md --key <carpeta de las firmas>/finan-update-signing.key --android finan-X.Y.Z.apk --windows finan-X.Y.Z-setup.exe`
   Sale `build/finan-update.json`, firmado con esa clave. La clave es secreta: vive fuera del repositorio, junto al almacén de firmas de Android, y necesita copia de seguridad. Si se pierde, las versiones instaladas rechazan toda actualización y hay que instalar a mano una versión con otra clave pública (`tool/make_update_key.dart`, `update_public_key.dart`).
   Sin `--windows`, los usuarios de Windows no reciben aviso.
5. En `Eduardoahg/Finan`, crear la release con etiqueta **`vX.Y.Z`** exacta (sin `-alpha`), **no** marcada como pre-release, con los instaladores y `finan-update.json`. Subir los archivos antes de publicarla (borrador primero): la app la ofrece desde ese momento.

Las notas se muestran como texto simple: sin tablas, enlaces ni negritas.

La 0.0.5 no sabe actualizarse: la primera versión con este aviso se instala a mano. La 0.0.6 busca en el repositorio anterior, `Finan-descargas`, que solo lleva hasta la 0.0.7.

## Web

Alojamiento: Cloudflare Pages, plan gratuito (pedido del usuario, 2026-12-31). Se eligió porque deja poner cabeceras propias (`web/_headers`), que la base de datos local aprovecha y que impiden abrir Finan dentro de otra página. GitHub Pages no las permite, y el plan gratuito de Netlify tiene un tope mensual que detiene el sitio.

1. `flutter build web --release --no-web-resources-cdn --dart-define-from-file=env/<entorno>.json`. `web/_headers` queda en `build/web`.
2. Subir la carpeta con Wrangler, el programa oficial de Cloudflare: `wrangler pages deploy build/web --project-name finan-rd --branch main`. Publica en `https://finan-rd.pages.dev`. Ningún archivo puede pasar de 25 MiB. La primera vez en una PC: `wrangler login --scopes account:read user:read pages:write`.
3. Abrir la dirección y comprobar que carga, que `crossOriginIsolated` es `true` y que se puede iniciar sesión.
