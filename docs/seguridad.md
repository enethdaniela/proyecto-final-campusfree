# Seguridad y cierre documental del paso 5.2

## Alcance y resultado

Auditoría realizada el 8 de diciembre de 2026 sobre `main` en
`6f08363e554165c14cd76ba29dbb20a7754fbe70`, con los PR #7, #8, #9 y #10
integrados. La rama `feat/paso-5-2-cierre-seguridad` partió de ese mismo
commit y estaba limpia al iniciar la revisión. El alcance comprende las
referencias locales y remotas de ramas disponibles en el clon y sus 50
commits alcanzables. Gitleaks 8.30.1 examinó 30 commits; sus ocho coincidencias
se verificaron como UUID ficticios de pruebas. No se encontraron nombres de
archivos sensibles en el historial revisado.

Se consultaron las 79 dependencias alojadas resueltas por `pubspec.lock`.
OSV devolvió cero paquetes con avisos aplicables. La incidencia histórica
SEC-01 sigue sin poder cerrarse: no se confirmó la invalidación del código de
invitación en Supabase.

- [Inventario y consulta de dependencias](../evidencias/auditoria_dependencias.json)
- [Alcance e incidencias del historial](../evidencias/auditoria_historial.json)

## Datos, actores y fronteras de confianza

Los activos son horarios, alias, membresías, propuestas, códigos de
invitación y UUID de sesión. El UUID permite actuar como el integrante y se
trata como credencial. El cliente conserva el UUID en el dispositivo y el
servidor persiste su hash SHA-256.

Los actores considerados son integrantes legítimos, personas con un código
de invitación, clientes modificados que llaman directamente a las RPC,
usuarios locales con acceso al navegador y agentes que leen el repositorio.
Las fronteras son cliente–Supabase, almacenamiento local–otras aplicaciones
del mismo usuario, repositorio–agente y código fuente–pipeline.

El MVP utiliza alias y datos ficticios. Al unirse a un grupo se obtiene acceso
a los horarios y propuestas de ese grupo. El código de invitación concede
ese acceso y debe compartirse solo con los integrantes previstos.

## Modelo de amenazas

| Amenaza y entrada | Control observado | Límite o verificación pendiente |
| --- | --- | --- |
| Modificar horarios ajenos con una RPC manipulada | La RPC comprueba grupo, participante y hash de UUID, además de la titularidad del bloque | Verificación estática de la migración; falta contrastar los permisos desplegados |
| Leer un grupo ajeno mediante identificadores conocidos | Las cuatro RPC de lectura validan sesión y grupo | Los integrantes del grupo pueden consultar los horarios compartidos |
| Escribir directamente en tablas con la clave pública | RLS habilitada y permisos de tabla revocados a `anon` y `authenticated` | La clave administrativa elude RLS y debe permanecer fuera del cliente |
| Inyectar SQL mediante nombre, alias o lugar | Las RPC usan parámetros y sentencias SQL estáticas; la UI muestra texto mediante widgets | La auditoría corresponde al archivo de migración versionado |
| Guardar rangos o propuestas inválidos | Validación de minutos, duración y pertenencia en modelos y RPC | Las propuestas se confirman con su rango original, según RF-04 |
| Confirmaciones simultáneas o disponibilidad modificada al crear | Bloqueo del grupo en las RPC de escritura y bloqueo de la propuesta al confirmar | Falta una prueba de concurrencia contra PostgreSQL real |
| Robar el UUID del navegador o del dispositivo | El token queda fuera de logs y respuestas; su representación de depuración lo oculta | SharedPreferences y almacenamiento web guardan texto accesible al usuario local; un script del mismo origen podría leerlo. El UUID carece de caducidad y de revocación desde la app |
| Adivinar códigos o crear miembros y grupos masivamente | El código se genera con aleatoriedad de `pgcrypto` y el alias es único por grupo | El código actual tiene 32 bits; las RPC de alta públicas carecen de rate limiting |
| Leer secretos o salir de la raíz mediante MCP | El servidor de solo lectura del PR #8 resuelve rutas, comprueba pertenencia a la raíz y filtra nombres sensibles | El proceso conserva permisos del usuario; un nombre de archivo permitido puede contener información sensible |
| Instrucciones maliciosas en archivos leídos por el agente | El servidor MCP expone operaciones de lectura y la revisión humana examina cambios en PR | El contenido leído es entrada del agente y requiere evaluación como datos del repositorio |
| Incorporar una dependencia o cambio inseguro | Lockfile, análisis, pruebas y revisión cruzada; el hook de calidad del PR #9 está integrado | El hook local es configurable; la consulta de avisos refleja la fecha del informe |

