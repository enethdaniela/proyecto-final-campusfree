import '../models/grupo_guardado.dart';
import '../models/sesion_participante.dart';

abstract interface class RepositorioGruposLocales {
  String generarUuidSesion();

  Future<void> guardar(GrupoGuardado grupoGuardado);

  Future<GrupoGuardado?> obtenerPorId(String grupoId);

  Future<SesionParticipante?> obtenerSesion(String grupoId);

  Future<List<GrupoGuardado>> listar();
}
