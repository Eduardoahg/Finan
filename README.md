# Finan

App de finanzas personales offline-first para Android, Windows y Web (Flutter).

- Reglas del proyecto: [`CLAUDE.md`](CLAUDE.md)
- Arquitectura: [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md)
- Fases: [`docs/ROADMAP.md`](docs/ROADMAP.md)

## Desarrollo

```sh
flutter pub get
dart run build_runner build
flutter analyze
flutter test
flutter run -d windows --dart-define-from-file=env/dev.json   # o -d chrome / un Android
```

`env/dev.json` no se versiona; cópialo desde `env/example.json`.
Web: `web/sqlite3.wasm` debe coincidir con la versión del paquete `sqlite3`
(release en github.com/simolus3/sqlite3.dart) y `web/drift_worker.js` con la de `drift`.
