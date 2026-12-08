# Arquitectura propuesta de CampusFree

## Estado

Borrador inicial para revisión del equipo. Describe la estructura objetivo y
las decisiones necesarias para el MVP; no supone la creación de código de
aplicación ni implementa servicios.

Este documento toma como base la
[propuesta del proyecto](propuesta.md) y la
[especificación del MVP](../spec/spec.md).

## Alcance tecnológico

Como propuesta inicial, CampusFree sería una aplicación multiplataforma
desarrollada con **Flutter y Dart**. Para la persistencia remota compartida
entre dispositivos se propone **Supabase**, dentro de su plan gratuito, sin
requerir pagos ni servicios adicionales para completar los flujos del MVP.
Esta elección sigue siendo un borrador sujeto a validación con el equipo y
con los límites vigentes del proyecto.

Los datos persistidos serán grupos, membresías identificadas por alias,
bloques ocupados, estados de confirmación y propuestas de encuentros. No se
registrarán nombres legales, correos, teléfonos ni otras identidades reales.
El repositorio no deberá contener datos personales reales ni claves privadas.
Para autorizar las modificaciones propias de un integrante, cada membresía
registrará, mediante la RPC atómica de creación para el fundador o la RPC de unión
para integrantes posteriores, el hash de un UUID de
sesión generado localmente por el dispositivo. El UUID quedará asociado al
`participant_id` y al `alias` de esa membresía dentro del grupo. Este token
identifica al integrante en todas las escrituras. No sustituye un sistema de
identidad real, ni requiere contraseñas, correos o nombres legales.
El UUID se guardará únicamente en el almacenamiento local del dispositivo,
nunca en código fuente, archivos `.env`, logs ni tablas; el servidor
almacenará únicamente su hash asociado a la membresía. El dispositivo enviará
el UUID en el cuerpo de toda operación RPC de escritura: crear grupo y registrar
al fundador, alta de integrantes posteriores por unión con alias, agregar,
editar o eliminar bloque propio, confirmar horario, crear propuesta y confirmar
propuesta. El UUID nunca se expondrá en lecturas ni respuestas.

La URL del proyecto y las credenciales públicas de Supabase, si se requieren,
deberán proporcionarse mediante configuración local o variables de entorno
durante la ejecución y no escribirse directamente en el código fuente. La
clave privada, las claves de servicio y cualquier configuración de acceso
administrativo nunca deben compartir ni versionar. Las políticas de acceso
de Supabase deberán seguir el principio de menor privilegio y valorar la
limitación de operaciones por código de invitación y membresía.

## Arquitectura por capas

Se propone una arquitectura por capas con UI, estado, lógica de dominio y
acceso a datos, inspirada en MVVM:

1. **Pantallas y widgets (UI):** muestran formularios, listas, estados de
   carga, errores y acciones disponibles. Presentan el resultado de los
   viewmodels y no contienen reglas de negocio ni consultas directas.
2. **Viewmodels o controladores de estado:** reciben eventos de la UI,
   mantienen el estado observable de cada pantalla y coordinan operaciones
   asíncronas. También traducen errores técnicos a mensajes comprensibles.
