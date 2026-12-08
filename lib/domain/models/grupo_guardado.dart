import 'grupo.dart';
import 'sesion_participante.dart';
import 'usuario.dart';

class GrupoGuardado {
  GrupoGuardado({
    required this.grupo,
    required this.usuario,
    required this.sesion,
  }) {
    if (grupo.id != usuario.grupoId ||
        grupo.id != sesion.grupoId ||
        usuario.id != sesion.usuarioId) {
      throw ArgumentError('El grupo guardado debe tener una membresía válida.');
    }
  }

  final Grupo grupo;
  final Usuario usuario;
  final SesionParticipante sesion;
}
