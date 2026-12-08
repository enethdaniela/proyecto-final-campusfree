import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/models/bloque_horario.dart';
import '../../domain/models/grupo.dart';
import '../../domain/models/horario.dart';
import '../../domain/models/propuesta_encuentro.dart';
import '../../domain/models/sesion_participante.dart';
import '../../domain/models/usuario.dart';
import '../../domain/repositories/repositorio_campus.dart';

class SupabaseRepositorioCampus implements RepositorioCampus {
  SupabaseRepositorioCampus({SupabaseClient? client})
    : _providedClient = client;

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  final SupabaseClient? _providedClient;

  static bool get configurado =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  SupabaseClient get _client {
    if (_providedClient != null) {
      return _providedClient;
    }
    if (!configurado) {
      throw StateError(
        'Configura SUPABASE_URL y SUPABASE_ANON_KEY para conectarte.',
      );
    }
    return Supabase.instance.client;
  }

  @override
  Future<Membresia> crearGrupo({
    required String nombre,
    required String alias,
    required String uuidSesion,
  }) async {
    final result = await _rpc(
      'crear_grupo_con_creador',
      params: {
        'p_nombre': nombre,
        'p_alias': alias,
        'p_uuid_sesion': uuidSesion,
      },
      uuidSesion: uuidSesion,
    );
    final response = _map(result);
    final grupo = _grupo(_map(response['grupo']));
    final usuario = _usuario(_map(response['usuario']));
    return (grupo: grupo, usuario: usuario);
  }

  @override
  Future<Membresia> unirseAlGrupo({
    required String codigoInvitacion,
    required String alias,
    required String uuidSesion,
  }) async {
    final result = await _rpc(
      'unirse_grupo',
      params: {
        'p_codigo_invitacion': codigoInvitacion,
        'p_alias': alias,
        'p_uuid_sesion': uuidSesion,
      },
      uuidSesion: uuidSesion,
    );
    final response = _map(result);
    return (
      grupo: _grupo(_map(response['grupo'])),
      usuario: _usuario(_map(response['usuario'])),
    );
  }

  @override
  Future<Grupo> obtenerGrupo(SesionParticipante sesion) async => _grupo(
    _map(
      await _rpc(
        'obtener_grupo',
        params: _sessionParams(sesion),
        uuidSesion: sesion.uuid,
      ),
    ),
  );

  @override
  Future<List<Usuario>> listarIntegrantes(SesionParticipante sesion) async =>
      _list(
        await _rpc(
          'listar_integrantes',
          params: _sessionParams(sesion),
          uuidSesion: sesion.uuid,
        ),
      ).map(_usuario).toList(growable: false);

  @override
  Future<List<Horario>> obtenerHorarios(SesionParticipante sesion) async =>
      _list(
        await _rpc(
          'obtener_horarios',
          params: _sessionParams(sesion),
          uuidSesion: sesion.uuid,
        ),
      ).map(_horario).toList(growable: false);

  @override
  Future<List<PropuestaEncuentro>> listarPropuestas(
    SesionParticipante sesion,
  ) async => _list(
    await _rpc(
      'listar_propuestas',
      params: _sessionParams(sesion),
      uuidSesion: sesion.uuid,
    ),
  ).map(_propuesta).toList(growable: false);

  @override
  Future<BloqueHorario> agregarBloque({
    required SesionParticipante sesion,
    required DiaSemana dia,
    required int inicio,
    required int fin,
  }) async => _bloque(
    _map(
      await _rpc(
        'agregar_bloque',
        params: {
          ..._sessionParams(sesion),
          'p_dia': dia.index + 1,
          'p_inicio': inicio,
          'p_fin': fin,
        },
        uuidSesion: sesion.uuid,
      ),
    ),
  );

  @override
  Future<BloqueHorario> editarBloque({
    required SesionParticipante sesion,
    required String bloqueId,
    required DiaSemana dia,
    required int inicio,
    required int fin,
  }) async => _bloque(
    _map(
      await _rpc(
        'editar_bloque',
        params: {
          ..._sessionParams(sesion),
          'p_bloque_id': bloqueId,
          'p_dia': dia.index + 1,
          'p_inicio': inicio,
          'p_fin': fin,
        },
        uuidSesion: sesion.uuid,
      ),
    ),
  );

  @override
  Future<void> eliminarBloque({
    required SesionParticipante sesion,
    required String bloqueId,
  }) async {
    await _rpc(
      'eliminar_bloque',
      params: {..._sessionParams(sesion), 'p_bloque_id': bloqueId},
      uuidSesion: sesion.uuid,
    );
  }

  @override
  Future<Horario> confirmarHorario(SesionParticipante sesion) async => _horario(
    _map(
      await _rpc(
        'confirmar_horario',
        params: _sessionParams(sesion),
        uuidSesion: sesion.uuid,
      ),
    ),
  );

