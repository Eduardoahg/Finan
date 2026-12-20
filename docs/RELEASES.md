# Publicar una versión

La app busca versiones en el repositorio público `Eduardoahg/Finan` (diseño: `docs/superpowers/specs/2026-12-20-app-update-design.md`). Publicar requiere el OK explícito de Eduardo.

1. Subir la versión en `pubspec.yaml` (`X.Y.Z+N`; `N` siempre mayor, Android no instala un código menor) y en `lib/core/app_version.dart`.
2. Android, con `android/key.properties` presente (misma firma de siempre; con otra firma Android rechaza la actualización):
   `flutter build apk --release --dart-define-from-file=env/<entorno>.json` y renombrar a `finan-X.Y.Z.apk`.
3. Windows: `flutter build windows --release --dart-define-from-file=env/<entorno>.json` y luego Inno Setup 6:
   `iscc /DAppVersion=X.Y.Z /DRuntimeDir="<Visual Studio>\VC\Redist\MSVC\<versión>\x64\Microsoft.VC145.CRT" windows\installer\finan.iss`
   Sale `build/installer/finan-X.Y.Z-setup.exe`.
4. Manifiesto: `dart run tool/make_update_manifest.dart --notes notas.md --android finan-X.Y.Z.apk --windows finan-X.Y.Z-setup.exe`
   Sale `build/finan-update.json`. Sin `--windows`, los usuarios de Windows no reciben aviso.
5. En `Eduardoahg/Finan`, crear la release con etiqueta **`vX.Y.Z`** exacta (sin `-alpha`), **no** marcada como pre-release, con los instaladores y `finan-update.json`. Subir los archivos antes de publicarla (borrador primero): la app la ofrece desde ese momento.

Las notas se muestran como texto simple: sin tablas, enlaces ni negritas.

La 0.0.5 no sabe actualizarse: la primera versión con este aviso se instala a mano. La 0.0.6 busca en el repositorio anterior, `Finan-descargas`, que solo lleva hasta la 0.0.7.
