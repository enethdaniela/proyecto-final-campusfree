import 'dart:math';

import 'package:campusfree/domain/models/bloque_horario.dart';
import 'package:campusfree/domain/models/horario.dart';
import 'package:campusfree/domain/models/hueco_compartido.dart';
import 'package:campusfree/domain/models/usuario.dart';
import 'package:campusfree/domain/services/calculadora_huecos_compartidos.dart';
import 'package:flutter_test/flutter_test.dart';

Usuario usuario(String id) => Usuario(id: id, grupoId: 'g1', alias: id);

BloqueHorario bloque(
  int inicio,
  int fin, {
  DiaSemana dia = DiaSemana.lunes,
  String titular = 'u1',
  String? id,
}) => BloqueHorario(
  id: id ?? '${dia.index}-$inicio-$fin',
  grupoId: 'g1',
  usuarioId: titular,
  dia: dia,
  inicio: inicio,
  fin: fin,
);

Horario horario(
  String id,
  List<BloqueHorario> bloques, {
  bool confirmado = true,
}) => Horario(
  grupoId: 'g1',
  usuarioId: id,
  confirmado: confirmado,
  bloques: bloques,
);

List<(int, int)> rangos(List<HuecoCompartido> huecos, DiaSemana dia) =>
    huecos.where((h) => h.dia == dia).map((h) => (h.inicio, h.fin)).toList();