  @override
  Future<PropuestaEncuentro> crearPropuesta({
    required SesionParticipante sesion,
    required DiaSemana dia,
    required int inicio,
    required int fin,
    String? lugar,
  }) async => _propuesta(
    _map(
      await _rpc(
        'crear_propuesta',
        params: {
          ..._sessionParams(sesion),
          'p_dia': dia.index + 1,
          'p_inicio': inicio,
          'p_fin': fin,
          'p_lugar': lugar,
        },
        uuidSesion: sesion.uuid,
      ),
    ),
  );

  @override
  Future<PropuestaEncuentro> confirmarPropuesta({
    required SesionParticipante sesion,
    required String propuestaId,
  }) async => _propuesta(
    _map(
      await _rpc(
        'confirmar_propuesta',
        params: {..._sessionParams(sesion), 'p_propuesta_id': propuestaId},
        uuidSesion: sesion.uuid,
      ),
    ),
  );

  Map<String, Object?> _sessionParams(SesionParticipante sesion) => {
    'p_grupo_id': sesion.grupoId,
    'p_participante_id': sesion.usuarioId,
    'p_uuid_sesion': sesion.uuid,
  };

  Future<Object?> _rpc(
    String function, {
    required Map<String, Object?> params,
    required String uuidSesion,
  }) async {
    try {
      return await _client.rpc(function, params: params);
    } on PostgrestException catch (error) {
      final message = error.message
          .replaceAll(uuidSesion, '[credencial]')
          .trim();
      throw StateError(
        message.isEmpty
            ? 'Supabase no pudo completar la operación solicitada.'
            : message,
      );
    }
  }

  Grupo _grupo(Map<String, dynamic> value) => Grupo(
    id: _string(value, 'id'),
    nombre: _string(value, 'nombre'),
    codigoInvitacion: _string(value, 'codigo_invitacion'),
  );

  Usuario _usuario(Map<String, dynamic> value) => Usuario(
    id: _string(value, 'id'),
    grupoId: _string(value, 'grupo_id'),
    alias: _string(value, 'alias'),
    horarioConfirmado: value['confirmado'] == true,
  );

  BloqueHorario _bloque(Map<String, dynamic> value) => BloqueHorario(
    id: _string(value, 'id'),
    grupoId: _string(value, 'grupo_id'),
    usuarioId: _string(value, 'participante_id'),
    dia: _dia(value['dia']),
    inicio: _integer(value, 'inicio'),
    fin: _integer(value, 'fin'),
  );

  Horario _horario(Map<String, dynamic> value) => Horario(
    grupoId: _string(value, 'grupo_id'),
    usuarioId: _string(value, 'participante_id'),
    confirmado: _boolean(value, 'confirmado'),
    bloques: _list(value['bloques']).map(_bloque).toList(growable: false),
  );

  PropuestaEncuentro _propuesta(Map<String, dynamic> value) =>
      PropuestaEncuentro(
        id: _string(value, 'id'),
        grupoId: _string(value, 'grupo_id'),
        creadorId: _string(value, 'creador_id'),
        aliasCreador: _string(value, 'alias_creador'),
        dia: _dia(value['dia']),
        inicio: _integer(value, 'inicio'),
        fin: _integer(value, 'fin'),
        lugar: _string(value, 'lugar'),
        estado: switch (_string(value, 'estado')) {
          'pendiente' => EstadoPropuesta.pendiente,
          'confirmada' => EstadoPropuesta.confirmada,
          _ => throw StateError('El servidor devolvió un estado no válido.'),
        },
        confirmadoPorId: _optionalString(value, 'confirmado_por_id'),
        confirmadoPorAlias: _optionalString(value, 'confirmado_por'),
      );

  Map<String, dynamic> _map(Object? value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    if (value is Map) {
      return value.map((key, entry) => MapEntry(key.toString(), entry));
    }
    throw StateError('La respuesta de Supabase tiene un formato no válido.');
  }

  List<Map<String, dynamic>> _list(Object? value) {
    if (value is! List) {
      throw StateError('La respuesta de Supabase tiene un formato no válido.');
    }
    return value.map(_map).toList(growable: false);
  }

  String _string(Map<String, dynamic> value, String key) {
    final result = value[key];
    if (result is String) {
      return result;
    }
    throw StateError('La respuesta de Supabase está incompleta.');
  }

  String? _optionalString(Map<String, dynamic> value, String key) {
    final result = value[key];
    if (result == null) {
      return null;
    }
    if (result is String) {
      return result;
    }
    throw StateError('La respuesta de Supabase tiene un formato no válido.');
  }

  int _integer(Map<String, dynamic> value, String key) {
    final result = value[key];
    if (result is int) {
      return result;
    }
    if (result is num) {
      return result.toInt();
    }
    throw StateError('La respuesta de Supabase está incompleta.');
  }

  bool _boolean(Map<String, dynamic> value, String key) {
    final result = value[key];
    if (result is bool) {
      return result;
    }
    throw StateError('La respuesta de Supabase está incompleta.');
  }

  DiaSemana _dia(Object? value) {
    if (value is int && value >= 1 && value <= DiaSemana.values.length) {
      return DiaSemana.values[value - 1];
    }
    throw StateError('El servidor devolvió un día no válido.');
  }
}