## Validación de entradas

La migración `supabase/migrations/20261207220000_campusfree_schema.sql`
impone nombres de grupo de 1–80 caracteres y alias de 1–40 después de
recortar espacios. Crear o unirse exige un UUID v4 válido y un código
existente para la unión. Las claves foráneas vinculan bloques y propuestas
con participantes de su mismo grupo.

`BloqueHorario` y `HorarioUseCases` verifican inicio entre 0 y 1439, fin
entre 0 y 1440 y duración distinta de cero. Un fin anterior representa un
cruce de medianoche. `PropuestaEncuentro` exige un rango del mismo día de
al menos 30 minutos y un lugar recortado de hasta 60 puntos de código Unicode.
El lugar vacío se normaliza como `Por definir`.

Las RPC refuerzan los rangos con restricciones de tabla. Crear una propuesta
comprueba todos los horarios confirmados y el solapamiento contra los bloques
actuales bajo el bloqueo del grupo. El servidor deriva el creador desde la
sesión. Confirmar exige a otro integrante y conserva al primer confirmador.

Los formularios de grupos rechazan campos vacíos mediante sus casos de uso.
Los horarios usan selección de día y hora. El formulario de encuentros
incorporado con el PR #7 valida HH:mm antes de pasar por el dominio y la RPC. La
validación remota es necesaria para las peticiones de clientes modificados.

## Mínimo privilegio de base de datos y MCP

La migración habilita RLS en `groups`, `participants`, `time_blocks` y
`proposals`, sin políticas de acceso directo, y revoca los permisos de tabla
de `anon` y `authenticated`. La revisión estática confirmó 12 RPC con
`SECURITY DEFINER`, las 12 con `search_path` fijado, y 12 revocaciones de
ejecución a `PUBLIC`/roles de cliente seguidas de concesiones explícitas a
`anon` y `authenticated`. Las diez RPC posteriores de lectura/escritura
validan el hash de sesión y la pertenencia al grupo en sus cuerpos; las dos
RPC de creación/unión validan la sesión y establecen la membresía. La función
de hash queda en el esquema `private` con ejecución revocada al cliente.

Una función `SECURITY DEFINER` puede acceder con los privilegios de su
propietario. Por ello la comprobación de titularidad en cada RPC es parte
del control, junto con RLS y los GRANT. Antes de liberar se debe comparar
la instalación remota con la migración y comprobar permisos efectivos.

