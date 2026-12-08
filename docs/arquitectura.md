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
   SDK de Supabase.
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
    UC["Casos de uso y reglas de huecos"]
    REP["Repositorios"]
    SB["Supabase\nPostgres, autorización y suscripciones"]

    UI -->|"acción del usuario"| VM
    VM -->|"ejecuta caso de uso"| UC
    UC -->|"valida y pide persistencia"| REP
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
| Integrante | Alias único dentro de un grupo y relación con sus horarios |
| Horario | Estado de confirmación y asociación con un integrante |
| Bloque ocupado | Día de inicio, hora de inicio y hora de fin persistidos |
| Propuesta | Día, hora de inicio, hora de fin y alias creador |

El diseño físico no se concreta en este borrador. Antes de implementar se
deberá acordar qué restricciones y políticas garantizan un alias único por
grupo, evita modificaciones ajenas y impiden propuestas fuera de un hueco
común. Las reglas importantes pueden reforzarse tanto en la capa de dominio
como en las políticas o restricciones de la base remota.

## Sincronización y operaciones principales

- Crear o buscar un grupo usa su código de invitación y retorna el nombre y
  los integrantes visibles.
- La carga de bloques usa operaciones remotas de agregar y editar. Confirmar
  el horario es una operación separada que cambia su
  estado solo después de una respuesta exitosa.
- Los dispositivos necesitarían observadores o solicitudes posteriores para
  reflejar cambios de horarios y propuestas. Como opción propuesta, Supabase podría utilizar
  suscripciones en tiempo real para notificar cambios, pero toda regla
  funcional seguirá validándose en la aplicación y con controles de servidor
  cuando corresponda.
- La solicitud de huecos recibe horarios confirmados e incompletos. El cálculo
  solo procede si todos están confirmados y procesa los bloques como segmentos
  semanales por día.
- Guardar una propuesta reutiliza los huecos recién calculados y rechaza
  valores fuera de ellos, de duración no positiva o que crucen medianoche.

## Decisiones

| Decisión | Estado | Motivo / referencia |
| --- | --- | --- |
| Frontend | Propuesta | Flutter/Dart permite una base de aplicación para distintos dispositivos |
| Persistencia remota | Propuesta | Como borrador inicial, Supabase ofrecería base remota compartida y posibilidades de autorización y tiempo real bajo plan gratuito |
| Patrón de presentación | Propuesta | MVVM separa UI, estado y coordinación asincrónica |
| Lógica de huecos | Propuesta | Casos de uso independientes permiten probar las reglas semanales y los casos límite |
| Acceso a datos | Propuesta | Repositorios aislarán el SDK de Supabase y los modelos internos |
| Autenticación personal | No definida | El MVP no define identidad real ni mecanismo de autenticación en la especificación |

Estas propuestas deben revisarse cuando el equipo acuerde el modelo físico,
las políticas de acceso y las necesidades exactas de sincronización.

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
decisión debe confirmarse al revisar los límites vigentes del plan gratuito
antes de implementarlo.

## Seguridad y privacidad en el diseño

- No solicitar ni guardar datos personales reales.
- Usar alias no personales y nombres de grupo no sensibles.
- Evitar claves privadas, secretos de administrador y cadenas de servicio en
  el repositorio, documentación o código fuente.
- Mantener datos remotos protegidos por políticas y controles de acceso.
- Mostrar siempre errores de entrada y persistencia de forma comprensible.
- No presentar operaciones remotas como completadas sin confirmación del
  servidor.

Los detalles de amenazas, políticas de acceso y pruebas de seguridad se
completarán en [seguridad](seguridad.md) antes de una implementación real.
