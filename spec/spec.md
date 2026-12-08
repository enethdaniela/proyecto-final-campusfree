# Especificación del MVP de CampusFree

## Propósito y reglas comunes

Esta especificación concreta el alcance de [la propuesta](../docs/propuesta.md).
Los horarios son semanales, de lunes a domingo, en una zona horaria común.
Cada bloque ocupado empieza en un día y hora y termina en una hora posterior
del mismo día o del siguiente. Si la hora de fin es anterior a la de inicio,
el bloque cruza medianoche y el sistema lo divide en segmentos diarios para
calcular disponibilidad. Si ambas horas son iguales, el bloque es inválido.
Los intervalos usan la convención `[inicio, fin)`. Los huecos libres que se
muestran y las propuestas de encuentro deben durar al menos 30 minutos; los
huecos menores se filtran y las propuestas menores se rechazan.

La regla de cruce de medianoche solo aplica a bloques ocupados. Una propuesta
de encuentro pertenece a un único día y es inválida si `fin <= inicio`,
incluido un fin anterior que parezca cruzar medianoche.

Los bloques solapados o contiguos se tratan como una sola ocupación continua
al calcular disponibilidad; esto no requiere modificar los registros
originales. Los huecos se calculan y presentan por día.

El MVP usa persistencia en la nube dentro de un plan gratuito, por ejemplo
Firebase o Supabase; el proveedor concreto queda por acordar. Se sincronizan
grupos, integrantes, horarios y propuestas entre dispositivos. El
almacenamiento solo local no permite que una persona se una desde otro
dispositivo con el código ni que todas vean las mismas propuestas. No se
deben generar cargos ni solicitar datos personales reales. No se define aquí
la arquitectura ni el mecanismo técnico de autenticación.

## Requisitos funcionales y criterios de aceptación

### RF-01 — Crear y unirse a un grupo

- Al crear un grupo, la persona ingresa el nombre del grupo y su alias de
  participante; el sistema crea el grupo y asigna un código para compartir.
- Para unirse, se requiere el código y un alias único dentro de ese grupo.
  Los alias pueden repetirse en grupos distintos. El nombre del grupo se
  muestra a sus integrantes.
- Un código inexistente o un alias ya usado no crea una membresía.
- **Aceptación:** una persona puede unirse desde otro dispositivo con el
  código; ambos dispositivos muestran el mismo nombre e integrantes del
  grupo. Los intentos inválidos explican el error y no alteran el grupo.

### RF-02 — Cargar y editar horarios

- Cada integrante agrega y edita sus propios bloques ocupados mediante día
  de inicio, hora de inicio y hora de fin, y puede eliminar sus propios
  bloques.
- Si la hora de fin es anterior a la de inicio, se interpreta como cruce de
  medianoche al día siguiente y se divide en dos segmentos para el cálculo.
  Horas de inicio y fin iguales se rechazan.
- Cada integrante confirma cuándo terminó de cargar su horario. Un horario
  confirmado sin bloques significa disponibilidad toda la semana; uno no
  confirmado es incompleto.
- Si un integrante elimina su último bloque, permanece en el grupo sin
  bloques registrados, mantiene la confirmación de su horario y su
  disponibilidad pasa a estar libre durante toda la ventana evaluada; se
  recalculan los huecos compartidos con esa nueva disponibilidad.
- **Aceptación:** los cambios válidos se guardan en la nube y se reflejan en
  otro dispositivo. Eliminar bloques no elimina al integrante; si elimina el
  último, el cálculo lo considera libre en toda la ventana evaluada. Los
  valores inválidos se explican y no reemplazan el horario anterior.

### RF-03 — Calcular huecos libres comunes

- El cálculo solo está disponible cuando todos los integrantes confirmaron
  sus horarios.
- El tiempo libre de cada persona es la semana menos sus bloques ocupados;
  el resultado es la intersección del tiempo libre de todos.
- Para el cálculo, bloques que se solapan o terminan justo cuando comienza
  otro forman una sola ocupación continua. Los registros originales pueden
  conservarse por separado. Los huecos se muestran por día y ordenados por
  hora; se descartan los huecos de menos de 30 minutos.
- **Aceptación:** los resultados son intervalos en que todas las personas
  están libres. Si falta confirmar un horario, se informa cuál; si no hay
  intervalos compartidos, se informa que no hay huecos y no se ofrecen
  propuestas.

### RF-04 — Proponer un bloque de encuentro

- Una persona puede proponer un día, hora de inicio y hora de fin dentro de
  un único hueco común de ese día, con una duración mínima de 30 minutos.
- Al crearla, puede ingresar `lugar` como texto de hasta 60 caracteres. Se
  recortan los espacios al inicio y al final antes de validar y guardar; si
  el texto recortado supera 60 caracteres, se rechaza la propuesta. Si se
  omite o queda vacío tras recortarlo (incluido un valor con solo espacios),
  se guarda como `Por definir`. La propuesta se crea con estado `pendiente`.
