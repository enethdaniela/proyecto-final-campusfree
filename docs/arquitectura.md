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
registrará un token de sesión local generado como UUID al crear o unirse al
grupo y guardado en el dispositivo. Este token identifica al integrante en las
ediciones de sus bloques horarios. No sustituye un sistema de identidad real,
ni requiere contraseñas, correos o nombres legales.
El UUID se guardará únicamente en el almacenamiento local del dispositivo,
nunca en código fuente, archivos `.env` ni logs. Solo se enviará a Supabase
al invocar la operación RPC que edita un bloque propio.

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
   SDK de Supabase. Cuando se agrega, confirma o edita un bloque ocupado, el
   caso de uso compara el alias y el token de sesión local suministrados por
   la operación con la membresía guardada. Si no coinciden o el alias no
   pertenece al grupo, rechaza la operación antes de invocar al repositorio.
   El dominio conserva las invariantes puras (por ejemplo, duración positiva);
   la autorización de titularidad ocurre en el caso de uso antes de
   persistir. El repositorio puede repetir la comprobación mínima como
   defensa en profundidad al construir la consulta, pero nunca debe aceptar
   ni guardar cambios por un integrante ajeno.
   La validación de la UI y del dominio no protege por sí sola las escrituras
   remotas: una modificación podría omitir esas capas o alterarse en tránsito.
   Por ello, la protección remota concreta será una función RPC en PostgreSQL
   (Supabase). La función recibirá el identificador del bloque, el grupo y el
   UUID local, pero comprobará el bloque contra el participante autorizado y
   comparará el UUID con el registro/hash guardado del participante. El
   servidor solo aplicará la actualización si ambas coincidencias confirman la
   titularidad. No se expondrá el UUID en lecturas, respuestas ni logs. Esta
   RPC reforzará la titularidad incluso si la petición no pasa por los casos de
   uso de la aplicación.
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
    UC["Casos de uso y dominio\n- reglas, huecos y propuestas\n- titularidad por alias + UUID local"]
    REP["Repositorios"]
    SB["Supabase\nRPC PostgreSQL\nvalidación remota y suscripciones"]

    UI -->|"acción del usuario"| VM
    VM -->|"ejecuta caso de uso"| UC
    UC -->|"token válido: pide persistencia"| REP
    UC -. "token o regla inválida: rechaza" .-> VM
    REP -->|"operación asíncrona"| SB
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
| Integrante | Alias único dentro de un grupo, relación con sus horarios y UUID de token de sesión local |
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
grupo y evitar propuestas fuera de un hueco común. En Supabase, las tablas
base incluyen controles de acceso cerrados: `time_blocks` y `participants`
tienen RLS habilitado y no contienen políticas de escritura directa para el
rol público/cliente. Las operaciones `INSERT`, `UPDATE` y `DELETE` sobre esas
tablas quedan denegadas al cliente; el único camino autorizado será invocar
las funciones RPC PostgreSQL correspondientes.

## Sincronización y operaciones principales

- Crear o buscar un grupo usa su código de invitación y retorna el nombre y
  los integrantes visibles.
- Al crear o unirse a un grupo se genera un UUID como token de sesión local y
  se guarda asociado al alias dentro de ese grupo. Para agregar, editar o confirmar
  bloques horarios, el caso de uso recibe el alias titular y ese token,
  valida que correspondan a la membresía y solo entonces solicita la operación
  al repositorio. Esta validación ocurre antes de escribir o sincronizar con
  Supabase, pero no sustituye la protección remota: una función RPC de
  PostgreSQL comprobará que el bloque pertenezca al participante autorizado y
  comparará el UUID recibido contra el registro/hash almacenado por la
  membresía. El UUID no se incluirá en lecturas ni respuestas.
- La carga de bloques usa operaciones remotas de agregar y editar. Confirmar
  el horario es una operación separada que cambia su estado solo después de
  una respuesta exitosa y solo si se autorizó al titular del alias.
- Los dispositivos necesitarían observadores o solicitudes posteriores para
  reflejar cambios de horarios y propuestas. Como opción propuesta, Supabase podría utilizar
  suscripciones en tiempo real para notificar cambios, manteniendo las
  funciones RPC como único mecanismo para crear o editar registros.
- La solicitud de huecos recibe horarios confirmados e incompletos. El cálculo
  solo procede si todos están confirmados y procesa los bloques como segmentos
  semanales por día.
- Guardar una propuesta reutiliza los huecos recién calculados y rechaza
  valores fuera de ellos, de duración no positiva o que crucen medianoche.
- Antes de guardar una propuesta se normaliza `lugar`, se valida `alias_creador`,
  el rango dentro de un hueco común y el límite de 60 caracteres. La propuesta
  se persiste como `pendiente` con `confirmado_por` vacío. La confirmación
  posterior valida que el alias confirmador pertenezca al grupo y sea distinto
  del creador antes de cambiar el estado a `confirmada`.

## Decisiones

| Decisión | Estado | Motivo / referencia |
| --- | --- | --- |
| Frontend | Propuesta | Flutter/Dart permite una base de aplicación para distintos dispositivos |
| Persistencia remota | Propuesta | Como borrador inicial, Supabase ofrecería base remota compartida y posibilidades de autorización y tiempo real bajo plan gratuito |
| Patrón de presentación | Propuesta | MVVM separa UI, estado y coordinación asincrónica |
| Lógica de huecos | Propuesta | Casos de uso independientes permiten probar las reglas semanales y los casos límite |
| Acceso a datos | Propuesta | Repositorios aislarán el SDK de Supabase y los modelos internos |
| Identificación ligera | Decisión concreta | UUID local asociado al alias; la RPC en PostgreSQL valida el bloque y el hash del participante |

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
- Habilitar RLS en las tablas base, especialmente `time_blocks` y
  `participants`, sin crear ninguna política de escritura directa
  `INSERT`/`UPDATE`/`DELETE` para el rol público/cliente. Revocar privilegios
  directos de escritura y obligar a toda creación o edición a pasar por
  funciones RPC PostgreSQL que validen el grupo, la titularidad del bloque y
  el hash del token del participante antes de escribir.
- Validar en el caso de uso la titularidad de cada edición de bloques mediante
  el alias y el UUID de token local correspondiente, antes de enviar
  cambios al repositorio y a Supabase. Tratar este token solo como
  protección ligera del MVP, no como reemplazo de una autenticación robusta.
- Aplicar funciones RPC en Supabase/Postgres para validar en el servidor cada
  edición remota de un bloque: el bloque debe pertenecer al integrante
  autorizado y el UUID recibido debe coincidir con el registro/hash asociado
  a ese participante dentro del grupo. El token se guarda solo en el
  almacenamiento local del dispositivo, se envía únicamente al editar el
  bloque propio y nunca se expone en código, `.env`, logs, lecturas ni
  respuestas. No confiar únicamente en validaciones del cliente ni exponer
  secretos de administrador en el repositorio o la configuración versionada.
- Validar las propuestas RF-04 en el dominio/caso de uso antes de persistir:
  hueco común, duración positiva, rango `[inicio, fin)`, lugar normalizado y
  confirmación realizada por un alias distinto del creador.
- Mostrar siempre errores de entrada y persistencia de forma comprensible.
- No presentar operaciones remotas como completadas sin confirmación del
  servidor.

Los detalles de amenazas, políticas de acceso y pruebas de seguridad se
completarán en [seguridad](seguridad.md) antes de una implementación real.
