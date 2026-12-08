import '../models/grupo_guardado.dart';
import '../models/grupo.dart';
import '../models/sesion_participante.dart';
import '../models/usuario.dart';
import '../repositories/repositorio_campus.dart';
import '../repositories/repositorio_grupos_locales.dart';

class GrupoUseCases {
  GrupoUseCases(this._repositorio, this._repositorioLocal);

  final RepositorioCampus _repositorio;
  final RepositorioGruposLocales _repositorioLocal;

  Future<List<GrupoGuardado>> listarGruposLocales() =>
      _repositorioLocal.listar();

  Future<GrupoGuardado> crearGrupo({
    required String nombre,
    required String alias,
  }) async {
    _validarTexto(nombre, 'El nombre del grupo');
    _validarTexto(alias, 'El alias');
    final uuidSesion = _repositorioLocal.generarUuidSesion();
    final membresia = await _repositorio.crearGrupo(
      nombre: nombre.trim(),
      alias: alias.trim(),
      uuidSesion: uuidSesion,
    );
    return _guardarMembresia(membresia, uuidSesion);
  }

  Future<GrupoGuardado> unirseAlGrupo({
    required String codigoInvitacion,
    required String alias,
  }) async {
    _validarTexto(codigoInvitacion, 'El código de invitación');
    _validarTexto(alias, 'El alias');
    final membresiaLocal = await _repositorioLocal.obtenerPorCodigoYAlias(
      codigoInvitacion: codigoInvitacion,
      alias: alias,
    );
    if (membresiaLocal != null) {
      return membresiaLocal;
    }
    final uuidSesion = _repositorioLocal.generarUuidSesion();
    final membresia = await _repositorio.unirseAlGrupo(
      codigoInvitacion: codigoInvitacion.trim(),
      alias: alias.trim(),
      uuidSesion: uuidSesion,
    );
    return _guardarMembresia(membresia, uuidSesion);
  }

  Future<({Grupo grupo, List<Usuario> integrantes})> cargarDetalle(
    SesionParticipante sesion,
  ) async {
    final grupo = await _repositorio.obtenerGrupo(sesion);
    final integrantes = await _repositorio.listarIntegrantes(sesion);
    return (grupo: grupo, integrantes: integrantes);
  }

  Future<GrupoGuardado> _guardarMembresia(
    Membresia membresia,
    String uuidSesion,
  ) async {
    final grupoGuardado = GrupoGuardado(
      grupo: membresia.grupo,
      usuario: membresia.usuario,
      sesion: SesionParticipante(
        grupoId: membresia.grupo.id,
        usuarioId: membresia.usuario.id,
        uuid: uuidSesion,
      ),
    );
    await _repositorioLocal.guardar(grupoGuardado);
    return grupoGuardado;
  }

  void _validarTexto(String value, String label) {
    if (value.trim().isEmpty) {
      throw ArgumentError('$label es obligatorio.');
    }
  }
}
