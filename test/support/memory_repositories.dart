import 'package:campusfree/domain/models/bloque_horario.dart';
import 'package:campusfree/domain/models/grupo.dart';
import 'package:campusfree/domain/models/grupo_guardado.dart';
import 'package:campusfree/domain/models/horario.dart';
import 'package:campusfree/domain/models/propuesta_encuentro.dart';
import 'package:campusfree/domain/models/sesion_participante.dart';
import 'package:campusfree/domain/models/usuario.dart';
import 'package:campusfree/domain/repositories/repositorio_campus.dart';
import 'package:campusfree/domain/repositories/repositorio_grupos_locales.dart';

class MemoryGroupRepository implements RepositorioGruposLocales {
  final Map<String, GrupoGuardado> grupos = {};
  int _nextUuid = 0;
  int get uuidCount => _nextUuid;

  @override
  String generarUuidSesion() {
    _nextUuid++;
    return '4aa7a533-698d-4e63-9f3b-${_nextUuid.toString().padLeft(12, '0')}';
  }

  @override
  Future<void> guardar(GrupoGuardado grupoGuardado) async {
    grupos[grupoGuardado.usuario.id] = grupoGuardado;
  }

  @override
  Future<GrupoGuardado?> obtenerPorMembresia({
    required String grupoId,
    required String participanteId,
  }) async => grupos[participanteId]?.grupo.id == grupoId
      ? grupos[participanteId]
      : null;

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
    for (final grupo in grupos.values) {
      if (grupo.grupo.codigoInvitacion.toUpperCase() ==
              codigoInvitacion.trim().toUpperCase() &&
          grupo.usuario.alias == alias.trim()) {
        return grupo;
      }
    }
    return null;
  }

  @override
  Future<List<GrupoGuardado>> listar() async => grupos.values.toList();
}

class MemoryCampusRepository implements RepositorioCampus {
  MemoryCampusRepository()
    : _grupo = Grupo(
        id: 'group-1',
        nombre: 'Grupo de prueba',
        codigoInvitacion: 'ABC12345',
      ),
      _participantes = [
        Usuario(id: 'participant-1', grupoId: 'group-1', alias: 'Luna'),
      ];

  Grupo _grupo;
  final List<Usuario> _participantes;
  final List<BloqueHorario> _bloques = [];
  final List<PropuestaEncuentro> _propuestas = [];
  final Map<String, ({Grupo grupo, List<Usuario> integrantes})>
  detallesPorGrupo = {};
  final Map<String, List<Horario>> horariosPorGrupo = {};
  bool fallarCrearGrupo = false;
  bool fallarAgregarBloque = false;
  bool fallarObtenerGrupo = false;
  bool fallarListarIntegrantes = false;
  int unionesSolicitadas = 0;
  int _nextId = 0;

  @override
  Future<Membresia> crearGrupo({
    required String nombre,
    required String alias,
    required String uuidSesion,
  }) async {
    if (fallarCrearGrupo) {
      throw StateError('No se pudo crear el grupo.');
    }
    _nextId++;
    _grupo = Grupo(
      id: 'group-$_nextId',
      nombre: nombre,
      codigoInvitacion: 'CODE0001',
    );
    final usuario = Usuario(
      id: 'participant-$_nextId',
      grupoId: _grupo.id,
      alias: alias,
    );
    _participantes
      ..clear()
      ..add(usuario);
    _bloques.clear();
    return (grupo: _grupo, usuario: usuario);
  }

  @override
  Future<Membresia> unirseAlGrupo({
    required String codigoInvitacion,
    required String alias,
    required String uuidSesion,
  }) async {
    unionesSolicitadas++;
    if (codigoInvitacion.toUpperCase() != _grupo.codigoInvitacion) {
      throw StateError('No se encontró un grupo con ese código.');
    }
    if (_participantes.any((usuario) => usuario.alias == alias)) {
      throw StateError('Ese alias ya pertenece al grupo.');
    }
    _nextId++;
    final usuario = Usuario(
      id: 'participant-$_nextId',
      grupoId: _grupo.id,
      alias: alias,
    );
    _participantes.add(usuario);
    return (grupo: _grupo, usuario: usuario);
  }

  @override
  Future<Grupo> obtenerGrupo(SesionParticipante sesion) async {
    if (fallarObtenerGrupo) {
      throw StateError('No se pudo cargar el grupo.');
    }
    return detallesPorGrupo[sesion.grupoId]?.grupo ?? _grupo;
  }

  @override
  Future<List<Usuario>> listarIntegrantes(SesionParticipante sesion) async {
    if (fallarListarIntegrantes) {
      throw StateError('No se pudieron cargar los integrantes.');
    }
    return List.unmodifiable(
      detallesPorGrupo[sesion.grupoId]?.integrantes ?? _participantes,
    );
  }