3. **Casos de uso y servicios de dominio:** implementan las reglas del MVP,
   como validar la unicidad del alias dentro del grupo, validar horarios y
   propuestas, aplicar la semántica de intervalos semiabiertos `[inicio, fin)`,
   dividir cruces de medianoche, fusionar ocupaciones solapadas o contiguas
   e intersecar los tiempos libres. Esta capa no depende de widgets ni del
   SDK de Supabase. Cuando se agrega, edita o elimina un bloque ocupado,
   crea una propuesta o confirma una propuesta, el caso de uso prepara el
   alias y el UUID de sesión local suministrados por la operación y delega su
   acreditación al repositorio y a la RPC. Puede rechazar errores locales
   obvios, pero no sustituye la validación remota.
   El dominio conserva las invariantes puras (por ejemplo, duración positiva);
   la autorización remota de titularidad ocurre en PostgreSQL mediante RPC.
   El repositorio puede repetir comprobaciones mínimas como defensa en
   profundidad al construir la consulta, pero nunca debe aceptar ni guardar
   cambios por un integrante ajeno.
   La validación de la UI y del dominio no protege por sí sola las escrituras
   remotas: una modificación podría omitir esas capas o alterarse en tránsito.
   Por ello, todas las operaciones remotas de escritura pasarán por funciones
   RPC de PostgreSQL en Supabase. La RPC atómica de creación recibirá el nombre
   del grupo, el alias del fundador y el UUID local para crear `groups` y
   `participants` juntos; la RPC de unión recibirá el grupo, el alias y el UUID
   de integrantes posteriores y registrará el hash asociado a su
   `participant_id`. Para agregar, editar o eliminar un bloque, la RPC validará
   el hash del UUID y comprobará que el bloque pertenezca al mismo
   `participant_id` dentro del grupo. Para confirmar horario, la RPC valida la
   pertenencia del registro de horario al `participant_id` dentro del grupo y,
   cuando corresponda, la de todos sus bloques horarios asociados. Para crear
   una propuesta, la RPC validará el hash y asignará
   automáticamente el `alias` del titular como `alias_creador`. Para confirmar
   una propuesta, validará el UUID del solicitante, resolverá su
   `participant_id` y `alias` en el grupo, verificará que sean distintos del
   `participant_id` y `alias_creador` de la propuesta y registrará el alias
   solicitante en `confirmado_por` al cambiar el estado a `confirmada`. El
   servidor nunca almacenará ni devolverá el UUID en texto plano.
4. **Repositorios:** exponen operaciones orientadas al dominio, por ejemplo
   crear o buscar un grupo, confirmar un horario y guardar una propuesta.
   Ocultan las consultas y sus modelos de persistencia al resto de la
   aplicación.
5. **Acceso a datos de Supabase:** en la opción propuesta, realiza las
   operaciones remotas y mapea las respuestas a modelos internos. Podría
   recibir suscripciones o cambios de datos para actualizar la sincronización,
   sujeto a validación.

Las operaciones remotas se representan con operaciones asíncronas. El camino
principal es `UI -> ViewModel -> Caso de uso -> Repositorio -> Supabase`.
Una acción de la UI inicia el caso de uso correspondiente a través del
viewmodel; el caso de uso aplica las reglas de dominio y delega la
persistencia al repositorio. Supabase devuelve el resultado al repositorio,
éste al caso de uso y el caso de uso al viewmodel, que publica datos, éxito
o error para la UI. El viewmodel no debe omitir el caso de uso ni acceder
directamente al repositorio para una operación que involucre reglas de
negocio. No se debe considerar un cambio persistido hasta recibir una
confirmación exitosa de Supabase. Ante un fallo, se conserva el estado
anterior y se muestra una explicación; no se inventan datos de respaldo ni se
presenta el guardado como realizado.

El estado puede mantenerse en viewmodels observables y actualizarse por
resultados remotos o suscripciones. Para evitar operaciones que se solapen,
cada viewmodel debe representar la carga por operación o deshabilitar acciones
que aún estén pendientes. Los datos derivados, como los huecos libres, se
guardan como resultado calculado del estado actual o se recalculan al cambiar
los horarios confirmados; no reemplazan los registros originales.

## Diagramas

### Flujo entre UI, dominio y persistencia

