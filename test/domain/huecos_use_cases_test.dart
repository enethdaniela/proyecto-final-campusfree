import 'package:campusfree/domain/models/bloque_horario.dart';
import 'package:campusfree/domain/models/horario.dart';
import 'package:campusfree/domain/models/propuesta_encuentro.dart';
import 'package:campusfree/domain/models/sesion_participante.dart';
import 'package:campusfree/domain/models/usuario.dart';
import 'package:campusfree/domain/use_cases/grupo_use_cases.dart';
import 'package:campusfree/domain/use_cases/huecos_use_cases.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/memory_repositories.dart';

class RepositorioEncuentrosPrueba extends MemoryCampusRepository {
  int creaciones = 0;
  int confirmaciones = 0;
  bool rechazarCreacion = false;
  bool rechazarConfirmacion = false;

  @override
  Future<PropuestaEncuentro> crearPropuesta({
    required SesionParticipante sesion,
    required DiaSemana dia,
    required int inicio,
    required int fin,
    String? lugar,
  }) {
    creaciones++;
    if (rechazarCreacion) throw StateError('El horario cambió en el servidor.');
    return super.crearPropuesta(
      sesion: sesion,
      dia: dia,
      inicio: inicio,
      fin: fin,
      lugar: lugar,
    );
  }

  @override
  Future<PropuestaEncuentro> confirmarPropuesta({
    required SesionParticipante sesion,
    required String propuestaId,
  }) {
    confirmaciones++;
    if (rechazarConfirmacion) throw StateError('No se pudo confirmar.');
    return super.confirmarPropuesta(sesion: sesion, propuestaId: propuestaId);
  }
}