El servidor del [PR #8](https://github.com/enethdaniela/proyecto-final-campusfree/pull/8)
expone `list_project_entries` y `read_project_file`. La configuración
versionada es stdio y no incluye credenciales. La evidencia disponible muestra
la configuración activa y un resumen de `tools/list` y de una lectura de la
migración; no es una traza exportada directamente del cliente MCP. El filtro
limita la superficie de lectura a nivel de aplicación. Los permisos del
proceso son los del usuario que lo inicia. La evidencia primaria de ejecución
MCP queda pendiente si el equipo mantiene ese requisito.

## Secretos e historial

El escaneo de Gitleaks incluyó las referencias locales y remotas de ramas
registradas en `auditoria_historial.json`. La versión 8.30.1 se descargó de
su distribución oficial y el ZIP se comparó con su checksum publicado. El
informe versionado conserva regla, archivo, línea, commit y clasificación.
Los valores detectados y las rutas locales se excluyeron de la evidencia
pública.

La revisión de rutas de todos los objetos alcanzables encontró cero archivos
`.env`, llaves privadas o material de firma con los nombres y extensiones
examinados. Gitleaks produjo ocho hallazgos `generic-api-key`, contrastados
con los UUID constantes de las pruebas que usan repositorios de memoria.
Se mantienen registrados para permitir revisar la clasificación.

### Incidencia SEC-01

Un código de invitación de un grupo real se publicó en documentación del
commit `15089f7`. Se retiró de los archivos actuales en `7daf916` y se
eliminaron referencias de las publicaciones propias en GitHub. El valor
permanece en el historial previo.

El estado de invalidación está pendiente de confirmación por la persona
que administra Supabase. Cerrar la incidencia requiere cambiar o invalidar
la invitación en la base y comprobar que la anterior ya no permite unirse.
La evidencia del cierre debe omitir el código. Esta sesión carece de
permisos administrativos sobre la base real.

La configuración del cliente requiere `SUPABASE_URL` y una clave pública
`SUPABASE_ANON_KEY`. Su visibilidad en un build del navegador es inherente al
cliente. Las claves secretas, `service_role`, contraseñas de base y UUID
de sesión deben mantenerse fuera del código, las capturas y el historial.
La plantilla contiene valores vacíos y Git excluye los archivos locales.

## Dependencias y mantenimiento

| Dependencia directa | Restricción declarada | Versión resuelta | Licencia comprobada | Estado observado |
| --- | --- | --- | --- | --- |
| Flutter / flutter_test | `sdk: flutter`; Dart `^3.13.5` | SDK 3.47.7 con Dart 3.13.5 | BSD-3-Clause | Tag del SDK fijado en CI |
| flutter_lints | `^6.0.0` | 6.0.0 | BSD-3-Clause | Publicada, vigente; repositorio activo |
| shared_preferences | `^2.5.6` | 2.5.6 | BSD-3-Clause | Publicada, vigente; repositorio activo |
| supabase_flutter | `^2.18.3` | 2.18.3 | MIT | Publicada, vigente; repositorio activo; última 2.18.4 |
| uuid | `^4.6.0` | 4.6.0 | MIT | Publicada, vigente; repositorio activo |

El informe registra `pubspec.yaml`, su SHA-256, su contenido y las
restricciones de `environment`, `dependencies` y `dev_dependencies`. Cada
dependencia declarada se enlaza con su versión y fuente resueltas. Se restauró
el lockfile mediante `flutter pub get --enforce-lockfile`. El script rechaza
declaraciones con formato no soportado dentro de esos apartados.

Se verificó la existencia de las 79 versiones alojadas, incluyendo
dependencias transitivas y de desarrollo. Pub.dev marcó cero paquetes
discontinuados. Para las cuatro dependencias directas alojadas se verificó
el checksum del archivo publicado y se leyó su licencia. Se consultó el
estado de sus repositorios oficiales, que estaban activos y sin archivar.

OSV devolvió cero avisos aplicables a esas versiones exactas. Los cuatro
paquetes del SDK se registran por separado, pues su versión interna 0.0.0
carece de significado como paquete publicado en Pub. La ausencia de avisos
en la base consultada tiene alcance temporal y depende de su cobertura.

## Reproducción y comprobaciones

Con el lockfile del commit auditado, ejecuta los siguientes comandos.

```sh
flutter pub get --enforce-lockfile
python tools/audit_dependencies.py --base-ref main
flutter analyze --no-pub --fatal-infos --fatal-warnings
flutter test --no-pub
```

El script consulta pub.dev y OSV con nombres y versiones públicos y escribe
`evidencias/auditoria_dependencias.json`. El estado de mantenimiento de los
repositorios oficiales también se contrastó mediante la API pública de GitHub
y se conserva en el informe de esta ejecución. La referencia base y el
commit del checkout se registran por separado. La información del SDK y
el mantenimiento de repositorios se complementaron con la instalación
local y la API de GitHub, respectivamente.

Para repetir el escaneo del historial, instala la versión oficial
Gitleaks 8.30.1, verifica el checksum del artefacto para tu plataforma y ejecuta
el siguiente comando desde el clon actualizado.

```sh
git fetch origin
gitleaks git --log-opts="--branches --remotes" --redact=100 --no-banner --no-color .
```

En el cierre del paso 5.2 se ejecutaron el análisis estricto solicitado y
`flutter test --no-pub`: el análisis no informó problemas y pasaron las 66
pruebas locales. Las pruebas de dominio incluyen rechazo de datos de
integrantes de otro grupo; no son una comprobación de autorización contra
PostgreSQL desplegado. La revisión estática de la migración confirmó cuatro
tablas con RLS, permisos directos revocados, 12 RPC con `SECURITY DEFINER`,
`search_path` fijado y permisos de ejecución explícitos. Las claves
foráneas compuestas y los filtros por `grupo_id` restringen las relaciones y
consultas al mismo grupo. Ninguna de estas comprobaciones sustituye la
verificación de los permisos efectivos del proyecto Supabase.

El análisis y las pruebas locales se ejecutaron con Flutter 3.47.1 y Dart
3.13.1 mediante `--no-pub`; el SDK Dart local es inferior a la restricción
`^3.13.5`. El auditor de dependencias se ejecutó con Dart 3.13.5 compatible,
sin cambiar los manifiestos ni el SDK del proyecto. CI mantiene Flutter 3.47.7.

El código de salida 1 indica coincidencias. Las ocho del corte se clasificaron
como UUID ficticios de pruebas; la evidencia pública omite sus valores.

## Estado de los puntos de cierre al 8 de diciembre de 2026

- **SEC-01 — pendiente, bloqueada por acceso administrativo.** La referencia
  al código de invitación se retiró del contenido actual y de publicaciones
  propias; su valor no se reproduce aquí ni en los informes. La persona
  administradora de Supabase debe invalidarlo y comprobar que el anterior
  ya no permite unirse.
- **Tablas, RLS, RPC y aislamiento entre grupos — verificación estática
  cerrada; verificación de despliegue pendiente.** Se revisaron las cuatro
  tablas, los permisos directos, las doce RPC y sus comprobaciones de
  membresía/grupo en la migración actual. Hay pruebas locales del rechazo de
  datos de otro grupo en el dominio. No se verificaron los permisos efectivos
  ni la denegación de RPC cruzadas en la base desplegada.
- **Supabase real — pendiente por instrucción expresa del usuario.** No se
  ejecutaron consultas ni pruebas de lectura/escritura contra el proyecto
  real. La verificación remota queda bloqueada hasta autorización expresa.
- **Evidencia MCP del PR #8 — parcialmente documentada, requisito primario
  pendiente.** Las imágenes versionadas muestran configuración/ejecución y un
  resumen de llamada; no equivalen a una exportación primaria del cliente.
- **Integración de PR #7, #8, #9 y #10 — cerrada.** Los cuatro merges están
  incluidos en el commit base auditado `6f08363`.

## Fuentes

- [Modelo de RLS y claves administrativas en Supabase](https://supabase.com/docs/guides/database/postgres/row-level-security)
- [Privilegios y search_path de funciones PostgreSQL](https://supabase.com/docs/guides/database/functions)
- [Gitleaks y escaneo del historial](https://github.com/gitleaks/gitleaks)
- [API de consulta por versión de OSV](https://google.github.io/osv.dev/post-v1-querybatch/)
- [Flutter 3.47.7](https://github.com/flutter/flutter/releases/tag/3.47.7)
