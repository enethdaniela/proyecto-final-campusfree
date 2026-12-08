# CampusFree

Proyecto universitario de ingeniería agéntica. Este repositorio contiene la
estructura inicial para documentar la propuesta, arquitectura, API, seguridad,
uso de MCP, investigación y retrospectiva antes de implementar la aplicación.

## Estado

La base Flutter web del paso 2.1 incluye modelos de dominio, contratos de
persistencia y una pantalla inicial. La conexión a Supabase y las pantallas
de grupos y horarios corresponden al paso 2.2.

## Estructura

- `docs/`: documentación y registros del proyecto.
- `spec/`: especificaciones funcionales y técnicas.
- `lib/`: código de la aplicación Flutter por capas.
- `test/`: pruebas de modelos y arranque.
- `.github/workflows/`: configuración base, análisis, pruebas y build web.
- `evidencias/`: evidencias del trabajo universitario.

## Ejecución local

Instala Flutter 3.47.7, que incluye Dart 3.13.5. Desde la raíz del repositorio
ejecuta los siguientes comandos.

```sh
flutter pub get --enforce-lockfile
flutter run -d chrome
```

Para verificar y compilar el mismo artefacto que CI, ejecuta estos comandos.

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos --fatal-warnings
flutter test
flutter build web --release
```

GitHub Actions publica `campusfree-web` con el contenido de `build/web/`.
Descarga y descomprime el artefacto y sírvelo mediante un servidor HTTP.
La pantalla inicial se ejecuta sin configuración remota. En el paso de
persistencia se usarán `SUPABASE_URL` y `SUPABASE_ANON_KEY` de la plantilla.

## Documentación

Consulta `AGENTS.md` antes de contribuir. Los documentos iniciales están en
`docs/`.

## Hook de calidad

Con Python 3 y Flutter en PATH, activa el hook en el clon con
`git config --local core.hooksPath .githooks`. El hook valida el índice antes
de cada commit. Consulta [la configuración y evidencia](docs/hooks.md) y
[la investigación del algoritmo](docs/investigacion.md).
