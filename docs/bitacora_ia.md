# Bitácora de uso de IA

Registrar de forma transparente el uso de herramientas de IA en el proyecto,
siguiendo las políticas académicas aplicables.

| Fecha | Herramienta/modelo | Propósito | Aporte utilizado | Revisión humana |
| --- | --- | --- | --- | --- |
| 2026-12-07 | Agente de IA (Copilot) | Revisar el diseño de persistencia del MVP de `CampusFree` | Se detectó una inconsistencia entre los flujos para compartir grupos entre dispositivos y la posibilidad de almacenamiento solo local. El agente había dejado abierta la persistencia local sin resolver la sincronización. La revisión humana pidió cambiar el enfoque a persistencia en la nube con plan gratuito y alinear `docs/propuesta.md` y `spec/spec.md`. | Revisión humana aplicada: se corrigió el enfoque de persistencia y se validó la coherencia entre ambos documentos. |
| 2026-12-07 | Agente de IA (Copilot) | Completar criterios de aceptación y escenarios BDD | El agente introdujo detalles como nombre de grupo, unicidad de alias y tratamiento de bloques solapados o contiguos, pero no los dejó uniformes con la propuesta y omitió escenarios para cruce de medianoche, duración inválida de propuestas y bloques solapados/contiguos. La revisión humana pidió unificar las reglas y añadir los escenarios faltantes. | Revisión humana aplicada: se verificó la coherencia entre `docs/propuesta.md` y `spec/spec.md` y se solicitaron las ampliaciones necesarias. |
| 2026-12-07 | Agente de IA (Copilot) | Verificar el escenario BDD de cruce de medianoche | El agente ajustó el tratamiento interno del bloque, pero no incluyó de forma explícita la comprobación observable de los huecos libres calculados resultantes. La revisión humana pidió incorporar esa comprobación al escenario. | Revisión humana aplicada: se amplió el escenario para validar los huecos libres resultantes. |
| 2026-12-07 | Agente de IA (Copilot) | Redactar el borrador inicial de la arquitectura del MVP | El agente incluyó eliminar bloques horarios dentro del alcance arquitectónico, aunque `docs/propuesta.md` y `spec/spec.md` solo contemplan agregar y editar bloques. La revisión humana detectó el flujo fuera del MVP y pidió retirarlo para mantener el alcance acotado. | Revisión humana aplicada: se excluyó la eliminación de bloques horarios del alcance arquitectónico del MVP. |
| 2026-12-07 | Agente de IA (Copilot) | Alinear el modelo y la autorización de la arquitectura con `spec/spec.md` y la revisión del PR #2 | Se actualizaron los campos conceptuales de `Propuesta`, la normalización y validación de `lugar`, la identificación inicial por UUID local y el flujo previo a persistir en Supabase. | Revisión humana aplicada: se verificó que los cambios documentales se limitaron a arquitectura y trazabilidad. |
| 2026-12-07 | Agente de IA (Copilot) | Cerrar la observación de seguridad del PR #2 sobre autorizaciones remotas | Se eligió explícitamente un UUID de token de sesión local asociado al alias y se documentó que Supabase debe reforzar la titularidad mediante RLS/políticas o RPC en Postgres. | Revisión humana aplicada: se confirmó que el mecanismo y los controles remotos quedaron definidos sin datos personales reales ni secretos versionados. |
| 2026-12-07 | Agente de IA (Copilot) | Cerrar la decisión de protección remota del PR #2 | Se concretó el uso de funciones RPC en PostgreSQL/Supabase y se especificó el almacenamiento local del UUID, su envío limitado a ediciones propias y la comparación contra el registro/hash sin exponerlo. | Revisión humana aplicada: se verificó que no quedan alternativas remotas ambiguas ni exposición del token en documentación o persistencia. |
| 2026-12-07 | Agente de IA (Copilot) | Cerrar completamente el control de acceso remoto del PR #2 | Se eliminaron referencias abiertas a acuerdos futuros y se confirmó RLS sin políticas de escritura directa en `time_blocks` y `participants`, con acceso exclusivo mediante RPC validada por el hash del token. | Revisión humana aplicada: se verificó que las tablas y funciones de escritura quedaron explícitamente definidas. |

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