void main() {
  const calculadora = CalculadoraHuecosCompartidos();
  List<HuecoCompartido> calcular(List<Horario> horarios) =>
      calculadora.calcular(
        grupoId: 'g1',
        integrantes: [usuario('u1'), usuario('u2')],
        horarios: horarios,
      );

  test('horarios vacíos confirmados dejan siete días completos', () {
    final huecos = calcular([horario('u1', []), horario('u2', [])]);
    expect(huecos.map((h) => (h.dia, h.inicio, h.fin)), [
      for (final dia in DiaSemana.values) (dia, 0, 1440),
    ]);
    expect(() => huecos.clear(), throwsUnsupportedError);
  });

  test('ocupación completa de un integrante deja la semana sin huecos', () {
    final huecos = calcular([
      horario('u1', [
        for (final dia in DiaSemana.values) bloque(0, 1440, dia: dia),
      ]),
      horario('u2', []),
    ]);
    expect(huecos, isEmpty);
  });

  test('interseca la disponibilidad de distintos integrantes', () {
    final huecos = calcular([
      horario('u1', [bloque(540, 600)]),
      horario('u2', [bloque(660, 720, titular: 'u2')]),
    ]);
    expect(rangos(huecos, DiaSemana.lunes), [
      (0, 540),
      (600, 660),
      (720, 1440),
    ]);
  });

  test(
    'fusiona solapados, contenidos y adyacentes sin alterar los originales',
    () {
      final originales = [
        bloque(630, 660),
        bloque(570, 630),
        bloque(540, 600),
        bloque(580, 590),
      ];
      final primero = horario('u1', originales);
      final huecos = calcular([primero, horario('u2', [])]);
      expect(rangos(huecos, DiaSemana.lunes), [(0, 540), (660, 1440)]);
      expect(primero.bloques.map((b) => b.inicio), [630, 570, 540, 580]);
      expect(originales, hasLength(4));
    },
  );

  test('filtra huecos de cinco y 29 minutos e incluye exactamente 30', () {
    final huecos = calcular([
      horario('u1', [bloque(5, 100), bloque(129, 200), bloque(230, 1440)]),
      horario('u2', []),
    ]);
    expect(rangos(huecos, DiaSemana.lunes), [(200, 230)]);
  });

  test('incluye 30 minutos al inicio y al final del día', () {
    final huecos = calcular([
      horario('u1', [bloque(30, 1410)]),
      horario('u2', []),
    ]);
    expect(rangos(huecos, DiaSemana.lunes), [(0, 30), (1410, 1440)]);
  });

  test('divide el cruce del martes al miércoles', () {
    final huecos = calcular([
      horario('u1', [bloque(1380, 60, dia: DiaSemana.martes)]),
      horario('u2', []),
    ]);
    expect(rangos(huecos, DiaSemana.martes), [(0, 1380)]);
    expect(rangos(huecos, DiaSemana.miercoles), [(60, 1440)]);
  });

  test('envuelve domingo a lunes y fusiona la ocupación del lunes', () {
    final huecos = calcular([
      horario('u1', [bloque(1380, 60, dia: DiaSemana.domingo)]),
      horario('u2', [bloque(30, 90, titular: 'u2')]),
    ]);
    expect(rangos(huecos, DiaSemana.domingo), [(0, 1380)]);
    expect(rangos(huecos, DiaSemana.lunes), [(90, 1440)]);
  });

  test('terminar a las 00:00 deja el siguiente día completamente libre', () {
    final huecos = calcular([
      horario('u1', [bloque(1380, 0)]),
      horario('u2', []),
    ]);
    expect(rangos(huecos, DiaSemana.lunes), [(0, 1380)]);
    expect(rangos(huecos, DiaSemana.martes), [(0, 1440)]);
  });

  test('los bloques contiguos de miembros distintos cubren el día', () {
    final huecos = calcular([
      horario('u1', [bloque(0, 600)]),
      horario('u2', [bloque(600, 1440, titular: 'u2')]),
    ]);
    expect(rangos(huecos, DiaSemana.lunes), isEmpty);
  });

  test('informa el alias cuyo horario falta o está sin confirmar', () {
    for (final horarios in [
      [horario('u1', [])],
      [
        horario('u1', []),
        horario('u2', [bloque(60, 90, titular: 'u2')], confirmado: false),
      ],
    ]) {
      expect(
        () => calcular(horarios),
        throwsA(
          isA<StateError>().having((e) => e.message, 'alias', contains('u2')),
        ),
      );
    }
  });

  test('rechaza grupo vacío, integrantes duplicados y datos ajenos', () {
    expect(
      () => calculadora.calcular(grupoId: 'g1', integrantes: [], horarios: []),
      throwsStateError,
    );
    expect(
      () => calculadora.calcular(
        grupoId: 'g1',
        integrantes: [usuario('u1'), usuario('u1')],
        horarios: [horario('u1', [])],
      ),
      throwsStateError,
    );
    expect(
      () => calcular([horario('u1', []), horario('u1', []), horario('u2', [])]),
      throwsStateError,
    );
    expect(
      () => calcular([
        horario('u1', []),
        horario('u2', []),
        horario('ajeno', []),
      ]),
      throwsStateError,
    );
    expect(
      () => calcular([
        horario('u1', []),
        Horario(
          grupoId: 'otro',
          usuarioId: 'u2',
          confirmado: true,
          bloques: [],
        ),
      ]),
      throwsStateError,
    );
  });

  test('coincide con una referencia minuto a minuto en horarios variados', () {
    final random = Random(312);
    for (var caso = 0; caso < 30; caso++) {
      final horarios = <Horario>[];
      final ocupado = List.filled(7 * 1440, false);
      for (final id in ['u1', 'u2']) {
        final bloques = <BloqueHorario>[];
        for (var numero = 0; numero < 8; numero++) {
          final dia = DiaSemana.values[random.nextInt(7)];
          final inicio = random.nextInt(1440);
          var fin = random.nextInt(1441);
          if (inicio == fin) fin = (fin + 1) % 1440;
          bloques.add(
            bloque(inicio, fin, dia: dia, titular: id, id: '$numero'),
          );
          final duracion = fin > inicio ? fin - inicio : 1440 - inicio + fin;
          for (var minuto = 0; minuto < duracion; minuto++) {
            ocupado[(dia.index * 1440 + inicio + minuto) % ocupado.length] =
                true;
          }
        }
        horarios.add(horario(id, bloques));
      }
      final esperados = <(int, int, int)>[];
      for (var dia = 0; dia < 7; dia++) {
        var inicio = 0;
        for (var minuto = 0; minuto <= 1440; minuto++) {
          if (minuto == 1440 || ocupado[dia * 1440 + minuto]) {
            if (minuto - inicio >= 30) esperados.add((dia, inicio, minuto));
            inicio = minuto + 1;
          }
        }
      }
      expect(
        calcular(horarios).map((h) => (h.dia.index, h.inicio, h.fin)),
        esperados,
        reason: 'Caso $caso',
      );
    }
  });
}
