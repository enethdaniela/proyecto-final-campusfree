import 'dart:convert';

import 'package:campusfree/data/local/repositorio_grupos_locales.dart';
import 'package:campusfree/domain/models/grupo.dart';
import 'package:campusfree/domain/models/grupo_guardado.dart';
import 'package:campusfree/domain/models/sesion_participante.dart';
import 'package:campusfree/domain/models/usuario.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'almacena miembros distintos del mismo grupo sin mezclar sesiones',
    () async {
      final repositorio = RepositorioGruposLocales(
        preferencias: _PreferenciasEnMemoria(),
      );
      final luna = _crearMembresia(
        participantId: 'participant-luna',
        alias: 'Luna',
        token: '4aa7a533-698d-4e63-9f3b-060c77827c1d',
      );
      final sol = _crearMembresia(
        participantId: 'participant-sol',
        alias: 'Sol',
        token: '4aa7a533-698d-4e63-9f3b-060c77827c2d',
      );

      await repositorio.guardar(luna);
      await repositorio.guardar(sol);

      final guardados = await repositorio.listar();
      expect(guardados, hasLength(2));
      expect(
        (await repositorio.obtenerPorCodigoYAlias(
          codigoInvitacion: ' grupo01 ',
          alias: 'Luna',
        ))?.sesion.uuid,
        luna.sesion.uuid,
      );
      expect(
        (await repositorio.obtenerPorCodigoYAlias(
          codigoInvitacion: 'GRUPO01',
          alias: 'Sol',
        ))?.sesion.uuid,
        sol.sesion.uuid,
      );
    },
  );

  test('rechaza sustituir el UUID de una membresía guardada', () async {
    final repositorio = RepositorioGruposLocales(
      preferencias: _PreferenciasEnMemoria(),
    );
    final membresia = _crearMembresia(
      participantId: 'participant-luna',
      alias: 'Luna',
      token: '4aa7a533-698d-4e63-9f3b-060c77827c1d',
    );
    await repositorio.guardar(membresia);

    await expectLater(
      repositorio.guardar(
        _crearMembresia(
          participantId: 'participant-luna',
          alias: 'Luna',
          token: '4aa7a533-698d-4e63-9f3b-060c77827c2d',
        ),
      ),
      throwsA(isA<StateError>()),
    );

    expect(
      (await repositorio.listar()).single.sesion.uuid,
      membresia.sesion.uuid,
    );
  });

  test(
    'conserva credenciales de registros locales del formato anterior',
    () async {
      final membresia = _crearMembresia(
        participantId: 'participant-luna',
        alias: 'Luna',
        token: '4aa7a533-698d-4e63-9f3b-060c77827c1d',
      );
      final preferencias = _PreferenciasEnMemoria({
        'campusfree.grupos': ['group-1'],
        'campusfree.grupo.group-1': jsonEncode({
          'grupo': {
            'id': membresia.grupo.id,
            'nombre': membresia.grupo.nombre,
            'codigo_invitacion': membresia.grupo.codigoInvitacion,
          },
          'usuario': {
            'id': membresia.usuario.id,
            'grupo_id': membresia.usuario.grupoId,
            'alias': membresia.usuario.alias,
          },
          'uuid': membresia.sesion.uuid,
        }),
      });
      final repositorio = RepositorioGruposLocales(preferencias: preferencias);

      await repositorio.guardar(membresia);

      expect(
        (await repositorio.listar()).single.sesion.uuid,
        membresia.sesion.uuid,
      );
      expect(preferencias.valores['campusfree.grupos'], ['group-1']);
    },
  );
}

class _PreferenciasEnMemoria implements PreferenciasGrupos {
  _PreferenciasEnMemoria([Map<String, Object>? initialValues])
    : valores = initialValues ?? {};

  final Map<String, Object> valores;

  @override
  Future<String?> getString(String key) async => valores[key] as String?;

  @override
  Future<List<String>?> getStringList(String key) async =>
      (valores[key] as List<String>?)?.toList();

  @override
  Future<void> setString(String key, String value) async {
    valores[key] = value;
  }

  @override
  Future<void> setStringList(String key, List<String> value) async {
    valores[key] = value.toList();
  }
}

GrupoGuardado _crearMembresia({
  required String participantId,
  required String alias,
  required String token,
}) {
  final grupo = Grupo(
    id: 'group-1',
    nombre: 'Grupo compartido',
    codigoInvitacion: 'GRUPO01',
  );
  final usuario = Usuario(id: participantId, grupoId: grupo.id, alias: alias);
  return GrupoGuardado(
    grupo: grupo,
    usuario: usuario,
    sesion: SesionParticipante(
      grupoId: grupo.id,
      usuarioId: usuario.id,
      uuid: token,
    ),
  );
}