  @override
  Future<List<Horario>> obtenerHorarios(SesionParticipante sesion) async =>
      horariosPorGrupo[sesion.grupoId] ??
      _participantes
          .map(
            (participante) => Horario(
              grupoId: _grupo.id,
              usuarioId: participante.id,
              confirmado: participante.horarioConfirmado,
              bloques: _bloques
                  .where((bloque) => bloque.usuarioId == participante.id)
                  .toList(),
            ),
          )
          .toList();

  @override
  Future<List<PropuestaEncuentro>> listarPropuestas(
    SesionParticipante sesion,
  ) async => List.unmodifiable(_propuestas);

  @override
  Future<BloqueHorario> agregarBloque({
    required SesionParticipante sesion,
    required DiaSemana dia,
    required int inicio,
    required int fin,
  }) async {
    if (fallarAgregarBloque) {
      throw StateError('No se pudo agregar el bloque.');
    }
    final bloque = BloqueHorario(
      id: 'block-${++_nextId}',
      grupoId: sesion.grupoId,
      usuarioId: sesion.usuarioId,
      dia: dia,
      inicio: inicio,
      fin: fin,
    );
    _bloques.add(bloque);
    return bloque;
  }

  @override
  Future<BloqueHorario> editarBloque({
    required SesionParticipante sesion,
    required String bloqueId,
    required DiaSemana dia,
    required int inicio,
    required int fin,
  }) async {
    final index = _bloques.indexWhere((bloque) => bloque.id == bloqueId);
    if (index < 0 || _bloques[index].usuarioId != sesion.usuarioId) {
      throw StateError('No se encontró el bloque.');
    }
    final bloque = BloqueHorario(
      id: bloqueId,
      grupoId: sesion.grupoId,
      usuarioId: sesion.usuarioId,
      dia: dia,
      inicio: inicio,
      fin: fin,
    );
    _bloques[index] = bloque;
    return bloque;
  }

  @override
  Future<void> eliminarBloque({
    required SesionParticipante sesion,
    required String bloqueId,
  }) async {
    _bloques.removeWhere(
      (bloque) => bloque.id == bloqueId && bloque.usuarioId == sesion.usuarioId,
    );
  }

  @override
  Future<Horario> confirmarHorario(SesionParticipante sesion) async {
    final index = _participantes.indexWhere(
      (usuario) => usuario.id == sesion.usuarioId,
    );
    final actual = _participantes[index];
    _participantes[index] = Usuario(
      id: actual.id,
      grupoId: actual.grupoId,
      alias: actual.alias,
      horarioConfirmado: true,
    );
    return Horario(
      grupoId: sesion.grupoId,
      usuarioId: sesion.usuarioId,
      confirmado: true,
      bloques: _bloques
          .where((bloque) => bloque.usuarioId == sesion.usuarioId)
          .toList(),
    );
  }

  @override
  Future<PropuestaEncuentro> crearPropuesta({
    required SesionParticipante sesion,
    required DiaSemana dia,
    required int inicio,
    required int fin,
    String? lugar,
  }) async {
    final creador = _participantes.firstWhere(
      (usuario) => usuario.id == sesion.usuarioId,
    );
    final propuesta = PropuestaEncuentro(
      id: 'proposal-${++_nextId}',
      grupoId: sesion.grupoId,
      creadorId: sesion.usuarioId,
      aliasCreador: creador.alias,
      dia: dia,
      inicio: inicio,
      fin: fin,
      lugar: lugar,
    );
    _propuestas.add(propuesta);
    return propuesta;
  }

  @override
  Future<PropuestaEncuentro> confirmarPropuesta({
    required SesionParticipante sesion,
    required String propuestaId,
  }) async {
    final index = _propuestas.indexWhere(
      (propuesta) => propuesta.id == propuestaId,
    );
    final propuesta = _propuestas[index];
    if (propuesta.creadorId == sesion.usuarioId) {
      throw StateError('Quien creó la propuesta no puede confirmarla.');
    }
    if (propuesta.estado == EstadoPropuesta.confirmada) {
      return propuesta;
    }
    final confirmador = _participantes.firstWhere(
      (usuario) => usuario.id == sesion.usuarioId,
    );
    final confirmada = PropuestaEncuentro(
      id: propuesta.id,
      grupoId: propuesta.grupoId,
      creadorId: propuesta.creadorId,
      aliasCreador: propuesta.aliasCreador,
      dia: propuesta.dia,
      inicio: propuesta.inicio,
      fin: propuesta.fin,
      lugar: propuesta.lugar,
      estado: EstadoPropuesta.confirmada,
      confirmadoPorId: confirmador.id,
      confirmadoPorAlias: confirmador.alias,
    );
    _propuestas[index] = confirmada;
    return confirmada;
  }
}