void main() {
  late RepositorioEncuentrosPrueba remoto;
  late HuecosUseCases casos;
  late SesionParticipante creador;
  late SesionParticipante invitado;
  setUp(() async {
    remoto = RepositorioEncuentrosPrueba();
    casos = HuecosUseCases(remoto);
    final grupos = GrupoUseCases(remoto, MemoryGroupRepository());
    final primero = await grupos.crearGrupo(nombre: 'Estudio', alias: 'Luna');
    final segundo = await grupos.unirseAlGrupo(
      codigoInvitacion: primero.grupo.codigoInvitacion,
      alias: 'Sol',
    );
    creador = primero.sesion;
    invitado = segundo.sesion;
    await remoto.confirmarHorario(creador);
    await remoto.confirmarHorario(invitado);
  });

  Future<PropuestaEncuentro> proponer({
    int inicio = 600,
    int fin = 630,
    String? lugar,
  }) => casos.crearPropuesta(
    sesion: creador,
    dia: DiaSemana.lunes,
    inicio: inicio,
    fin: fin,
    lugar: lugar,
  );

  test(
    'crea una propuesta pendiente dentro de los huecos y normaliza lugar',
    () async {
      final propuesta = await proponer(lugar: ' Biblioteca ');
      expect(propuesta.estado, EstadoPropuesta.pendiente);
      expect(propuesta.lugar, 'Biblioteca');
      expect(propuesta.aliasCreador, 'Luna');
      expect((await remoto.listarPropuestas(invitado)).single.id, propuesta.id);
    },
  );

  test(
    'admite lugar omitido y exactamente 30 minutos al final del día',
    () async {
      final propuesta = await proponer(inicio: 1410, fin: 1440);
      expect(propuesta.lugar, 'Por definir');
      expect(propuesta.fin, 1440);
    },
  );

  test('rechaza rangos inválidos y lugar largo antes de persistir', () async {
    for (final rango in [(600, 605), (600, 600), (1380, 60), (-1, 60)]) {
      await expectLater(
        proponer(inicio: rango.$1, fin: rango.$2),
        throwsArgumentError,
      );
    }
    await expectLater(proponer(lugar: 'a' * 61), throwsArgumentError);
    expect(remoto.creaciones, 0);
  });

  test(
    'admite los extremos semiabiertos y rechaza un minuto ocupado',
    () async {
      await remoto.agregarBloque(
        sesion: invitado,
        dia: DiaSemana.lunes,
        inicio: 630,
        fin: 690,
      );
      await proponer();
      await proponer(inicio: 690, fin: 720);
      await expectLater(proponer(inicio: 601, fin: 631), throwsStateError);
      expect(remoto.creaciones, 2);
    },
  );

  test(
    'recalcula después de editar horarios y rechaza una selección antigua',
    () async {
      final anteriores = await casos.calcularHuecos(creador);
      expect(
        anteriores.first.contiene(dia: DiaSemana.lunes, inicio: 600, fin: 630),
        isTrue,
      );
      await remoto.agregarBloque(
        sesion: invitado,
        dia: DiaSemana.lunes,
        inicio: 600,
        fin: 630,
      );
      await expectLater(proponer(), throwsStateError);
      expect(remoto.creaciones, 0);
    },
  );

  test('un horario sin confirmar bloquea la creación', () async {
    remoto.horariosPorGrupo[creador.grupoId] = [
      Horario(
        grupoId: creador.grupoId,
        usuarioId: creador.usuarioId,
        confirmado: true,
        bloques: [],
      ),
      Horario(
        grupoId: creador.grupoId,
        usuarioId: invitado.usuarioId,
        confirmado: false,
        bloques: [],
      ),
    ];
    await expectLater(proponer(), throwsStateError);
    expect(remoto.creaciones, 0);
  });

  test('una semana ocupada no ofrece ni guarda propuestas', () async {
    for (final dia in DiaSemana.values) {
      await remoto.agregarBloque(
        sesion: invitado,
        dia: dia,
        inicio: 0,
        fin: 1440,
      );
    }
    expect(await casos.calcularHuecos(creador), isEmpty);
    await expectLater(proponer(), throwsStateError);
    expect(remoto.creaciones, 0);
  });

  test('rechaza un solicitante ajeno al grupo', () async {
    final ajeno = SesionParticipante(
      grupoId: creador.grupoId,
      usuarioId: 'ajeno',
      uuid: creador.uuid,
    );
    await expectLater(casos.calcularHuecos(ajeno), throwsStateError);
  });

  test('rechaza datos de integrantes que pertenecen a otro grupo', () async {
    final grupo = await remoto.obtenerGrupo(creador);
    remoto.detallesPorGrupo[grupo.id] = (
      grupo: grupo,
      integrantes: [
        Usuario(id: creador.usuarioId, grupoId: grupo.id, alias: 'Luna'),
        Usuario(id: invitado.usuarioId, grupoId: 'otro', alias: 'Sol'),
      ],
    );
    await expectLater(casos.calcularHuecos(creador), throwsStateError);
  });

  test(
    'propaga el rechazo remoto si cambia la disponibilidad al guardar',
    () async {
      remoto.rechazarCreacion = true;
      await expectLater(
        proponer(),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'error',
            contains('cambió'),
          ),
        ),
      );
      expect(await remoto.listarPropuestas(creador), isEmpty);
    },
  );

  test(
    'confirma otro integrante y conserva al primer confirmador en reintentos',
    () async {
      final propuesta = await proponer();
      final confirmada = await casos.confirmarPropuesta(
        sesion: invitado,
        propuestaId: propuesta.id,
      );
      final tercero = await GrupoUseCases(remoto, MemoryGroupRepository())
          .unirseAlGrupo(
            codigoInvitacion: (await remoto.obtenerGrupo(creador))
                .codigoInvitacion,
            alias: 'Estrella',
          );
      final repetida = await casos.confirmarPropuesta(
        sesion: tercero.sesion,
        propuestaId: propuesta.id,
      );
      expect(confirmada.confirmadoPorId, invitado.usuarioId);
      expect(repetida.confirmadoPorId, invitado.usuarioId);
      expect(remoto.confirmaciones, 2);
    },
  );

  test('rechaza confirmar la propia y un id inexistente o vacío', () async {
    final propuesta = await proponer();
    await expectLater(
      casos.confirmarPropuesta(sesion: creador, propuestaId: propuesta.id),
      throwsStateError,
    );
    await expectLater(
      casos.confirmarPropuesta(sesion: invitado, propuestaId: 'ausente'),
      throwsStateError,
    );
    await expectLater(
      casos.confirmarPropuesta(sesion: invitado, propuestaId: ''),
      throwsArgumentError,
    );
    expect(remoto.confirmaciones, 0);
  });

  test('un fallo de confirmación conserva la propuesta pendiente', () async {
    final propuesta = await proponer();
    remoto.rechazarConfirmacion = true;
    await expectLater(
      casos.confirmarPropuesta(sesion: invitado, propuestaId: propuesta.id),
      throwsStateError,
    );
    expect(
      (await remoto.listarPropuestas(creador)).single.estado,
      EstadoPropuesta.pendiente,
    );
  });
}