- La hora de inicio debe ser anterior a la de fin (`fin > inicio`); así la
  duración es positiva y no cruza medianoche. Una propuesta con `fin <=
  inicio` es inválida, aunque el fin anterior pudiera representar un cruce
  de medianoche en un bloque ocupado. La propuesta debe durar al menos 30
  minutos y caber por completo en el hueco común.
- Cualquier integrante del grupo distinto al autor puede confirmar una
  propuesta `pendiente`. Al hacerlo, su estado cambia a `confirmada` y se
  registra el alias de quien confirmó.
- La disponibilidad se valida al crear la propuesta. Confirmar registra la
  aceptación de su rango original. Si un horario cambia después de crearla,
  la propuesta sigue siendo confirmable por otro integrante del grupo.
- La propuesta muestra el alias de quien la creó y se sincroniza con el
  grupo. Tras la confirmación y al sincronizar con la nube, el dispositivo
  del creador y los de los demás integrantes muestran el estado
  `confirmada`, el lugar y el alias de quien confirmó.
- **Aceptación:** una propuesta válida queda guardada y visible en los demás
  dispositivos con estado `pendiente` y el lugar ingresado o `Por definir`.
  Una propuesta fuera del hueco o con duración menor a 30 minutos, igual a
  cero o con fin anterior al inicio se rechaza sin guardarse. La confirmación
  por un integrante distinto al autor se guarda en la nube y, al sincronizar,
  todos los dispositivos del grupo muestran el estado `confirmada`, el lugar
  y el alias que confirmó.

### RNF-01 — Costo, persistencia y sincronización

- La persistencia debe ser en la nube bajo un plan gratuito, sin cargos para
  el proyecto.
- Grupos, integrantes, horarios confirmados, bloques y propuestas deben
  persistir y sincronizarse entre dispositivos.
- **Aceptación:** al reabrir la aplicación en otro dispositivo, el grupo,
  los horarios y las propuestas guardadas están disponibles; ningún flujo
  requiere un servicio de pago. Si no se puede guardar en la nube, el sistema
  informa el error y no presenta el cambio como guardado.

### RNF-02 — Privacidad

- No se requieren nombres legales, correos, teléfonos u otros datos
  personales reales. Se usan el nombre del grupo, alias no personales y el
  código de invitación.
- **Aceptación:** se puede completar el flujo del MVP sin proporcionar datos
  personales reales.

### RNF-03 — Claridad y validación

- Los errores de entrada y los estados de horario incompleto o sin huecos se
  comunican claramente.
- **Aceptación:** cada rechazo indica qué debe corregirse y los estados sin
  resultados explican su causa.

## Escenarios BDD

### Crear un grupo

**Dado** que una persona tiene un nombre de grupo y un alias no usado  
**Cuando** crea el grupo  
**Entonces** CampusFree lo crea, registra a esa persona y muestra el código
para compartir

### Unirse desde otro dispositivo

**Dado** un grupo con nombre y código de invitación  
**Cuando** otra persona ingresa el código y un alias único en ese grupo desde
otro dispositivo  
**Entonces** se une al mismo grupo y ve el nombre del grupo y a sus
integrantes

### Rechazar unión inválida

**Dado** un código inexistente o un alias ya usado en ese grupo  
**Cuando** una persona intenta unirse  
**Entonces** se explica el error y no se agrega una membresía

### Agregar y editar bloques horarios

**Dado** que una persona pertenece a un grupo  
**Cuando** agrega un bloque válido y luego edita su hora de fin  
**Entonces** el horario actualizado queda guardado y se refleja en los
dispositivos del grupo

### Bloque que cruza medianoche

**Dado** que todos los integrantes confirmaron sus horarios y el único bloque
ocupado del grupo es el martes de 23:00 a 01:00  
**Cuando** CampusFree calcula los huecos libres comunes  
**Entonces** trata la ocupación como martes de 23:00 a medianoche y miércoles
de medianoche a 01:00, sin mostrar huecos libres dentro de ese período

### Eliminar el último bloque ocupado

**Dado** que un integrante del grupo tiene un único bloque ocupado y todos
confirmaron sus horarios

**Cuando** ese integrante elimina su bloque

**Entonces** permanece en el grupo sin bloques registrados y con su horario
confirmado, sin que se revoque ni anule esa confirmación; su disponibilidad
se considera libre durante toda la ventana evaluada y CampusFree recalcula
los huecos libres comunes con esa nueva disponibilidad

### Rechazar bloque de duración cero

**Dado** que una persona está agregando un bloque ocupado  
**Cuando** introduce la misma hora de inicio y de fin  
**Entonces** se informa que la duración debe ser positiva y no se guarda el
bloque inválido

### Fusionar bloques solapados o contiguos para el cálculo

