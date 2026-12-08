import '../models/bloque_horario.dart';
import '../models/grupo.dart';
import '../models/horario.dart';
import '../models/propuesta_encuentro.dart';
import '../models/sesion_participante.dart';
import '../models/usuario.dart';

typedef Membresia = ({Grupo grupo, Usuario usuario});

/// Contrato de persistencia remota. Sus Future completan tras confirmar el guardado.
/// Las implementaciones autorizan las escrituras mediante RPC en PostgreSQL.
abstract interface class RepositorioCampus {
  Future<Membresia> crearGrupo({
    required String nombre,
    required String alias,
    required String uuidSesion,
  });

  Future<Membresia> unirseAlGrupo({
    required String codigoInvitacion,
    required String alias,
    required String uuidSesion,
  });

  Future<Grupo> obtenerGrupo(SesionParticipante sesion);

  Future<List<Usuario>> listarIntegrantes(SesionParticipante sesion);

  Future<List<Horario>> obtenerHorarios(SesionParticipante sesion);

  Future<List<PropuestaEncuentro>> listarPropuestas(SesionParticipante sesion);

  Future<BloqueHorario> agregarBloque({
    required SesionParticipante sesion,
    required DiaSemana dia,
    required int inicio,
    required int fin,
  });

  Future<BloqueHorario> editarBloque({
    required SesionParticipante sesion,
    required String bloqueId,
    required DiaSemana dia,
    required int inicio,
    required int fin,
  });

  Future<void> eliminarBloque({
    required SesionParticipante sesion,
    required String bloqueId,
  });

  Future<Horario> confirmarHorario(SesionParticipante sesion);

  Future<PropuestaEncuentro> crearPropuesta({
    required SesionParticipante sesion,
    required DiaSemana dia,
    required int inicio,
    required int fin,
    String? lugar,
  });

  /// La RPC confirma solo una propuesta pendiente y conserva al primer confirmador.
  Future<PropuestaEncuentro> confirmarPropuesta({
    required SesionParticipante sesion,
    required String propuestaId,
  });
}
