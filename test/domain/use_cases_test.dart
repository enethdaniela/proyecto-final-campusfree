import 'package:campusfree/domain/models/bloque_horario.dart';
import 'package:campusfree/domain/use_cases/grupo_use_cases.dart';
import 'package:campusfree/domain/use_cases/horario_use_cases.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/memory_repositories.dart';

void main() {
  group('Casos de uso de grupos', () {
    test(
      'crea y persiste la membresía local tras confirmar el repositorio',
      () async {
        final remoto = MemoryCampusRepository();
        final local = MemoryGroupRepository();
        final casosDeUso = GrupoUseCases(remoto, local);

        final guardado = await casosDeUso.crearGrupo(
          nombre: '  Estudio  ',
          alias: '  Sol  ',
        );

        expect(guardado.grupo.nombre, 'Estudio');
        expect(guardado.usuario.alias, 'Sol');
        expect(guardado.sesion.uuid, matches(RegExp(r'^[0-9a-f-]{36}$')));
        expect(local.grupos[guardado.grupo.id], same(guardado));
      },
    );

    test('rechaza alias vacío antes de llamar al repositorio', () async {
      final casosDeUso = GrupoUseCases(
        MemoryCampusRepository(),
        MemoryGroupRepository(),
      );

      await expectLater(
        casosDeUso.crearGrupo(nombre: 'Grupo', alias: ' '),
        throwsArgumentError,
      );
    });

    test('se une por código y guarda la sesión recibida', () async {
      final remoto = MemoryCampusRepository();
      final local = MemoryGroupRepository();
      final casosDeUso = GrupoUseCases(remoto, local);

      final guardado = await casosDeUso.unirseAlGrupo(
        codigoInvitacion: 'ABC12345',
        alias: 'Sol',
      );

      expect(await local.obtenerSesion(guardado.grupo.id), guardado.sesion);
      expect(
        (await casosDeUso.listarGruposLocales()).single.grupo.id,
        'group-1',
      );
    });
  });

  group('Casos de uso de horarios', () {
    test('acepta cruce de medianoche y rechaza duración cero', () async {
      final remoto = MemoryCampusRepository();
      final casosDeUso = HorarioUseCases(remoto);
      final sesion = (await GrupoUseCases(
        remoto,
        MemoryGroupRepository(),
      ).crearGrupo(nombre: 'Grupo', alias: 'Nube')).sesion;

      final bloque = await casosDeUso.agregarBloque(
        sesion: sesion,
        dia: DiaSemana.lunes,
        inicio: 1380,
        fin: 60,
      );

      expect(bloque.cruzaMedianoche, isTrue);
      expect(
        () => casosDeUso.agregarBloque(
          sesion: sesion,
          dia: DiaSemana.lunes,
          inicio: 600,
          fin: 600,
        ),
        throwsArgumentError,
      );
    });
  });
}
