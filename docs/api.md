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

La migración `supabase/migrations/20261207220000_campusfree_schema.sql` crea
las cuatro tablas protegidas y las doce funciones descritas en este contrato.
Las lecturas también validan la sesión del integrante; ninguna función incluye
el UUID ni su hash en sus respuestas. El acceso a las tablas se realiza
exclusivamente desde las RPC `SECURITY DEFINER`.
Las funciones son `crear_grupo_con_creador`, `unirse_grupo`, `agregar_bloque`,
`editar_bloque`, `eliminar_bloque`, `confirmar_horario`, `crear_propuesta`,
`confirmar_propuesta`, `obtener_grupo`, `listar_integrantes`,
`obtener_horarios` y `listar_propuestas`.

## Dependencias verificadas

La aplicación usa Flutter 3.47.7 y Dart 3.13.5. `supabase_flutter` permite
invocar las RPC en Flutter Web y otras plataformas; `shared_preferences`
aporta `SharedPreferencesAsync` para recuperar las sesiones en cada lectura;
`uuid` genera tokens v4 criptográficamente aleatorios en el dispositivo. Las
versiones publicadas consultadas son `supabase_flutter` 2.18.3,
`shared_preferences` 2.5.6 y `uuid` 4.6.0; sus restricciones de SDK admiten
Dart 3.13.5 y Flutter Web. Los dos primeros paquetes se publican bajo licencia
MIT/BSD-3-Clause respectivamente y `uuid` bajo MIT. `flutter_lints` 6.0.0
aporta las reglas recomendadas, con comprobación estricta de tipos,
inferencias y futuros. Las versiones resueltas quedan en `pubspec.lock`.

- [Versión de Flutter utilizada](https://github.com/flutter/flutter/releases/tag/3.47.7)
- [supabase_flutter, licencia MIT y documentación](https://pub.dev/packages/supabase_flutter)
- [shared_preferences, licencia BSD-3-Clause y documentación](https://pub.dev/packages/shared_preferences)
- [uuid, licencia MIT y documentación](https://pub.dev/packages/uuid)
- [flutter_lints y licencia BSD-3-Clause](https://pub.dev/packages/flutter_lints)
- [Configuración del análisis estático de Dart](https://dart.dev/tools/analysis)

## Configuración de Supabase

La aplicación obtiene `SUPABASE_URL` y `SUPABASE_ANON_KEY` de constantes de
compilación. Para desarrollo local, pasa ambas variables sin guardar
credenciales en el repositorio:

```shell
flutter run -d chrome --dart-define-from-file=.env
flutter build web --dart-define-from-file=.env
```

`.env.example` contiene únicamente valores vacíos y el archivo `.env` local
está excluido de Git. Sin configuración, las pantallas siguen mostrando los
grupos guardados localmente y las operaciones remotas explican que falta
configurar Supabase.

## Motor de huecos y encuentros del paso 3.1

`CalculadoraHuecosCompartidos.calcular` recibe el grupo, sus integrantes y
los horarios. Verifica que haya un horario confirmado por integrante. Si
falta alguno, informa su alias. Rechaza grupos ajenos, horarios duplicados
y registros de integrantes desconocidos para evitar calcular con una carga
parcial o inconsistente.

El algoritmo divide cada cruce de medianoche en dos segmentos y envuelve el
domingo hacia el lunes. Por día ordena las ocupaciones y avanza un cursor
hasta el extremo ocupado más lejano. Los intervalos que quedan antes o
después de las ocupaciones son los huecos comunes. Esto equivale al
complemento de la unión de los bloques de todos los integrantes. Se filtran
los intervalos menores de 30 minutos. El resultado es una lista inmutable de
`HuecoCompartido`, ordenada de lunes a domingo y por hora. Los horarios
originales conservan sus bloques. El costo es O(B log B), con B bloques.

`HuecosUseCases` es el punto de entrada para la pantalla del paso 3.2.

- `calcularHuecos(sesion)` consulta integrantes y horarios actuales y devuelve
  los huecos compartidos o un error de horario incompleto.
- `crearPropuesta` recibe sesión, día, inicio, fin y lugar opcional. Reutiliza
  las validaciones de `PropuestaEncuentro`, normaliza el lugar y recalcula
  antes de enviar la escritura al repositorio.
- `confirmarPropuesta` recibe sesión e identificador, comprueba que la
  propuesta pertenezca al grupo y que el solicitante difiera del creador.
  Delega a la RPC la validación de sesión y la confirmación atómica.

La comprobación local de disponibilidad es previa al guardado. Si los
horarios cambian mientras se procesa la solicitud, la RPC vuelve a validar
la disponibilidad bajo el bloqueo del grupo y puede rechazarla. Los fallos
del repositorio se propagan al ViewModel. Reintentar una confirmación devuelve
el resultado conservado por la RPC con el primer confirmador.

La disponibilidad del encuentro se comprueba al crear la propuesta.
Confirmar registra la aceptación de otro integrante sobre el rango propuesto.
Si un horario cambia después de crearla, la propuesta puede confirmarse con
su rango original.

Las pruebas comparan también el algoritmo con una referencia independiente
minuto a minuto en 30 semanas generadas con semilla fija. Las pruebas de
casos de uso emplean repositorios de memoria. La comprobación contra Supabase
real queda pendiente por indicación del usuario.
