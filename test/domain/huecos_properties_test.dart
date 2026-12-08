import 'dart:math';

import 'package:campusfree/domain/models/bloque_horario.dart';
import 'package:campusfree/domain/models/horario.dart';
import 'package:campusfree/domain/models/hueco_compartido.dart';
import 'package:campusfree/domain/models/usuario.dart';
import 'package:campusfree/domain/services/calculadora_huecos_compartidos.dart';
import 'package:flutter_test/flutter_test.dart';

List<Horario> generarHorarios(int semilla) {
  final random = Random(semilla);
  return [
    for (final usuario in ['luna', 'sol', 'estrella'])
      Horario(
        grupoId: 'grupo',
        usuarioId: usuario,
        confirmado: true,
        bloques: [
          for (var indice = 0; indice < 12; indice++)
            generarBloque(random, usuario, indice),
        ],
      ),
  ];
}

BloqueHorario generarBloque(Random random, String usuario, int indice) {
  final inicio = random.nextInt(1440);
  final duracion = random.nextInt(179) + 2;
  return BloqueHorario(
    id: '$usuario-$indice',
    grupoId: 'grupo',
    usuarioId: usuario,
    dia: DiaSemana.values[random.nextInt(7)],
    inicio: inicio,
    fin: (inicio + duracion) % 1440,
  );
}

List<HuecoCompartido> calcular(List<Horario> horarios) =>
    const CalculadoraHuecosCompartidos().calcular(
      grupoId: 'grupo',
      integrantes: [
        for (final horario in horarios)
          Usuario(
            id: horario.usuarioId,
            grupoId: 'grupo',
            alias: horario.usuarioId,
          ),
      ],
      horarios: horarios,
    );

List<(int, int, int)> rangos(List<HuecoCompartido> huecos) =>
    huecos.map((hueco) => (hueco.dia.index, hueco.inicio, hueco.fin)).toList();

Horario reemplazarBloques(Horario horario, List<BloqueHorario> bloques) =>
    Horario(
      grupoId: horario.grupoId,
      usuarioId: horario.usuarioId,
      confirmado: horario.confirmado,
      bloques: bloques,
    );

BloqueHorario copiarBloque(
  BloqueHorario bloque, {
  required String id,
  required int inicio,
  required int fin,
}) => BloqueHorario(
  id: id,
  grupoId: bloque.grupoId,
  usuarioId: bloque.usuarioId,
  dia: bloque.dia,
  inicio: inicio,
  fin: fin,
);

void main() {
  test('permutar integrantes y bloques conserva la disponibilidad', () {
    for (var semilla = 0; semilla < 100; semilla++) {
      final originales = generarHorarios(semilla);
      final permutados = [
        for (final horario in originales.reversed)
          reemplazarBloques(horario, horario.bloques.reversed.toList()),
      ];
      expect(
        rangos(calcular(permutados)),
        rangos(calcular(originales)),
        reason: 'Semilla $semilla',
      );
    }
  });

  test('repetir una ocupación con otro id conserva los huecos', () {
    for (var semilla = 0; semilla < 100; semilla++) {
      final originales = generarHorarios(semilla);
      final duplicados = [
        for (final horario in originales)
          reemplazarBloques(horario, [
            ...horario.bloques,
            for (final bloque in horario.bloques)
              copiarBloque(
                bloque,
                id: '${bloque.id}-duplicado',
                inicio: bloque.inicio,
                fin: bloque.fin,
              ),
          ]),
      ];
      expect(
        rangos(calcular(duplicados)),
        rangos(calcular(originales)),
        reason: 'Semilla $semilla',
      );
    }
  });

  test('partir una ocupación en dos bloques contiguos conserva los huecos', () {
    for (var semilla = 0; semilla < 100; semilla++) {
      final originales = generarHorarios(semilla);
      final partidos = [
        for (final horario in originales)
          reemplazarBloques(horario, [
            for (final bloque in horario.bloques) ...dividirBloque(bloque),
          ]),
      ];
      expect(
        rangos(calcular(partidos)),
        rangos(calcular(originales)),
        reason: 'Semilla $semilla',
      );
    }
  });

  test(
    'agregar ocupaciones reduce o conserva los minutos libres ofrecidos',
    () {
      for (var semilla = 0; semilla < 100; semilla++) {
        final originales = generarHorarios(semilla);
        final minutosOriginales = minutosLibres(calcular(originales));
        final primerHorario = originales.first;
        final conOcupacion = [
          reemplazarBloques(primerHorario, [
            ...primerHorario.bloques,
            BloqueHorario(
              id: 'ocupacion-adicional',
              grupoId: 'grupo',
              usuarioId: primerHorario.usuarioId,
              dia: DiaSemana.miercoles,
              inicio: 540,
              fin: 1020,
            ),
          ]),
          ...originales.skip(1),
        ];
        final huecos = calcular(conOcupacion);
        expect(
          minutosLibres(huecos).difference(minutosOriginales),
          isEmpty,
          reason: 'Semilla $semilla',
        );
        for (final hueco in huecos) {
          expect(hueco.duracion, greaterThanOrEqualTo(30));
        }
      }
    },
  );
}

List<BloqueHorario> dividirBloque(BloqueHorario bloque) {
  final duracion = bloque.fin > bloque.inicio
      ? bloque.fin - bloque.inicio
      : 1440 - bloque.inicio + bloque.fin;
  final mitad = (bloque.inicio + duracion ~/ 2) % 1440;
  final diaSegundaMitad = mitad < bloque.inicio
      ? DiaSemana.values[(bloque.dia.index + 1) % 7]
      : bloque.dia;
  return [
    copiarBloque(
      bloque,
      id: '${bloque.id}-primero',
      inicio: bloque.inicio,
      fin: mitad == 0 ? 1440 : mitad,
    ),
    BloqueHorario(
      id: '${bloque.id}-segundo',
      grupoId: bloque.grupoId,
      usuarioId: bloque.usuarioId,
      dia: diaSegundaMitad,
      inicio: mitad,
      fin: bloque.fin,
    ),
  ];
}

Set<int> minutosLibres(List<HuecoCompartido> huecos) => {
  for (final hueco in huecos)
    for (var minuto = hueco.inicio; minuto < hueco.fin; minuto++)
      hueco.dia.index * 1440 + minuto,
};
