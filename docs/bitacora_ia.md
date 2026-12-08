# Bitácora de uso de IA

Registrar de forma transparente el uso de herramientas de IA en el proyecto,
siguiendo las políticas académicas aplicables.

| Fecha | Herramienta/modelo | Propósito | Aporte utilizado | Revisión humana |
| --- | --- | --- | --- | --- |
| 2026-12-07 | Agente de IA (Copilot) | Revisar el diseño de persistencia del MVP de `CampusFree` | Se detectó una inconsistencia entre los flujos para compartir grupos entre dispositivos y la posibilidad de almacenamiento solo local. El agente había dejado abierta la persistencia local sin resolver la sincronización. La revisión humana pidió cambiar el enfoque a persistencia en la nube con plan gratuito y alinear `docs/propuesta.md` y `spec/spec.md`. | Revisión humana aplicada: se corrigió el enfoque de persistencia y se validó la coherencia entre ambos documentos. |
| 2026-12-07 | Agente de IA (Copilot) | Completar criterios de aceptación y escenarios BDD | El agente introdujo detalles como nombre de grupo, unicidad de alias y tratamiento de bloques solapados o contiguos, pero no los dejó uniformes con la propuesta y omitió escenarios para cruce de medianoche, duración inválida de propuestas y bloques solapados/contiguos. La revisión humana pidió unificar las reglas y añadir los escenarios faltantes. | Revisión humana aplicada: se verificó la coherencia entre `docs/propuesta.md` y `spec/spec.md` y se solicitaron las ampliaciones necesarias. |
| 2026-12-07 | Agente de IA (Copilot) | Verificar el escenario BDD de cruce de medianoche | El agente ajustó el tratamiento interno del bloque, pero no incluyó de forma explícita la comprobación observable de los huecos libres calculados resultantes. La revisión humana pidió incorporar esa comprobación al escenario. | Revisión humana aplicada: se amplió el escenario para validar los huecos libres resultantes. |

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
