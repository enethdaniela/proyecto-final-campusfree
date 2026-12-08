import 'package:campusfree/domain/use_cases/grupo_use_cases.dart';
import 'package:campusfree/domain/use_cases/huecos_use_cases.dart';
import 'package:campusfree/presentation/viewmodels/huecos_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/memory_repositories.dart';

void main() {
  test(
    'carga huecos, crea propuesta y permite confirmarla a otro integrante',
    () async {
      final remoto = MemoryCampusRepository();
      final grupos = GrupoUseCases(remoto, MemoryGroupRepository());
      final creador = await grupos.crearGrupo(
        nombre: 'Grupo de estudio',
        alias: 'Luna',
      );
      final integrante = await grupos.unirseAlGrupo(
        codigoInvitacion: creador.grupo.codigoInvitacion,
        alias: 'Sol',
      );
      await remoto.confirmarHorario(creador.sesion);
      await remoto.confirmarHorario(integrante.sesion);

      final creadorViewModel = HuecosViewModel(
        HuecosUseCases(remoto),
        creador.sesion,
      );
      await creadorViewModel.cargar();

      expect(creadorViewModel.huecos, isNotEmpty);
      expect(creadorViewModel.error, isNull);
      await creadorViewModel.crearPropuesta(
        inicio: 600,
        fin: 630,
        lugar: ' Biblioteca ',
      );
      final propuesta = creadorViewModel.propuestas.single;
      expect(propuesta.lugar, 'Biblioteca');
      expect(creadorViewModel.puedeConfirmar(propuesta), isFalse);

      final integranteViewModel = HuecosViewModel(
        HuecosUseCases(remoto),
        integrante.sesion,
      );
      await integranteViewModel.cargar();
      expect(integranteViewModel.puedeConfirmar(propuesta), isTrue);
      await integranteViewModel.confirmarPropuesta(propuesta.id);

      expect(integranteViewModel.propuestas.single.confirmadoPorAlias, 'Sol');
      expect(integranteViewModel.error, isNull);
      creadorViewModel.dispose();
      integranteViewModel.dispose();
    },
  );
}