```mermaid
flowchart TD
    UI["Pantallas y widgets"]
    VM["Viewmodels / estado observable"]
    UC["Casos de uso y dominio\n- reglas, huecos y propuestas\n- prepara UUID local"]
    REP["Repositorios"]
    SB["Supabase\nRPC PostgreSQL\n- hash por participante\n- escrituras validadas\n- suscripciones"]

    UI -->|"acción del usuario"| VM
    VM -->|"ejecuta caso de uso"| UC
    UC -->|"escritura: UUID + datos"| REP
    UC -. "regla local inválida: rechaza" .-> VM
    REP -->|"RPC: membresía, bloque o propuesta"| SB
    SB -. "RPC rechazada: hash o titularidad inválida" .-> REP
    SB -->|"resultado o cambio remoto"| REP
    REP -->|"resultado interno"| UC
    UC -->|"resultado validado"| VM
    VM -->|"estado y resultado"| UI
```

La capa de dominio será independiente de Supabase para facilitar pruebas
unitarias de medianoche, solapamientos, contigüidad, horarios incompletos y
propuestas. Los casos de uso aplicarán también la unicidad del alias dentro
del grupo y la semántica `[inicio, fin)`. Los repositorios aislarán las
decisiones de persistencia y permitirán que los cambios remotos vuelvan por
el caso de uso al viewmodel sin acoplar las pantallas al SDK.

## Modelo lógico principal

El MVP puede organizarse alrededor de estas entidades conceptuales:

| Entidad | Responsabilidad |
| --- | --- |
| Grupo | Nombre visible y código de invitación compartido |
| Integrante | `participant_id`; alias único dentro del grupo; relación con sus horarios y hash del UUID de sesión local |
| Horario | Estado de confirmación y asociación con un integrante |
| Bloque ocupado | Día de inicio, hora de inicio y hora de fin persistidos |
| Propuesta | Identificador; grupo; día; rango horario `[inicio, fin)`; `alias_creador`; `lugar`; `estado` y, al confirmar, `confirmado_por` |

La entidad **Propuesta** tendrá, además de su identificador y su asociación
con el grupo, el día y un rango horario `[inicio, fin)` dentro de un único
hueco común. El campo `alias_creador` registra a quien creó la propuesta.
`lugar` es texto opcional de hasta 60 caracteres: antes de validar o guardar,
se recortan los espacios en los extremos; si se omite o queda vacío, se usa
`Por definir`. Si el texto recortado supera 60 caracteres, la propuesta se
rechaza y no se persiste.

`estado` solo admite `pendiente` o `confirmada`. Una propuesta nueva comienza
como `pendiente` y no tiene `confirmado_por`. Cuando pasa a `confirmada`,
debe registrar el alias que confirmó; ese alias debe existir en el grupo y
debe ser distinto de `alias_creador`.

El diseño físico aplicará restricciones únicas para garantizar un alias por
grupo y evitar propuestas fuera de un hueco común. Crear un grupo y registrar
a su primer integrante (el fundador) se ejecutará dentro de una sola RPC
atómica: recibirá el nombre del grupo, el alias del fundador y su UUID local,
creará el nuevo registro en `groups`, resolverá al nuevo participante y guardará
el hash del UUID en `participants` junto con el `participant_id` y el alias.
Los integrantes posteriores se incorporarán mediante una RPC de unión distinta.
Ni la RPC ni las tablas persistirán el UUID en texto plano. En
Supabase, las tablas base incluyen controles de acceso cerrados:
`groups`, `participants`, `time_blocks` y `proposals`. Todas tendrán RLS
habilitado y no contendrán políticas de escritura directa para el rol
público/cliente. Las operaciones `INSERT`, `UPDATE` y `DELETE` sobre estas
cuatro tablas quedarán denegadas al cliente; la única vía autorizada será
invocar funciones RPC PostgreSQL. Mediante esas RPC se realizarán crear
grupo, unirse con alias, agregar/editar/eliminar bloques, confirmar horario
y crear/confirmar propuestas.

## Sincronización y operaciones principales

- Crear o buscar un grupo usa su código de invitación y retorna el nombre y
  los integrantes visibles.
- Al crear un grupo, el dispositivo genera un UUID de sesión local y la RPC
  atómica recibe el nombre del grupo, el alias del fundador y ese UUID. En una
  misma transacción crea el registro en `groups` y el primer `participants`,
  guarda el hash del UUID asociado al `participant_id` y al alias fundador y
  nunca almacena ni devuelve el UUID en texto plano.
