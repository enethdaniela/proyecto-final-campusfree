# Seguridad y auditoría del paso 5.1

## Alcance y resultado

Auditoría realizada el 8 de diciembre de 2026 sobre `main` en
`528d05f9fa41fb99412e07c767111de0dd57700c`, que incorpora el PR #7,
y el historial alcanzable de las referencias disponibles tras actualizar
GitHub. El checkout de auditoría es
`bdb5a471950782823d7a2ec9acf65a5a1a8ceac0`. Los controles del PR #8
(`d16cf87`) y del PR #9 (`cedfc25`) siguen identificados como candidatos
pendientes de integración en `main`. La rama de seguridad incorpora el
PR #9 para resolver su dependencia de bitácora. El corte precede al commit que publica los
informes regenerados y queda registrado con sus referencias exactas.

Se consultaron las 79 dependencias alojadas resueltas por `pubspec.lock`.
OSV devolvió cero paquetes con avisos aplicables. Se examinaron 43 commits con
Gitleaks 8.30.1 y una revisión de rutas sensibles. Sus ocho coincidencias
corresponden a UUID ficticios de pruebas. La revisión manual conserva una
incidencia de invitación expuesta previamente, cuya invalidación sigue sin
verificarse.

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
| Leer secretos o salir de la raíz mediante MCP | El candidato del PR #8 resuelve rutas, comprueba pertenencia a la raíz y filtra nombres sensibles | El proceso conserva permisos del usuario; un nombre de archivo permitido puede contener información sensible |
| Instrucciones maliciosas en archivos leídos por el agente | El servidor MCP expone operaciones de lectura y la revisión humana examina cambios en PR | El contenido leído es entrada del agente y requiere evaluación como datos del repositorio |
| Incorporar una dependencia o cambio inseguro | Lockfile, análisis, pruebas y revisión cruzada; hook de calidad candidato en PR #9 | El hook local es configurable; la consulta de avisos refleja la fecha del informe |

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
`proposals`, y revoca el acceso directo de `anon` y `authenticated`.
Las doce RPC usan `SECURITY DEFINER`, tienen `search_path` fijado y
comprueban la sesión dentro de su cuerpo. Su ejecución se revoca de
`PUBLIC` y se concede a los roles de cliente previstos. La función de
hash queda en el esquema `private` con ejecución revocada al cliente.

Una función `SECURITY DEFINER` puede acceder con los privilegios de su
propietario. Por ello la comprobación de titularidad en cada RPC es parte
del control, junto con RLS y los GRANT. Antes de liberar se debe comparar
la instalación remota con la migración y comprobar permisos efectivos.

El servidor del [PR #8](https://github.com/enethdaniela/proyecto-final-campusfree/pull/8)
expone `list_project_entries` y `read_project_file`. Las comprobaciones del
revisor por stdio validaron lectura de migración y rechazo de rutas externas,
`.env` y archivos ficticios de llaves. El filtro limita la superficie de
lectura a nivel de aplicación. Los permisos del proceso son los del usuario
que lo inicia. Se debe revisar el contenido expuesto y la configuración MCP.

## Secretos e historial

El escaneo incluyó todas las referencias registradas en
`auditoria_historial.json`. Gitleaks se descargó de su distribución
oficial y el ZIP se comparó con su checksum publicado. El informe versionado
conserva regla, archivo, línea, commit y clasificación. Los valores detectados
se excluyeron de la evidencia pública.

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
python tools/audit_dependencies.py --base-ref origin/main
flutter analyze --fatal-infos --fatal-warnings
flutter test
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
gitleaks git --log-opts="--all" --redact=100 --no-banner --no-color .
```

El hook del checkout consolidado comprobó el formato, el análisis estricto
y las 66 pruebas, incluidas las cuatro propiedades incorporadas del PR #9.
Todas las comprobaciones pasaron localmente.

El código de salida 1 indica coincidencias que requieren clasificación.
La evidencia pública de esta auditoría excluye valores y fragmentos detectados.

## Verificaciones pendientes para el cierre

- Confirmar la invalidación de SEC-01 en Supabase.
- Verificar en la instalación real los permisos de tablas y RPC y el rechazo
  de acceso cruzado entre integrantes y grupos.
- Revisar los cambios finales de los PR #8 y #9 al integrarlos, y actualizar
  el alcance si difieren de los commits candidatos registrados.
- Completar la evidencia de ejecución MCP solicitada en el PR #8; su conflicto
  previo de bitácora ya se resolvió en `d16cf87`.
- Mantener la prueba contra Supabase real pendiente según la indicación del usuario.

## Fuentes

- [Modelo de RLS y claves administrativas en Supabase](https://supabase.com/docs/guides/database/postgres/row-level-security)
- [Privilegios y search_path de funciones PostgreSQL](https://supabase.com/docs/guides/database/functions)
- [Gitleaks y escaneo del historial](https://github.com/gitleaks/gitleaks)
- [API de consulta por versión de OSV](https://google.github.io/osv.dev/post-v1-querybatch/)
- [Flutter 3.47.7](https://github.com/flutter/flutter/releases/tag/3.47.7)
