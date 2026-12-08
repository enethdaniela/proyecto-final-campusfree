import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/grupo.dart';
import '../../domain/models/grupo_guardado.dart';
import '../../domain/models/sesion_participante.dart';
import '../../domain/models/usuario.dart';
import '../../domain/repositories/repositorio_grupos_locales.dart' as contrato;

abstract interface class PreferenciasGrupos {
  Future<String?> getString(String key);

  Future<List<String>?> getStringList(String key);

  Future<void> setString(String key, String value);

  Future<void> setStringList(String key, List<String> value);
}

class RepositorioGruposLocales implements contrato.RepositorioGruposLocales {
  RepositorioGruposLocales({PreferenciasGrupos? preferencias})
    : _preferencias =
          preferencias ?? _SharedPreferencesGrupos(SharedPreferencesAsync());

  static const _indiceKey = 'campusfree.grupos';
  static const _grupoKeyPrefix = 'campusfree.grupo.';

  final PreferenciasGrupos _preferencias;

  @override
  String generarUuidSesion() => const Uuid().v4();

  @override
  Future<void> guardar(GrupoGuardado grupoGuardado) async {
    try {
      final ids = await _preferencias.getStringList(_indiceKey) ?? [];
      String? existingEntry;
      for (final entry in ids) {
        final existing = await _readEntry(entry);
        if (existing.grupo.id == grupoGuardado.grupo.id &&
            existing.usuario.id == grupoGuardado.usuario.id) {
          if (existing.sesion.uuid != grupoGuardado.sesion.uuid) {
            throw StateError(
              'No se puede reemplazar la sesión guardada para este integrante.',
            );
          }
          existingEntry = entry;
          break;
        }
      }

      final entry =
          existingEntry ??
          '$_grupoKeyPrefix${grupoGuardado.grupo.id}.${grupoGuardado.usuario.id}';
      await _preferencias.setString(entry, _codificar(grupoGuardado));
      if (existingEntry == null) {
        await _preferencias.setStringList(_indiceKey, [...ids, entry]);
      }
    } on PlatformException {
      throw StateError('No se pudo guardar la sesión local del grupo.');
    }
  }

  @override
  Future<GrupoGuardado?> obtenerPorMembresia({
    required String grupoId,
    required String participanteId,
  }) async {
    final grupos = await listar();
    for (final guardado in grupos) {
      if (guardado.grupo.id == grupoId &&
          guardado.usuario.id == participanteId) {
        return guardado;
      }
    }
    return null;
  }

  @override
  Future<SesionParticipante?> obtenerSesion({
    required String grupoId,
    required String participanteId,
  }) async => (await obtenerPorMembresia(
    grupoId: grupoId,
    participanteId: participanteId,
  ))?.sesion;

  @override
  Future<GrupoGuardado?> obtenerPorCodigoYAlias({
    required String codigoInvitacion,
    required String alias,
  }) async {
    final codigo = codigoInvitacion.trim().toUpperCase();
    final aliasNormalizado = alias.trim();
    final grupos = await listar();
    for (final guardado in grupos) {
      if (guardado.grupo.codigoInvitacion.toUpperCase() == codigo &&
          guardado.usuario.alias == aliasNormalizado) {
        return guardado;
      }
    }
    return null;
  }

  @override
  Future<List<GrupoGuardado>> listar() async {
    final List<String> ids;
    try {
      ids = await _preferencias.getStringList(_indiceKey) ?? [];
    } on PlatformException {
      throw StateError('No se pudieron recuperar los grupos locales.');
    }
    final grupos = <GrupoGuardado>[];
    for (final entry in ids) {
      grupos.add(await _readEntry(entry));
    }
    return List.unmodifiable(grupos);
  }

  Future<GrupoGuardado> _readEntry(String entry) async {
    final preferenceKey = entry.startsWith(_grupoKeyPrefix)
        ? entry
        : '$_grupoKeyPrefix$entry';
    final String? encoded;
    try {
      encoded = await _preferencias.getString(preferenceKey);
    } on PlatformException {
      throw StateError('No se pudo recuperar la sesión local del grupo.');
    }
    if (encoded == null) {
      throw StateError('No se pudo recuperar un grupo guardado.');
    }
    return _decodificar(encoded);
  }

  String _codificar(GrupoGuardado grupoGuardado) => jsonEncode({
    'grupo': {
      'id': grupoGuardado.grupo.id,
      'nombre': grupoGuardado.grupo.nombre,
      'codigo_invitacion': grupoGuardado.grupo.codigoInvitacion,
    },
    'usuario': {
      'id': grupoGuardado.usuario.id,
      'grupo_id': grupoGuardado.usuario.grupoId,
      'alias': grupoGuardado.usuario.alias,
    },
    'uuid': grupoGuardado.sesion.uuid,
  });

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

class _SharedPreferencesGrupos implements PreferenciasGrupos {
  const _SharedPreferencesGrupos(this._preferencias);

  final SharedPreferencesAsync _preferencias;

  @override
  Future<String?> getString(String key) => _preferencias.getString(key);

  @override
  Future<List<String>?> getStringList(String key) =>
      _preferencias.getStringList(key);

  @override
  Future<void> setString(String key, String value) =>
      _preferencias.setString(key, value);

  @override
  Future<void> setStringList(String key, List<String> value) =>
      _preferencias.setStringList(key, value);
}