- Al unirse un integrante posterior, una RPC de unión recibe el código de
  invitación, el alias elegido y el UUID local, valida la unicidad y registra
  el hash del UUID en `participants`. Esta RPC no crea un nuevo grupo.
- En todas las escrituras remotas el dispositivo envía su UUID a la RPC:
  agregar bloque, editar bloque propio, eliminar bloque propio, confirmar
  horario, crear propuesta de encuentro y confirmar propuesta.
- Para agregar, editar o eliminar un bloque horario, la RPC valida el hash del
  UUID recibido y comprueba que el bloque pertenezca al mismo `participant_id`
  dentro del grupo. Para confirmar horario, la RPC valida el hash del UUID y
  la pertenencia del registro de horario al `participant_id` dentro del grupo
  y, cuando corresponda, la de todos sus bloques horarios asociados.
- Para crear una propuesta, la RPC valida el hash y asigna automáticamente el
  alias del participante titular a `alias_creador`; no confía en un alias
  enviado por la operación para este campo.
- Para confirmar una propuesta, la RPC valida el UUID del solicitante, resuelve
  su `participant_id` y `alias` en el grupo y rechaza al creador de la
  propuesta. Si el solicitante es distinto, registra su alias en
  `confirmado_por` y pasa el estado a `confirmada`.
- Los dispositivos necesitarían observadores o solicitudes posteriores para
  reflejar cambios de horarios y propuestas. Como opción propuesta, Supabase podría utilizar
  suscripciones en tiempo real para notificar cambios, manteniendo las
  funciones RPC como único mecanismo para crear, modificar o eliminar
  registros.
- La solicitud de huecos recibe horarios confirmados e incompletos. El cálculo
  solo procede si todos están confirmados y procesa los bloques como segmentos
  semanales por día.
- Guardar una propuesta reutiliza los huecos recién calculados y rechaza
  valores fuera de ellos, de duración no positiva o que crucen medianoche.
- Antes de guardar una propuesta se normaliza `lugar`, se valida el rango dentro
  de un hueco común y el límite de 60 caracteres. La RPC valida el UUID,
  identifica al titular y persiste el alias automáticamente como
  `alias_creador`. La propuesta comienza como `pendiente` con `confirmado_por`
  vacío. La confirmación posterior valida el UUID del solicitante, resuelve su
  `participant_id` y `alias`, rechaza al creador y registra el alias
  confirmador antes de cambiar el estado a `confirmada`.

## Decisiones

| Decisión | Estado | Motivo / referencia |
| --- | --- | --- |
| Frontend | Propuesta | Flutter/Dart permite una base de aplicación para distintos dispositivos |
| Persistencia remota | Propuesta | Como borrador inicial, Supabase ofrecería base remota compartida y posibilidades de autorización y tiempo real bajo plan gratuito |
| Patrón de presentación | Propuesta | MVVM separa UI, estado y coordinación asincrónica |
| Lógica de huecos | Propuesta | Casos de uso independientes permiten probar las reglas semanales y los casos límite |
| Acceso a datos | Propuesta | Repositorios aislarán el SDK de Supabase y los modelos internos |
| Identificación ligera | Decisión concreta | UUID local generado por el dispositivo; la RPC guarda su hash asociado a `participant_id` y alias; todas las escrituras RPC acreditan al UUID |

Las decisiones de persistencia, sincronización y acceso remoto quedan cerradas
para el MVP: Supabase/RPC en PostgreSQL para escrituras controladas y
suscripciones para reflejar cambios validados.

## Justificación de la selección

Como propuesta inicial sujeta a validación con el equipo y con el proyecto,
Supabase se considera frente a un almacenamiento solo local, Firebase y una
API propia porque podría cubrir el uso central del MVP:

