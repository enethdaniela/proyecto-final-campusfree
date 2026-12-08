import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/grupo.dart';
import '../../domain/models/grupo_guardado.dart';
import '../../domain/models/sesion_participante.dart';
import '../../domain/models/usuario.dart';
import '../../domain/repositories/repositorio_grupos_locales.dart' as contrato;

class RepositorioGruposLocales implements contrato.RepositorioGruposLocales {
  RepositorioGruposLocales({SharedPreferencesAsync? preferencias})
    : _preferencias = preferencias ?? SharedPreferencesAsync();

  static const _indiceKey = 'campusfree.grupos';
  static const _grupoKeyPrefix = 'campusfree.grupo.';

  final SharedPreferencesAsync _preferencias;

  @override
  String generarUuidSesion() => const Uuid().v4();

  @override
  Future<void> guardar(GrupoGuardado grupoGuardado) async {
    final id = grupoGuardado.grupo.id;
    try {
      await _preferencias.setString(
        '$_grupoKeyPrefix$id',
        jsonEncode({
          'grupo': {
            'id': id,
            'nombre': grupoGuardado.grupo.nombre,
            'codigo_invitacion': grupoGuardado.grupo.codigoInvitacion,
          },
          'usuario': {
            'id': grupoGuardado.usuario.id,
            'grupo_id': grupoGuardado.usuario.grupoId,
            'alias': grupoGuardado.usuario.alias,
          },
          'uuid': grupoGuardado.sesion.uuid,
        }),
      );
      final ids = await _preferencias.getStringList(_indiceKey) ?? [];
      if (!ids.contains(id)) {
        await _preferencias.setStringList(_indiceKey, [...ids, id]);
      }
    } on PlatformException {
      throw StateError('No se pudo guardar la sesión local del grupo.');
    }
  }

  @override
  Future<GrupoGuardado?> obtenerPorId(String grupoId) async {
    final String? encoded;
    try {
      encoded = await _preferencias.getString('$_grupoKeyPrefix$grupoId');
    } on PlatformException {
      throw StateError('No se pudo recuperar la sesión local del grupo.');
    }
    return encoded == null ? null : _decodificar(encoded);
  }

  @override
  Future<SesionParticipante?> obtenerSesion(String grupoId) async =>
      (await obtenerPorId(grupoId))?.sesion;

  @override
  Future<List<GrupoGuardado>> listar() async {
    final List<String> ids;
    try {
      ids = await _preferencias.getStringList(_indiceKey) ?? [];
    } on PlatformException {
      throw StateError('No se pudieron recuperar los grupos locales.');
    }
    final grupos = <GrupoGuardado>[];
    for (final id in ids) {
      final grupo = await obtenerPorId(id);
      if (grupo == null) {
        throw StateError('No se pudo recuperar un grupo guardado.');
      }
      grupos.add(grupo);
    }
    return List.unmodifiable(grupos);
  }

  GrupoGuardado _decodificar(String encoded) {
    try {
      final decoded = jsonDecode(encoded);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException();
      }
      final grupo = _asMap(decoded['grupo']);
      final usuario = _asMap(decoded['usuario']);
      final id = _string(grupo, 'id');
      final grupoModel = Grupo(
        id: id,
        nombre: _string(grupo, 'nombre'),
        codigoInvitacion: _string(grupo, 'codigo_invitacion'),
      );
      final usuarioModel = Usuario(
        id: _string(usuario, 'id'),
        grupoId: _string(usuario, 'grupo_id'),
        alias: _string(usuario, 'alias'),
      );
      return GrupoGuardado(
        grupo: grupoModel,
        usuario: usuarioModel,
        sesion: SesionParticipante(
          grupoId: id,
          usuarioId: usuarioModel.id,
          uuid: _string(decoded, 'uuid'),
        ),
      );
    } on FormatException {
      throw StateError('Los datos locales del grupo no se pueden leer.');
    } on TypeError {
      throw StateError('Los datos locales del grupo no se pueden leer.');
    }
  }

  Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    throw const FormatException();
  }

  String _string(Map<String, dynamic> value, String key) {
    final result = value[key];
    if (result is String) {
      return result;
    }
    throw const FormatException();
  }
}
