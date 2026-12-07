# Propuesta CampusFree

## Problema y usuarios

Estudiantes, amistades y grupos pequeños suelen intercambiar y comparar
horarios manualmente para estudiar o reunirse. Coordinarse toma tiempo y es
fácil pasar por alto un intervalo compartido. CampusFree simplifica esa
coordinación sin exigir identidades reales ni servicios de pago.

## Alcance del MVP y recorrido

El MVP se limita a crear o unirse a un grupo, registrar bloques ocupados de
la semana, calcular huecos libres compartidos y proponer un encuentro. El
recorrido de una persona usuaria será:

1. **Crear:** quien organiza ingresa el nombre del grupo y su alias de
   participante; CampusFree crea el grupo y muestra un código para compartir.
2. **Unirse:** las demás personas ingresan el código y eligen un alias único
   en ese grupo. El nombre del grupo identifica el espacio y se muestra a
   sus integrantes; el alias identifica quién carga un horario o propone un
   encuentro.
3. **Cargar horarios:** cada persona agrega o edita bloques ocupados de lunes
   a domingo y confirma que terminó. Se usa una zona horaria común. Los
   bloques que cruzan medianoche se dividen entre los dos días; los que se
   solapan o son contiguos se tratan como ocupación continua. Un horario
   confirmado sin bloques significa disponibilidad toda la semana; uno no
   confirmado está incompleto.
4. **Encontrar un hueco:** tras confirmar todos, CampusFree calcula cuándo
   todas las personas están libres. Si no hay intervalos, lo comunica y no
   ofrece un encuentro.
5. **Proponer:** una persona elige un bloque de duración positiva dentro de
   un intervalo común del mismo día. La propuesta queda asociada a su alias
   y visible para los integrantes del grupo.

## Compartición, privacidad y restricciones

El MVP requiere persistencia en la nube dentro de un plan gratuito, por
ejemplo Firebase o Supabase; el proveedor concreto queda por acordar. El
código permite unirse desde otro dispositivo y sincroniza el grupo, sus
bloques horarios y propuestas. El almacenamiento solo local no basta para
unirse con código desde otro dispositivo ni para que los integrantes vean
los mismos horarios y propuestas. La aplicación no debe generar cargos ni
depender de un plan de pago.

No se solicitan nombres legales, correos, teléfonos ni otros datos personales
reales. Se usan el nombre del grupo, alias no personales y el código de
invitación. El MVP no incluye chat, notificaciones, votaciones,
sincronización con calendarios ni reservas de espacios.

## Criterios de éxito de la entrega

La entrega será exitosa cuando dos o más dispositivos puedan unirse al mismo
grupo y ver sincronizados horarios y propuestas; el cálculo respete horarios
vacíos confirmados e incompletos y bloques solapados, contiguos o que cruzan
medianoche; y solo se guarden propuestas dentro de huecos comunes. El flujo
debe persistir en la nube sin costo y completarse sin datos personales reales.
