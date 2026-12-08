# Datos y contrato de persistencia

El paso 2.1 define modelos y la interfaz `RepositorioCampus`. La implementación
de Supabase y sus migraciones corresponden al paso 2.2. El código de dominio
está en `lib/domain/` y usa Dart independiente del SDK de persistencia.

## Representación

| Modelo | Datos |
| --- | --- |
| `Grupo` | `id`, `nombre`, `codigoInvitacion` |
| `Usuario` | `id` de participante, `grupoId`, `alias` |
| `Horario` | `grupoId`, `usuarioId`, `confirmado`, lista inmutable de bloques |
| `BloqueHorario` | `id`, `grupoId`, `usuarioId`, `dia`, `inicio`, `fin` |
| `PropuestaEncuentro` | Identificadores de propuesta, grupo y creador, alias creador, día, inicio, fin, lugar, estado, identificador y alias del confirmador |
| `SesionParticipante` | Grupo, participante y UUID v4 generado en el dispositivo |

`Usuario` representa una membresía del grupo. Una persona que se une a dos
grupos tiene dos membresías. El hash del UUID pertenece al almacenamiento
privado del servidor y queda fuera del modelo público de usuario.

Los días se representan por `DiaSemana`, de lunes a domingo. Las horas son
minutos de reloj desde las 00:00 en la zona horaria común del grupo.
`inicio` admite 0–1439 y `fin` admite 0–1440, donde 1440 expresa el
final del día. Los intervalos son semiabiertos `[inicio, fin)`.
Un bloque ocupado puede cruzar al día siguiente, incluido domingo a lunes.
La división semanal y el cálculo de huecos corresponden al paso 3.1.

Un horario vacío puede estar confirmado o incompleto. Quitar el último bloque
conserva su estado de confirmación. Se rechazan bloques de otro grupo o
integrante y los identificadores repetidos en un horario.

Los huecos presentados y las propuestas duran al menos 30 minutos.
Una propuesta pertenece a un único día. Su lugar se recorta y admite hasta
60 caracteres Unicode, contados por puntos de código. Un lugar omitido o vacío
se guarda como `Por definir`. La pertenencia del intervalo a un hueco común
se verifica con el estado actual de todos los horarios.

## Operaciones asíncronas

Los métodos de la interfaz retornan `Future`. La implementación completa la
operación después de recibir confirmación del servidor. Los errores remotos
se propagan al caso de uso para que el ViewModel mantenga el estado previo y
muestre el fallo.

| Método | Entrada | Resultado |
| --- | --- | --- |
| `crearGrupo` | Nombre, alias, UUID local | Registro `Membresia` con grupo y usuario |
| `unirseAlGrupo` | Código de invitación, alias, UUID local | Registro `Membresia` |
| `obtenerGrupo` | Sesión | Grupo |
| `listarIntegrantes` | Sesión | Usuarios del grupo |
| `obtenerHorarios` | Sesión | Horarios con bloques y confirmación |
| `listarPropuestas` | Sesión | Propuestas del grupo |
| `agregarBloque` | Sesión, día, inicio, fin | Bloque con identificador del servidor |
| `editarBloque` | Sesión, id de bloque, día, inicio, fin | Bloque actualizado |
| `eliminarBloque` | Sesión, id de bloque | Confirmación de eliminación |
| `confirmarHorario` | Sesión | Horario confirmado |
| `crearPropuesta` | Sesión, día, inicio, fin, lugar opcional | Propuesta pendiente |
| `confirmarPropuesta` | Sesión, id de propuesta | Propuesta confirmada |

## Autorización y concurrencia del servidor

Crear el grupo y registrar al fundador se ejecuta en una única RPC atómica.
Unirse a un grupo valida el código y la unicidad del alias. El dispositivo
genera un UUID v4 y conserva el original localmente. La RPC guarda su hash
asociado al participante y devuelve los identificadores que permiten construir
`SesionParticipante`.

Todas las escrituras usan RPC de PostgreSQL, con validación remota de la
sesión y la pertenencia del recurso al grupo. RLS bloquea escrituras directas
sobre `groups`, `participants`, `time_blocks` y `proposals`. Las lecturas
también limitan los resultados al grupo autorizado y excluyen UUID y hashes.
La implementación evita incluirlos en respuestas y registros de depuración.

El servidor deriva el creador de la sesión, comprueba la disponibilidad actual
y el mínimo de 30 minutos antes de guardar la propuesta. La creación y la
validación de disponibilidad deben compartir una transacción que se coordine
con las modificaciones de horarios del grupo.

Confirmar una propuesta comprueba en la misma operación que sigue pendiente
y que el solicitante pertenece al grupo y difiere del creador. La actualización
de estado y confirmador es atómica. Si ya se confirmó, se conserva al primer
confirmador y se devuelve el estado vigente. Un reintento obtiene así el mismo
resultado y dos confirmaciones simultáneas conservan la primera.

## Dependencias verificadas

El esqueleto usa Flutter 3.47.7 y las bibliotecas de su SDK. `flutter_lints`
6.0.0 aporta las reglas recomendadas, con comprobación estricta de tipos,
inferencias y futuros. Las versiones resueltas quedan en `pubspec.lock`.

- [Versión de Flutter utilizada](https://github.com/flutter/flutter/releases/tag/3.47.7)
- [flutter_lints y licencia BSD-3-Clause](https://pub.dev/packages/flutter_lints)
- [Configuración del análisis estático de Dart](https://dart.dev/tools/analysis)
