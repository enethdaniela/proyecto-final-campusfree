import 'package:campusfree/domain/use_cases/grupo_use_cases.dart';
import 'package:campusfree/domain/use_cases/horario_use_cases.dart';
import 'package:campusfree/presentation/viewmodels/grupo_view_model.dart';
import 'package:campusfree/presentation/viewmodels/horario_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/memory_repositories.dart';

void main() {
  test(
    'el ViewModel conserva grupo e integrantes si falla una recarga',
    () async {
      final remoto = MemoryCampusRepository();
      final guardado = await GrupoUseCases(
        remoto,
        MemoryGroupRepository(),
      ).crearGrupo(nombre: 'Grupo', alias: 'Luna');
      final viewModel = GrupoViewModel(
        GrupoUseCases(remoto, MemoryGroupRepository()),
      );

      await viewModel.cargarDetalle(guardado.sesion);
      final grupoAnterior = viewModel.grupo;
      final integrantesAnteriores = viewModel.integrantes;
      remoto.fallarListarIntegrantes = true;

      await viewModel.cargarDetalle(guardado.sesion);

      expect(viewModel.grupo, same(grupoAnterior));
      expect(viewModel.integrantes, same(integrantesAnteriores));
      expect(viewModel.error, 'No se pudieron cargar los integrantes.');
      viewModel.dispose();
    },
  );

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
