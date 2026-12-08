import '../models/grupo_guardado.dart';
import '../models/sesion_participante.dart';

abstract interface class RepositorioGruposLocales {
  String generarUuidSesion();

  Future<void> guardar(GrupoGuardado grupoGuardado);

  Future<GrupoGuardado?> obtenerPorMembresia({
    required String grupoId,
    required String participanteId,
  });

  Future<SesionParticipante?> obtenerSesion({
    required String grupoId,
    required String participanteId,
  });

  Future<GrupoGuardado?> obtenerPorCodigoYAlias({
    required String codigoInvitacion,
    required String alias,
  });

  Future<List<GrupoGuardado>> listar();
}
