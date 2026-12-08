import 'package:campusfree/domain/models/bloque_horario.dart';
import 'package:campusfree/domain/models/horario.dart';
import 'package:campusfree/domain/models/propuesta_encuentro.dart';
import 'package:campusfree/domain/models/sesion_participante.dart';
import 'package:flutter_test/flutter_test.dart';

BloqueHorario bloque({
  int inicio = 540,
  int fin = 600,
  String usuarioId = 'u1',
}) {
  return BloqueHorario(
    id: 'b1',
    grupoId: 'g1',
    usuarioId: usuarioId,
    dia: DiaSemana.domingo,
    inicio: inicio,
    fin: fin,
  );
}

PropuestaEncuentro propuesta({
  int inicio = 540,
  int fin = 570,
  String? lugar,
  EstadoPropuesta estado = EstadoPropuesta.pendiente,
  String? confirmadoPorId,
  String? confirmadoPorAlias,
}) {
  return PropuestaEncuentro(
    id: 'p1',
    grupoId: 'g1',
    creadorId: 'u1',
    aliasCreador: 'Luna',
    dia: DiaSemana.lunes,
    inicio: inicio,
    fin: fin,
    lugar: lugar,
    estado: estado,
    confirmadoPorId: confirmadoPorId,
    confirmadoPorAlias: confirmadoPorAlias,
  );
}

void main() {
  group('RF-02 · Bloques ocupados', () {
    test('permite cruce de domingo a lunes y fin a las 24:00', () {
      expect(bloque(inicio: 1380, fin: 60).cruzaMedianoche, isTrue);
      expect(bloque(inicio: 1380, fin: 1440).cruzaMedianoche, isFalse);
    });

    test('rechaza duración cero y valores fuera de un día', () {
      expect(() => bloque(fin: 540), throwsArgumentError);
      expect(() => bloque(inicio: -1), throwsRangeError);
      expect(() => bloque(inicio: 1440), throwsRangeError);
      expect(() => bloque(fin: 1441), throwsRangeError);
    });

    test('distingue horario vacío confirmado e incompleto', () {
      for (final confirmado in [true, false]) {
        final horario = Horario(
          grupoId: 'g1',
          usuarioId: 'u1',
          confirmado: confirmado,
          bloques: [],
        );
        expect(horario.confirmado, confirmado);
        expect(horario.bloques, isEmpty);
      }
    });

    test('evita mezclar bloques de otro integrante y duplicados', () {
      expect(
        () => Horario(
          grupoId: 'g1',
          usuarioId: 'u1',
          confirmado: true,
          bloques: [bloque(usuarioId: 'u2')],
        ),
        throwsArgumentError,
      );
      expect(
        () => Horario(
          grupoId: 'g1',
          usuarioId: 'u1',
          confirmado: true,
          bloques: [bloque(), bloque()],
        ),
        throwsArgumentError,
      );
    });

    test('conserva la lista al modificarse el argumento original', () {
      final bloques = [bloque()];
      final horario = Horario(
        grupoId: 'g1',
        usuarioId: 'u1',
        confirmado: true,
        bloques: bloques,
      );
      bloques.clear();
      expect(horario.bloques, hasLength(1));
      expect(() => horario.bloques.clear(), throwsUnsupportedError);
    });
  });

  group('RF-04 · Propuestas', () {
    test('acepta exactamente 30 minutos y fin de día', () {
      expect(propuesta().fin - propuesta().inicio, 30);
      expect(propuesta(inicio: 1410, fin: 1440).fin, 1440);
    });

    test('rechaza menos de 30 minutos y encuentros que cruzan medianoche', () {
      expect(() => propuesta(fin: 545), throwsArgumentError);
      expect(() => propuesta(fin: 540), throwsArgumentError);
      expect(() => propuesta(inicio: 1380, fin: 60), throwsArgumentError);
    });

    test('normaliza lugar y respeta el límite de 60 caracteres', () {
      expect(propuesta().lugar, 'Por definir');
      expect(propuesta(lugar: '   ').lugar, 'Por definir');
      expect(propuesta(lugar: ' Biblioteca ').lugar, 'Biblioteca');
      expect(propuesta(lugar: 'a' * 60).lugar, hasLength(60));
      expect(() => propuesta(lugar: 'a' * 61), throwsArgumentError);
    });

    test('confirma con otro integrante', () {
      final confirmada = propuesta(
        estado: EstadoPropuesta.confirmada,
        confirmadoPorId: 'u2',
        confirmadoPorAlias: 'Sol',
      );
      expect(confirmada.confirmadoPorId, 'u2');
    });

    test(
      'rechaza confirmación propia, incompleta y datos de estado incompatibles',
      () {
        expect(
          () => propuesta(
            estado: EstadoPropuesta.confirmada,
            confirmadoPorId: 'u1',
            confirmadoPorAlias: 'Luna',
          ),
          throwsArgumentError,
        );
        expect(
          () => propuesta(estado: EstadoPropuesta.confirmada),
          throwsArgumentError,
        );
        expect(() => propuesta(confirmadoPorId: 'u2'), throwsArgumentError);
      },
    );
  });

  test(
    'el UUID se valida y queda fuera de la representación de depuración',
    () {
      const token = '4aa7a533-698d-4e63-9f3b-060c77827c1d';
      final sesion = SesionParticipante(
        grupoId: 'g1',
        usuarioId: 'u1',
        uuid: token,
      );
      expect(sesion.toString(), isNot(contains(token)));
      expect(
        () => SesionParticipante(grupoId: 'g1', usuarioId: 'u1', uuid: ''),
        throwsArgumentError,
      );
    },
  );
}