**Dado** que una persona tiene bloques ocupados de 09:00 a 10:00, de 09:30
a 10:30 y de 10:30 a 11:00 el mismo día  
**Cuando** CampusFree calcula los huecos libres  
**Entonces** trata la ocupación como continua de 09:00 a 11:00, no muestra
huecos dentro de ese período y conserva los registros originales

### Calcular huecos libres comunes

**Dado** que todos los integrantes confirmaron sus horarios y hay períodos
libres coincidentes  
**Cuando** una persona solicita el cálculo semanal  
**Entonces** se muestran únicamente los intervalos en que todas las personas
están libres, ordenados por día y hora

### Filtrar huecos menores de 30 minutos

**Dado** que todos confirmaron sus horarios y existe un hueco común de 5
minutos

**Cuando** CampusFree calcula y muestra los huecos libres

**Entonces** descarta ese hueco y no lo ofrece para proponer un encuentro

### Incluir un hueco de exactamente 30 minutos

**Dado** que todos confirmaron sus horarios y existe un hueco común de
exactamente 30 minutos

**Cuando** CampusFree calcula los huecos libres y una persona propone un
encuentro que ocupa esos 30 minutos

**Entonces** muestra el hueco y acepta la propuesta si cabe por completo en él

### Horario vacío confirmado

**Dado** que un integrante confirmó su horario sin bloques ocupados y los
demás integrantes también confirmaron  
**Cuando** se calculan los huecos libres comunes  
**Entonces** el horario vacío cuenta como disponibilidad toda la semana y el
resultado refleja los bloques ocupados de los demás

### Horario sin confirmar

**Dado** que al menos un integrante no confirmó su horario y no tiene bloques
registrados  
**Cuando** alguien solicita el cálculo  
**Entonces** se indica qué horario falta confirmar y no se interpreta como
disponibilidad abierta

### Sin huecos libres comunes

**Dado** que todos confirmaron sus horarios y no existe un intervalo libre
compartido  
**Cuando** una persona solicita el cálculo  
**Entonces** se informa que no hay huecos comunes y no se ofrece un encuentro

### Proponer un encuentro con lugar indicado

**Dado** que existe un hueco libre común y la persona elige un bloque de
duración positiva que cabe por completo en él y un `lugar` válido de hasta
60 caracteres

**Cuando** guarda la propuesta

**Entonces** queda visible para el grupo con el alias de quien la propuso,
estado `pendiente` y el lugar indicado, y se sincroniza con los demás
dispositivos

### Proponer un encuentro sin lugar indicado

**Dado** que existe un hueco libre común y la persona elige un bloque de
duración positiva que cabe por completo en él

**Cuando** guarda la propuesta omitiendo `lugar` o dejándolo vacío

**Entonces** queda visible para el grupo con estado `pendiente` y lugar
`Por definir`, y se sincroniza con los demás dispositivos

### Rechazar un lugar de más de 60 caracteres

**Dado** que existe un hueco libre común y la persona elige un bloque de
duración positiva que cabe por completo en él

**Cuando** intenta guardar la propuesta con un `lugar` que supera 60
caracteres después de recortar los espacios de los extremos

**Entonces** se rechaza la propuesta, se informa que el `lugar` no puede
superar 60 caracteres y no se guarda

### Recortar espacios del lugar

**Dado** que existe un hueco libre común y la persona elige bloques de
duración positiva que caben por completo en él

**Cuando** guarda una propuesta con `lugar` igual a `  Biblioteca  ` y otra
con `lugar` compuesto solo por espacios

**Entonces** la primera propuesta se guarda con `lugar` igual a `Biblioteca`
y la segunda con `lugar` igual a `Por definir`

### Confirmar una propuesta de encuentro

**Dado** que hay una propuesta `pendiente` y un integrante distinto a quien
la creó

**Cuando** ese integrante confirma la propuesta

**Entonces** su estado cambia a `confirmada` y se registra su alias; al
sincronizar con la nube, el dispositivo del creador y los de los demás
integrantes muestran el estado `confirmada`, el lugar y el alias de quien
confirmó

### Rechazar una propuesta fuera del hueco común

**Dado** que la persona elige un bloque que queda fuera de los intervalos
comunes o se extiende más allá de uno de ellos  
**Cuando** intenta guardar la propuesta  
**Entonces** se explica que no cabe en un hueco común y no se guarda

### Rechazar una propuesta de duración inválida

**Dado** que una persona propone un encuentro dentro de un hueco común
**Cuando** introduce la misma hora de inicio y de fin, o una hora de fin
anterior a la de inicio, como 23:00 a 01:00 en la misma fecha

**Entonces** se informa que el rango es inválido y no se guarda la propuesta,
sin interpretarla como un cruce de medianoche

### Rechazar una propuesta menor de 30 minutos

**Dado** que existe un hueco común de al menos 30 minutos

**Cuando** una persona propone un encuentro de 5 minutos dentro del hueco

**Entonces** se informa que la duración mínima es de 30 minutos y no se
guarda la propuesta
