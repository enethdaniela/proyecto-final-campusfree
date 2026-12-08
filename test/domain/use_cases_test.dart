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
        expect(local.grupos[guardado.usuario.id], same(guardado));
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

      expect(
        await local.obtenerSesion(
          grupoId: guardado.grupo.id,
          participanteId: guardado.usuario.id,
        ),
        guardado.sesion,
      );
      expect(
        (await casosDeUso.listarGruposLocales()).single.grupo.id,
        'group-1',
      );
    });

    test(
      'reingresar con el alias local reutiliza la sesión sin otra unión',
      () async {
        final remoto = MemoryCampusRepository();
        final local = MemoryGroupRepository();
        final casosDeUso = GrupoUseCases(remoto, local);
        final original = await casosDeUso.crearGrupo(
          nombre: 'Grupo',
          alias: 'Luna',
        );
        final uuidsGenerados = local.uuidCount;

        final reingreso = await casosDeUso.unirseAlGrupo(
          codigoInvitacion: original.grupo.codigoInvitacion,
          alias: original.usuario.alias,
        );

        expect(reingreso.sesion.uuid, original.sesion.uuid);
        expect(local.uuidCount, uuidsGenerados);
        expect(remoto.unionesSolicitadas, 0);
      },
    );

    test(
      'otro alias del mismo grupo conserva ambas membresías locales',
      () async {
        final remoto = MemoryCampusRepository();
        final local = MemoryGroupRepository();
        final casosDeUso = GrupoUseCases(remoto, local);
        final primera = await casosDeUso.crearGrupo(
          nombre: 'Grupo',
          alias: 'Luna',
        );

        final segunda = await casosDeUso.unirseAlGrupo(
          codigoInvitacion: primera.grupo.codigoInvitacion,
          alias: 'Sol',
        );

        expect(segunda.grupo.id, primera.grupo.id);
        expect(segunda.usuario.id, isNot(primera.usuario.id));
        expect(segunda.sesion.uuid, isNot(primera.sesion.uuid));
        expect((await casosDeUso.listarGruposLocales()), hasLength(2));
        expect(
          await local.obtenerSesion(
            grupoId: primera.grupo.id,
            participanteId: primera.usuario.id,
          ),
          primera.sesion,
        );
        expect(remoto.unionesSolicitadas, 1);
      },
    );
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
