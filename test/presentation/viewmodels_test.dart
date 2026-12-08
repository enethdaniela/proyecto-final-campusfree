import 'package:campusfree/domain/models/bloque_horario.dart';
import 'package:campusfree/domain/models/horario.dart';
import 'package:campusfree/domain/models/sesion_participante.dart';
import 'package:campusfree/domain/use_cases/grupo_use_cases.dart';
import 'package:campusfree/domain/use_cases/horario_use_cases.dart';
import 'package:campusfree/presentation/viewmodels/grupo_view_model.dart';
import 'package:campusfree/presentation/viewmodels/horario_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/memory_repositories.dart';

void main() {
  test(
    'el ViewModel conserva membresías del mismo grupo con alias distintos',
    () async {
      final remoto = MemoryCampusRepository();
      final viewModel = GrupoViewModel(
        GrupoUseCases(remoto, MemoryGroupRepository()),
      );

      final primera = (await viewModel.crearGrupo(
        nombre: 'Grupo',
        alias: 'Luna',
      ))!;
      final segunda = await viewModel.unirseAlGrupo(
        codigoInvitacion: primera.grupo.codigoInvitacion,
        alias: 'Sol',
      );
      final reingreso = await viewModel.unirseAlGrupo(
        codigoInvitacion: primera.grupo.codigoInvitacion,
        alias: 'Sol',
      );

      expect(viewModel.grupos, hasLength(2));
      expect(
        viewModel.grupos.map((item) => item.usuario.alias),
        containsAll(['Luna', 'Sol']),
      );
      expect(reingreso?.sesion.uuid, segunda?.sesion.uuid);
      expect(remoto.unionesSolicitadas, 1);
      viewModel.dispose();
    },
  );

  test(
    'el ViewModel de horario selecciona datos por grupo y participante',
    () async {
      final remoto = MemoryCampusRepository();
      const uuidGrupo1 = '4aa7a533-698d-4e63-9f3b-060c77827c1d';
      const uuidGrupo2 = '4aa7a533-698d-4e63-9f3b-060c77827c2d';
      final horarioGrupo1 = Horario(
        grupoId: 'group-1',
        usuarioId: 'participant-shared',
        confirmado: false,
        bloques: [
          BloqueHorario(
            id: 'block-group-1',
            grupoId: 'group-1',
            usuarioId: 'participant-shared',
            dia: DiaSemana.lunes,
            inicio: 540,
            fin: 600,
          ),
        ],
      );
      final horarioGrupo2 = Horario(
        grupoId: 'group-2',
        usuarioId: 'participant-shared',
        confirmado: true,
        bloques: [
          BloqueHorario(
            id: 'block-group-2',
            grupoId: 'group-2',
            usuarioId: 'participant-shared',
            dia: DiaSemana.martes,
            inicio: 600,
            fin: 660,
          ),
        ],
      );
      remoto.horariosPorGrupo['group-1'] = [horarioGrupo1];
      remoto.horariosPorGrupo['group-2'] = [horarioGrupo1, horarioGrupo2];
      final casosDeUso = HorarioUseCases(remoto);
      final primerViewModel = HorarioViewModel(
        casosDeUso,
        SesionParticipante(
          grupoId: 'group-1',
          usuarioId: 'participant-shared',
          uuid: uuidGrupo1,
        ),
      );
      final segundoViewModel = HorarioViewModel(
        casosDeUso,
        SesionParticipante(
          grupoId: 'group-2',
          usuarioId: 'participant-shared',
          uuid: uuidGrupo2,
        ),
      );

      await primerViewModel.cargar();
      await segundoViewModel.cargar();

      expect(primerViewModel.horario?.bloques.single.id, 'block-group-1');
      expect(segundoViewModel.horario?.bloques.single.id, 'block-group-2');
      expect(segundoViewModel.horario?.confirmado, isTrue);
      primerViewModel.dispose();
      segundoViewModel.dispose();
    },
  );

  test('aisla detalles por grupo y conserva los datos previos al fallar la recarga', () async {
    final remoto = MemoryCampusRepository();
    final casosDeUso = GrupoUseCases(remoto, MemoryGroupRepository());
    final primerGrupo = await casosDeUso.crearGrupo(
      nombre: 'Primer grupo',
      alias: 'Luna',
    );
    final segundoGrupo = await casosDeUso.crearGrupo(
      nombre: 'Segundo grupo',
      alias: 'Sol',
    );
    remoto.detallesPorGrupo[primerGrupo.grupo.id] = (
      grupo: primerGrupo.grupo,
      integrantes: [primerGrupo.usuario],
    );
    remoto.detallesPorGrupo[segundoGrupo.grupo.id] = (
      grupo: segundoGrupo.grupo,
      integrantes: [segundoGrupo.usuario],
    );
    final viewModel = GrupoViewModel(casosDeUso);

    await viewModel.cargarDetalle(primerGrupo.sesion);
    final detalleAnterior = viewModel.detallePara(primerGrupo.grupo.id);
    await viewModel.cargarDetalle(segundoGrupo.sesion);
    expect(
      viewModel.detallePara(segundoGrupo.grupo.id).grupo?.nombre,
      'Segundo grupo',
    );
    expect(
      viewModel.detallePara(primerGrupo.grupo.id).grupo?.nombre,
      'Primer grupo',
    );

    remoto.fallarListarIntegrantes = true;
    await viewModel.cargarDetalle(primerGrupo.sesion);

    final detalleFallido = viewModel.detallePara(primerGrupo.grupo.id);
    expect(detalleFallido.grupo, same(detalleAnterior.grupo));
    expect(detalleFallido.integrantes, same(detalleAnterior.integrantes));
    expect(detalleFallido.error, 'No se pudieron cargar los integrantes.');
    expect(
      viewModel.detallePara(segundoGrupo.grupo.id).grupo?.nombre,
      'Segundo grupo',
    );
    viewModel.dispose();
  });

  test(
    'el ViewModel de grupos conserva los datos y comunica el error',
    () async {
      final remoto = MemoryCampusRepository()..fallarCrearGrupo = true;
      final viewModel = GrupoViewModel(
        GrupoUseCases(remoto, MemoryGroupRepository()),
      );

      final resultado = await viewModel.crearGrupo(
        nombre: 'Grupo de estudio',
        alias: 'Luna',
      );

      expect(resultado, isNull);
      expect(viewModel.grupos, isEmpty);
      expect(viewModel.error, 'No se pudo crear el grupo.');
      viewModel.dispose();
    },
  );

  test('confirma horario vacío y mantiene confirmación al editar', () async {
    final remoto = MemoryCampusRepository();
    final local = MemoryGroupRepository();
    final guardado = await GrupoUseCases(
      remoto,
      local,
    ).crearGrupo(nombre: 'Grupo', alias: 'Luna');
    final viewModel = HorarioViewModel(
      HorarioUseCases(remoto),
      guardado.sesion,
    );

    await viewModel.cargar();
    await viewModel.confirmarHorario();
    await viewModel.agregarBloque(inicio: 1380, fin: 60);
    final bloque = viewModel.horario!.bloques.single;
    await viewModel.editarBloque(bloque: bloque, inicio: 1320, fin: 30);
    await viewModel.eliminarBloque(viewModel.horario!.bloques.single);

    expect(viewModel.horario?.confirmado, isTrue);
    expect(viewModel.horario?.bloques, isEmpty);
    viewModel.dispose();
  });

  test('un fallo remoto no reemplaza el horario confirmado', () async {
    final remoto = MemoryCampusRepository();
    final guardado = await GrupoUseCases(
      remoto,
      MemoryGroupRepository(),
    ).crearGrupo(nombre: 'Grupo', alias: 'Luna');
    final viewModel = HorarioViewModel(
      HorarioUseCases(remoto),
      guardado.sesion,
    );
    await viewModel.cargar();
    await viewModel.confirmarHorario();
    remoto.fallarAgregarBloque = true;

    await viewModel.agregarBloque(inicio: 540, fin: 600);

    expect(viewModel.horario?.confirmado, isTrue);
    expect(viewModel.horario?.bloques, isEmpty);
    expect(viewModel.error, 'No se pudo agregar el bloque.');
    viewModel.dispose();
  });
}
