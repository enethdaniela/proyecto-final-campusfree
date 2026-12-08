# Bitácora de uso de IA

Registrar de forma transparente el uso de herramientas de IA en el proyecto,
siguiendo las políticas académicas aplicables.

| Fecha | Herramienta/modelo | Propósito | Aporte utilizado | Revisión humana |
| --- | --- | --- | --- | --- |
| 2026-12-07 | Agente de IA (Copilot) | Revisar el diseño de persistencia del MVP de `CampusFree` | Se detectó una inconsistencia entre los flujos para compartir grupos entre dispositivos y la posibilidad de almacenamiento solo local. El agente había dejado abierta la persistencia local sin resolver la sincronización. La revisión humana pidió cambiar el enfoque a persistencia en la nube con plan gratuito y alinear `docs/propuesta.md` y `spec/spec.md`. | Revisión humana aplicada: se corrigió el enfoque de persistencia y se validó la coherencia entre ambos documentos. |
| 2026-12-07 | Agente de IA (Copilot) | Completar criterios de aceptación y escenarios BDD | El agente introdujo detalles como nombre de grupo, unicidad de alias y tratamiento de bloques solapados o contiguos, pero no los dejó uniformes con la propuesta y omitió escenarios para cruce de medianoche, duración inválida de propuestas y bloques solapados/contiguos. La revisión humana pidió unificar las reglas y añadir los escenarios faltantes. | Revisión humana aplicada: se verificó la coherencia entre `docs/propuesta.md` y `spec/spec.md` y se solicitaron las ampliaciones necesarias. |
| 2026-12-07 | Agente de IA (Copilot) | Verificar el escenario BDD de cruce de medianoche | El agente ajustó el tratamiento interno del bloque, pero no incluyó de forma explícita la comprobación observable de los huecos libres calculados resultantes. La revisión humana pidió incorporar esa comprobación al escenario. | Revisión humana aplicada: se amplió el escenario para validar los huecos libres resultantes. |
| 2026-12-07 | Agente de IA (Copilot) | Redactar el borrador inicial de la arquitectura del MVP | El agente incluyó eliminar bloques horarios dentro del alcance arquitectónico, aunque `docs/propuesta.md` y `spec/spec.md` solo contemplan agregar y editar bloques. La revisión humana detectó el flujo fuera del MVP y pidió retirarlo para mantener el alcance acotado. | Revisión humana aplicada: se excluyó la eliminación de bloques horarios del alcance arquitectónico del MVP. |
| 2026-12-07 | Agente de IA (Codex) y Gemini | Implementar migración SQL de Supabase, persistencia local de sesión, repositorio RPC, ViewModels y pantallas de grupos y horarios (Paso 2.2) | Generó el esquema de 4 tablas con RLS y 12 RPC (`20261207220000_campusfree_schema.sql`), el almacén local con `SharedPreferencesAsync`, `SupabaseRepositorioCampus`, `GrupoViewModel`, `HorarioViewModel`, pantallas base y pruebas unitarias. | Revisión humana aplicada: se auditó el código antes del commit, se verificó que `.env` permaneciera fuera de Git y `.env.example` vacío, y se probó el flujo real en Chrome con `--dart-define-from-file=.env`. |
| 2026-12-07 | Agente de IA (Codex) | Corregir acoplamiento de capas en UI y pérdida de estado en `GrupoViewModel` detectados en auditoría | En la primera versión, `grupos_screen.dart` y `detalle_grupo_screen.dart` recibían `HorarioUseCases` o instanciaban `HorarioViewModel` directamente, y `GrupoViewModel` limpiaba los datos previos antes de completar una recarga remota. | Revisión humana aplicada: se exigió que las pantallas dependan solo de `ViewModel` y que `GrupoViewModel` conserve el estado anterior si falla una recarga, verificándolo con pruebas unitarias. |
| 2026-12-07 | Gemini | Resolver errores de ejecución en Supabase (`pgcrypto` y firmas RPC en *schema cache*) durante prueba en vivo | Al probar en Chrome con Supabase aparecieron `function gen_random_bytes(integer) does not exist` (por falta del esquema `extensions` en el `search_path`) y un desfase en el nombre del parámetro `p_participante_id` frente a funciones previas en caché. | Revisión humana aplicada: se incluyó `extensions` en el `search_path` de la migración, se limpiaron las definiciones previas en Supabase y se sincronizó la base de datos remota con `20261207220000_campusfree_schema.sql`. |
| 2026-12-07 | Agente de IA (Copilot) | Alinear el modelo y la autorización de la arquitectura con `spec/spec.md` y la revisión del PR #2 | Se actualizaron los campos conceptuales de `Propuesta`, la normalización y validación de `lugar`, la identificación inicial por UUID local y el flujo previo a persistir en Supabase. | Revisión humana aplicada: se verificó que los cambios documentales se limitaron a arquitectura y trazabilidad. |
| 2026-12-07 | Agente de IA (Copilot) | Cerrar la observación de seguridad del PR #2 sobre autorizaciones remotas | Se eligió explícitamente un UUID de token de sesión local asociado al alias y se documentó que Supabase debe reforzar la titularidad mediante RLS/políticas o RPC en Postgres. | Revisión humana aplicada: se confirmó que el mecanismo y los controles remotos quedaron definidos sin datos personales reales ni secretos versionados. |
| 2026-12-07 | Agente de IA (Copilot) | Cerrar la decisión de protección remota del PR #2 | Se concretó el uso de funciones RPC en PostgreSQL/Supabase y se especificó el almacenamiento local del UUID, su envío limitado a ediciones propias y la comparación contra el registro/hash sin exponerlo. | Revisión humana aplicada: se verificó que no quedan alternativas remotas ambiguas ni exposición del token en documentación o persistencia. |
| 2026-12-07 | Agente de IA (Copilot) | Cerrar completamente el control de acceso remoto del PR #2 | Se eliminaron referencias abiertas a acuerdos futuros y se confirmó RLS sin políticas de escritura directa en `time_blocks` y `participants`, con acceso exclusivo mediante RPC validada por el hash del token. | Revisión humana aplicada: se verificó que las tablas y funciones de escritura quedaron explícitamente definidas. |
| 2026-12-08 | Agente de IA (Codex) y Gemini | Completar y validar el flujo de huecos compartidos y propuestas (Paso 3.2) | Se implementaron `HuecosViewModel` y la pantalla de huecos compartidos, conectada desde Detalle de grupo mediante `HuecosUseCases`, con pruebas de ViewModel y un recorrido de widget. También se probó en Chrome contra Supabase real con dos membresías: carga de horarios, cálculo de huecos comunes de al menos 30 minutos, creación de propuesta y confirmación por alguien distinto del creador. | Revisión humana aplicada: se verificaron el aislamiento de estado entre grupos y la separación de capas. `flutter test --no-pub --coverage` pasó con 59 pruebas (70,27 % de cobertura); `dart format --output=none --set-exit-if-changed .` y `flutter analyze --no-pub` pasaron. El flujo y la persistencia se comprobaron en Chrome y en el *Table Editor* de Supabase. |
| 2026-12-08 | Agentes de IA (Codex, Gemini y Copilot) | Configurar y documentar el MCP local de solo lectura y consolidar hallazgos técnicos (Paso 4.1) | Se configuró un servidor MCP local `stdio` sin credenciales, limitado a listar entradas y leer fragmentos dentro del workspace. La revisión técnica consolidó y corrigió hallazgos de pasos anteriores: `pgcrypto` sin `extensions` en `search_path`, firmas RPC desincronizadas con el *schema cache*, pantallas acopladas a casos de uso o construcción de ViewModels, pérdida de estado al fallar una recarga y validaciones inconsistentes de rangos, duración y `lugar`. | Verificación humana aplicada: se sincronizaron las funciones RPC con la migración, se corrigieron los límites entre capas y la preservación de estado, y se alinearon las validaciones con RF-03/RF-04. El MCP respondió a `tools/list` con `list_project_entries` y `read_project_file`, y leyó el fragmento inicial de la migración SQL. Se comprobaron las capturas `evidencias/mcp_config.png` y `evidencias/mcp_uso.png`; no se incluyeron rutas locales sensibles ni secretos. |
| 2026-12-08 | Agente de IA (Codex) | Auditar y revisar humanamente el PR #9 (Paso 4.2): fallback `python3`/`python` y consolidación de bitácora | Se incorporó la selección de `python3` o `python` con comprobación de Python 3, junto con los registros del PR #8 y la consolidación de los pasos 3.2, 4.1 y 4.2. | Revisión humana aplicada: se comprobó la selección del intérprete, el error cuando no hay uno válido y la propagación de fallos; el hook se volvió a ejecutar sobre el índice consolidado. |
| 2026-12-08 | Agente de IA (Codex) | Auditar y revisar humanamente el PR #10 (Paso 5.1): trazabilidad de `pubspec.yaml` y referencias de auditoría | Se añadió al análisis la trazabilidad del hash, contenido y restricciones de `pubspec.yaml`, su correspondencia con versiones resueltas y la distinción entre referencia base y checkout auditado; se actualizaron referencias en `auditoria_historial.json` y se reconcilió la bitácora con los registros previos. | Revisión humana aplicada: se verificaron las referencias actualizadas del PR #8 y PR #9, y que la reconciliación conservara los registros de los pasos 3.2, 4.1 y 4.2. |
| 2026-12-08 | Agente de IA (Codex) | Ejecutar y cerrar documentalmente el Paso 5.2 | Se realizó la verificación estática de RLS y RPC, se ejecutaron 66 pruebas locales, se regeneraron las evidencias JSON de auditoría y se actualizó `docs/seguridad.md`. | Revisión humana aplicada: se verificó el cierre documental sin presentar como comprobados permisos desplegados ni acceso cruzado en Supabase; esas pruebas remotas quedaron pendientes. |

