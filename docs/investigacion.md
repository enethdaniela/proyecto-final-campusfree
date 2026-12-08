# Pruebas generativas del cálculo de disponibilidad

## Pregunta y aplicación

¿Qué propiedades deben conservarse al transformar horarios equivalentes?
CampusFree calcula huecos a partir de bloques semanales, solapamientos y
cruces de medianoche. Se investigó el uso de generadores reproducibles y
propiedades metamórficas para explorar combinaciones de horarios.

El método toma la idea de expresar propiedades y generar entradas del trabajo
de Claessen y Hughes sobre QuickCheck. En este proyecto se implementó con
`dart:math` y `flutter_test`, aprovechando las dependencias existentes.

## Método

El archivo `test/domain/huecos_properties_test.dart` genera 100 semanas,
con semillas de 0 a 99. Cada semana tiene tres integrantes confirmados y
36 bloques de entre 2 y 180 minutos, incluidos cruces de medianoche.
Se comprueban cuatro propiedades en cada semana.

1. Invertir el orden de integrantes y bloques conserva los huecos.
2. Repetir una ocupación con un identificador distinto conserva los huecos.
3. Dividir un bloque ocupado en dos segmentos contiguos conserva los huecos,
   incluso cuando el punto de división pertenece al día siguiente.
4. Agregar una ocupación solo puede reducir o conservar los minutos libres
   ofrecidos. Cada hueco resultante cumple el mínimo de 30 minutos.

La comparación de minutos libres permite comprobar la inclusión del conjunto
de tiempos disponibles aunque se fragmenten o desaparezcan intervalos cortos.
Complementa la referencia minuto a minuto y los ejemplos BDD del paso 3.1.

## Verificación y resultados

Ejecuta la investigación con el siguiente comando.

```sh
flutter test test/domain/huecos_properties_test.dart
```

Las cuatro pruebas pasaron en las 100 semillas, para un total de 400
comprobaciones generadas. La suite inicial de investigación sumó 61 pruebas. Después de incorporar el
paso 3.2 de `main`, la suite consolidada suma 66 pruebas.

Se hizo un experimento de mutación deliberada. El sucesor del día de la semana
se calculó temporalmente con módulo 6 en lugar de módulo 7. Las propiedades
detectaron el defecto en la propiedad de división, con semilla 6, y el
proceso devolvió un código de fallo. El código
original se restauró al terminar. La salida completa queda en
`evidencias/investigacion_mutacion.txt`.

Codex redactó el generador y las propiedades. Se verificaron los rangos
generados, las semillas y el cambio de día al dividir bloques que cruzan
medianoche. El experimento de mutación se registró como defecto deliberado
del ensayo. La revisión cruzada de la implementación corresponde a Persona A.

## Límites

Las semillas cubren una muestra finita. Los casos de grupo vacío, confirmación
incompleta y ocupación total se comprueban mediante pruebas específicas.
La reproducción de una semilla depende también de la versión de Dart, por
lo que el CI mantiene Flutter 3.47.7 y su Dart incluido.

El generador carece de reducción automática de contraejemplos. Si falla una
semilla, el mensaje identifica su número y se puede regenerar directamente
con `generarHorarios(semilla)`. El siguiente paso sería reducir los bloques
del caso fallido para obtener un ejemplo mínimo.

La verificación generativa comprueba el algoritmo de dominio. La prueba con
la base de datos real sigue pendiente por indicación del usuario.

## Fuentes consultadas

- Claessen, K. y Hughes, J. (2000). [QuickCheck, A Lightweight Tool for Random Testing of Haskell Programs](https://www.cs.tufts.edu/~nr/cs257/archive/john-hughes/quick.pdf).
- [Constructor Random y comportamiento de las semillas en Dart](https://api.dart.dev/dart-math/Random/Random.html).
- [Ejecutor de pruebas de Flutter](https://docs.flutter.dev/testing/overview).

## Implementación

La implementación está en `test/domain/huecos_properties_test.dart`.
La evidencia está en `evidencias/investigacion_mutacion.txt`. La aplicación de la investigación y sus evidencias se incorporaron en el
[commit b601644](https://github.com/enethdaniela/proyecto-final-campusfree/commit/b60164464ea9cdba4ec0b029d12d53fc5f294c1c)
del [PR #9](https://github.com/enethdaniela/proyecto-final-campusfree/pull/9).