- Podría permitir compartir grupos, horarios y propuestas entre dispositivos.
- Podría ofrecer persistencia remota y, según sus capacidades disponibles en el plan
  gratuito, actualización en tiempo real sin implementar ni desplegar un
  backend completo, siempre que se confirme que las capacidades y límites del
  plan gratuito permiten el uso previsto.
- Reduce tiempo de integración para un proyecto universitario pequeño: Dart
  puede consumir el SDK de Supabase y los repositorios pueden reutilizar
  operaciones comunes.
- Mantiene una base preparada para reglas de acceso y validaciones de servidor
  sin exigir que el MVP funcione mediante pagos.

Almacenamiento solo local se descarta porque no permite integrarse por código
desde otro dispositivo ni sincronizar la información compartida. Firebase
también podría cumplir requisitos similares, pero, como alternativa propuesta,
Supabase presenta una estructura SQL potencialmente más directa para modelar
los grupos y sus relaciones. Crear una
API propia exigiría infraestructura y operación adicionales, afectando la
complejidad y los costos del MVP sin aportar una necesidad demostrada. Esta
elección no modifica la decisión cerrada de proteger todas las escrituras
remotas mediante RPC PostgreSQL y RLS sin políticas de escritura directa.

## Seguridad y privacidad en el diseño

- No solicitar ni guardar datos personales reales.
- Usar alias no personales y nombres de grupo no sensibles.
- Evitar claves privadas, secretos de administrador y cadenas de servicio en
  el repositorio, documentación o código fuente.
- Mantener datos remotos protegidos por políticas y controles de acceso.
- Habilitar RLS en todas las tablas del dominio: `groups`, `participants`,
  `time_blocks` y `proposals`, sin crear ninguna política de escritura directa
  `INSERT`/`UPDATE`/`DELETE` para el rol público/cliente. Revocar privilegios
  directos de escritura y obligar a toda creación, modificación o eliminación
  a pasar exclusivamente por funciones RPC en PostgreSQL/Supabase:
  crear grupo, unirse con alias, agregar/editar/eliminar bloques, confirmar
  horario y crear/confirmar propuestas.
- Al registrar una membresía al crear o unirse a un grupo, almacenar solo el
  hash del UUID de sesión local asociado al `participant_id` y al `alias`
  dentro del grupo. Mantener el UUID solo en el almacenamiento local del
  dispositivo y nunca exponerlo en tablas, lecturas, respuestas, código,
  `.env` o logs.
- Enviar el UUID en todas las operaciones RPC de escritura: agregar bloque,
  editar o eliminar bloque propio, confirmar horario, crear propuesta de
  encuentro y confirmar propuesta. Tratar este mecanismo solo como protección
  ligera del MVP, no como reemplazo de una autenticación robusta.
- Aplicar las siguientes reglas remotas en las RPC de Supabase/Postgres:
  agregar, editar o eliminar un bloque valida el hash del UUID y que el bloque
  pertenezca al `participant_id` dentro del grupo; confirmar horario valida el
  hash y la pertenencia del registro de horario al `participant_id` dentro del
  grupo y, cuando corresponda, la de todos sus bloques horarios asociados;
  crear una propuesta valida
  el hash y establece automáticamente `alias_creador` desde el participante
  titular; confirmar una propuesta valida el UUID del solicitante, resuelve su
  `participant_id` y `alias`, rechaza al titular creador y registra el alias
  del solicitante en `confirmado_por` al pasar a `confirmada`.
- Validar las propuestas RF-04 también en el dominio/caso de uso antes de
  persistir: hueco común, duración positiva, rango `[inicio, fin)`, lugar
  normalizado y confirmación realizada por un integrante distinto del creador.
- Mostrar siempre errores de entrada y persistencia de forma comprensible.
- No presentar operaciones remotas como completadas sin confirmación del
  servidor.

Los detalles de amenazas, políticas de acceso y pruebas de seguridad se
completarán en [seguridad](seguridad.md) antes de una implementación real.