No incluir en esta bitácora credenciales, datos personales ni información
confidencial.

## Paso 1.2 · Persona B

El 7 de diciembre de 2026 se usó Codex para contrastar los PR #1 y #2 con
el plan de relevos. La comparación de ramas confirmó que la integración
conserva la especificación de encuentros del #1 y el modelo del #2. La
revisión detectó diferencias sobre la eliminación de bloques, la duración
mínima y el uso del token de membresía. Codex preparó las convenciones de
Dart, la plantilla de entorno y el check de configuración. En su
[revisión del PR #3](https://github.com/enethdaniela/proyecto-final-campusfree/pull/3#pullrequestreview-6232921532),
Daniela detectó que el check admitía variables adicionales y que faltaba
documentar cómo se autorizan las escrituras. A petición suya, Codex ajustó
la guía, la plantilla y el check, e incluyó `android/local.properties`
entre los archivos locales que Git debe ignorar.

## Paso 2.1 · Persona B

Codex generó el esqueleto Flutter web y los modelos a partir de RF-01 a RF-04.
Se eligió web como artefacto y se fijó Flutter 3.47.7 para reproducir el SDK local
en CI. El contrato usa UUID v4 para la sesión local y minutos de reloj para
horarios semanales. Se concretó la confirmación atómica de propuestas en
`docs/api.md`, preservando al primer confirmador.

La verificación incluye los límites de 30 minutos, los bloques que cruzan
medianoche, la titularidad de los horarios, la normalización del lugar y
la prueba de arranque. La revisión cruzada corresponde a Persona A en el PR.

Durante la verificación, el analizador detectó que la pantalla inicial usaba
un constructor sin soporte de `const` dentro de un árbol constante. Se
corrigió con un widget de tamaño fijo compatible. El análisis estricto y
las 12 pruebas pasaron después del ajuste.

## Paso 2.2 · Integración con Supabase y horarios

El 7 de diciembre de 2026 se usó Copilot para implementar la persistencia
local y remota, las doce RPC protegidas por RLS, los casos de uso, los
ViewModels y las pantallas iniciales de grupos y horarios. Se conservaron los
UUID de sesión únicamente en preferencias locales y se añadieron pruebas con
un repositorio en memoria. Las dependencias y sus licencias se contrastaron
con pub.dev y la documentación de sus mantenedores. `dart format`,
`flutter analyze`, `flutter test` (21 pruebas) y `flutter build web`
finalizaron correctamente con Flutter 3.47.1/Dart 3.13.1, el SDK disponible
en el entorno; para validar aquí se relajó temporalmente el mínimo de SDK
durante la resolución de paquetes y se restauraron el manifiesto y el lockfile
al requisito 3.13.5. La migración debe aplicarse al proyecto Supabase antes de
usar la sincronización remota.

## Ajuste de auditoría · Límites entre capas y recarga del grupo

El 7 de diciembre de 2026 se corrigió la composición de navegación para que
las pantallas de grupos y detalle reciban ViewModels ya construidos desde la
raíz de la aplicación, sin importar casos de uso ni instanciar ViewModels.
`GrupoViewModel` ahora conserva el grupo y los integrantes previos hasta que
una recarga completa termine correctamente. Se añadieron pruebas de regresión
para una recarga parcial fallida y una comprobación arquitectónica que inspecciona
las pantallas para evitar dependencias directas de casos de uso o construcción
de ViewModels.

## Ajustes de revisión · Sesiones y estado por grupo

El 7 de diciembre de 2026 se corrigió el reingreso local: una unión con el
mismo código y alias reutiliza la membresía y su UUID ya guardados, sin emitir
otra RPC ni generar una credencial nueva. El almacenamiento ahora distingue
cada membresía mediante grupo e integrante, conserva registros del formato
anterior y rechaza sustituir el UUID de una membresía existente. La consulta
de sesión exige ambos identificadores.

Los detalles de grupo se mantienen separados por `grupoId`, con protección
contra respuestas antiguas y preservación de datos al fallar una recarga del
mismo grupo. Cada ruta de detalle crea un ViewModel de horario asociado a su
integrante, y la carga del horario valida conjuntamente `grupoId` y
`usuarioId`. Se añadieron pruebas de almacenamiento local, reingreso,
membresías distintas en el mismo grupo, aislamiento entre grupos y navegación
entre pantallas.

## Paso 3.1 · Persona B

El 8 de diciembre de 2026 se integró el PR #5 tras comprobar la corrección
de sesiones y navegación. El usuario indicó continuar dejando pendiente
la prueba contra la base de datos real.

Codex implementó el motor de huecos semanales y los casos de uso de crear y
confirmar encuentros a partir de RF-03 y RF-04. Se reutilizaron las reglas
de rango y lugar de `PropuestaEncuentro` y el contrato remoto existente.
La verificación cubre semanas libres y ocupadas, solapamientos, contigüidad,
medianoche, domingo a lunes, horarios incompletos y el límite de 30 minutos.
Una referencia minuto a minuto contrasta el cálculo en horarios variados.
El repositorio de memoria se alineó con el contrato remoto que conserva al
primer confirmador en reintentos. La revisión cruzada corresponde a Persona A.

## Ajustes de revisión del paso 3.1

El 8 de diciembre de 2026, Persona A detectó que la documentación del agente
incluía un código de invitación de un grupo real. Se retiró el valor de la
documentación y se registró que su invalidación en Supabase requiere acceso
administrativo a la base de datos del proyecto.

Se explicitó en la especificación y en el contrato que la disponibilidad se
valida al crear una propuesta. La confirmación registra la aceptación del
rango propuesto, incluso cuando un horario cambió después de crearla.

## Paso 3.2 · Pantalla y pruebas de encuentros

El 8 de diciembre de 2026 se inspeccionaron `CalculadoraHuecosCompartidos`,
`HuecosUseCases`, `PropuestaEncuentro`, `RepositorioCampus` y sus conexiones
con los ViewModels de grupo y horario. Copilot reutilizó esos contratos para
añadir `HuecosViewModel` y la pantalla de huecos compartidos y encuentros,
conectada desde Detalle de grupo. La UI presenta huecos de al menos 30
minutos, permite seleccionar un tramo y un lugar/tema, lista propuestas y
ofrece confirmar a un integrante distinto del creador.

Se añadieron una prueba de ViewModel y un recorrido de widget que crea un
grupo, confirma los horarios de dos integrantes, propone un encuentro y lo
confirma desde el segundo alias. `flutter test --no-pub --coverage` pasó con
59 pruebas y 70,27 % de cobertura de líneas (813/1157);
`dart format --output=none --set-exit-if-changed .` y `flutter analyze
--no-pub` también pasaron. La revisión humana auditó el aislamiento de estado
entre grupos y la separación de capas. Además, se verificó manualmente el
flujo contra Supabase real en Chrome y en el *Table Editor* con dos membresías.
Quedan pendientes los checks de CI del PR.

## Paso 4.2 · Persona B

El 8 de diciembre de 2026 se eligieron hooks de calidad para el bloque
avanzado y pruebas generativas para la investigación. Codex implementó la
verificación del índice en una copia temporal y cuatro propiedades del motor.
Se verificaron 100 semillas por propiedad y se registró un experimento que
introduce un defecto deliberado en el cruce semanal y comprueba su detección.
El código del motor se restauró después del ensayo.

Las fuentes, límites y resultados se documentan en `docs/investigacion.md`.
La ejecución y activación del hook se documentan en `docs/hooks.md`.
La evidencia versionada registra su ejecución correcta y el rechazo de
un intento de commit con una prueba fallida.

El hook pasó sobre el índice válido. En una copia temporal, una prueba
fallida deliberada detuvo el intento de commit y se verificó que HEAD seguía
sin crearse. Se guardaron las dos salidas en `evidencias/hooks_verificacion.txt`.

## Ajustes de revisión del paso 4.2

El 8 de diciembre de 2026 se incorporó `main` con el paso 3.2 y se
consolidó la bitácora con los registros del PR #8 en `d16cf87`, conservando
los pasos 3.2, 4.1 y 4.2. La integración del servidor MCP sigue pendiente de
la evidencia de ejecución solicitada en su revisión: las PNG actuales
son resúmenes de texto. Esa observación no queda cerrada por consolidar
la bitácora.

A petición de Persona A se añadió selección de `python3` o `python` con
comprobación de Python 3. Se verifican la selección de intérprete, el error
cuando falta uno válido y la propagación de fallos, además de repetir el
hook sobre el índice consolidado.

## Paso 5.1 · Persona B

El 8 de diciembre de 2026, Codex auditó las dependencias resueltas, las
referencias de Git disponibles y los controles de la migración, repositorios
y dominio. Se contrastaron 79 versiones alojadas con pub.dev y OSV y se
verificaron las licencias y el mantenimiento de las dependencias directas.
Gitleaks 8.30.1 examinó 33 commits con redacción de valores; sus ocho
coincidencias se comprobaron como UUID ficticios de pruebas.

La revisión manual conservó SEC-01 por la publicación anterior de una
invitación real, con invalidación pendiente de confirmar en Supabase.
El modelo de amenazas, las comprobaciones y los límites de la revisión
se documentan en `docs/seguridad.md` y en los dos informes de `evidencias/`.
La base auditada es main en `990c3ff` y los PR #7, #8 y #9 se registran
como candidatos pendientes de integración.

## Ajustes de revisión del paso 5.1

El 8 de diciembre de 2026 se actualizó la base a `main` en `528d05f` y se
reconcilió la bitácora con los registros de los pasos 3.2, 4.1 y 4.2. A petición
de Persona A, el auditor incorpora el hash, contenido y restricciones de
`pubspec.yaml`, además de su correspondencia con las versiones resueltas y
la distinción entre referencia base y checkout auditado.

Se repitieron las consultas de las 79 versiones alojadas a pub.dev y OSV,
con cero paquetes con avisos aplicables. Gitleaks 8.30.1, verificado contra
su checksum oficial, recorrió 43 commits alcanzables. Conserva ocho
coincidencias de UUID ficticios de pruebas y cero rutas sensibles entre las
examinadas. Se actualizaron los candidatos del PR #8 a `d16cf87` y del PR #9
a `cedfc25`. SEC-01 conserva su invalidación pendiente de confirmación.

Tras detectar un conflicto entre las bitácoras de los PR #9 y #10 en una
simulación de integración, se incorporó el PR #9 en la rama de seguridad
conservando todos los registros. El hook verificó formato, análisis estricto
y 66 pruebas del checkout consolidado. Se regeneraron ambos informes sobre
ese checkout. La prueba contra Supabase real sigue pendiente en esta revisión.

## Paso 5.2 · Persona A

El 8 de diciembre de 2026 se cerró la revisión documental sobre `main` en
`6f08363e554165c14cd76ba29dbb20a7754fbe70`, que integra los PR #7, #8, #9 y
#10. La rama de trabajo partió de ese commit. Se regeneraron las auditorías de
dependencias y de historial: 79 versiones alojadas, cero avisos OSV y ocho
coincidencias de Gitleaks 8.30.1 verificadas como UUID ficticios de pruebas.
Los informes no incluyen sus valores, códigos de invitación ni rutas locales.

La revisión estática confirmó RLS y revocación de acceso directo en las cuatro
tablas, así como las 12 RPC con `SECURITY DEFINER`, `search_path` fijado,
validación de sesión/grupo y permisos de ejecución explícitos. El análisis
estricto y las 66 pruebas locales pasaron. Por instrucción del usuario no se
hicieron llamadas ni pruebas contra Supabase real; quedan pendientes la
validación de permisos desplegados y de acceso cruzado remoto. SEC-01 sigue
pendiente de invalidación administrativa. La evidencia MCP del PR #8 conserva
configuración y resumen, pero falta la traza primaria si el equipo mantiene
ese requisito.

Verificación humana documentada: el usuario confirmó que las pruebas contra
Supabase real deben seguir pendientes. El cierre documental no presenta como
verificados los permisos de producción ni la invalidación de SEC-01.
