import '../models/bloque_horario.dart';
import '../models/hueco_compartido.dart';
import '../models/propuesta_encuentro.dart';
import '../models/sesion_participante.dart';
import '../repositories/repositorio_campus.dart';
import '../services/calculadora_huecos_compartidos.dart';

class HuecosUseCases {
  HuecosUseCases(this._repositorio);

  final RepositorioCampus _repositorio;
  final _calculadora = const CalculadoraHuecosCompartidos();

  Future<List<PropuestaEncuentro>> listarPropuestas(
    SesionParticipante sesion,
  ) async {
    final propuestas = await _repositorio.listarPropuestas(sesion);
    if (propuestas.any((propuesta) => propuesta.grupoId != sesion.grupoId)) {
      throw StateError('Las propuestas no corresponden al grupo solicitado.');
    }
    return List.unmodifiable(propuestas);
  }

  Future<List<HuecoCompartido>> calcularHuecos(
    SesionParticipante sesion,
  ) async {
    final integrantes = await _repositorio.listarIntegrantes(sesion);
    if (!integrantes.any(
      (usuario) =>
          usuario.id == sesion.usuarioId && usuario.grupoId == sesion.grupoId,
    )) {
      throw DisponibilidadNoCalculableException(
        'La sesión no pertenece a un integrante del grupo.',
      );
    }
    final horarios = await _repositorio.obtenerHorarios(sesion);
    return _calculadora.calcular(
      grupoId: sesion.grupoId,
      integrantes: integrantes,
      horarios: horarios,
    );
  }

  Future<PropuestaEncuentro> crearPropuesta({
    required SesionParticipante sesion,
    required DiaSemana dia,
    required int inicio,
    required int fin,
    String? lugar,
  }) async {
    PropuestaEncuentro.validarRango(inicio, fin);
    final lugarNormalizado = PropuestaEncuentro.normalizarLugar(lugar);
    final huecos = await calcularHuecos(sesion);
    if (!huecos.any(
      (hueco) => hueco.contiene(dia: dia, inicio: inicio, fin: fin),
    )) {
      throw StateError('El encuentro no cabe en un hueco libre común.');
    }
    // La RPC vuelve a validar la disponibilidad bajo el bloqueo del grupo.
    return _repositorio.crearPropuesta(
      sesion: sesion,
      dia: dia,
      inicio: inicio,
      fin: fin,
      lugar: lugarNormalizado,
    );
  }

  Future<PropuestaEncuentro> confirmarPropuesta({
    required SesionParticipante sesion,
    required String propuestaId,
  }) async {
    if (propuestaId.trim().isEmpty) {
      throw ArgumentError('Selecciona una propuesta para confirmar.');
    }
    final propuestas = await listarPropuestas(sesion);
    final encontradas = propuestas.where(
      (propuesta) =>
          propuesta.id == propuestaId && propuesta.grupoId == sesion.grupoId,
    );
    if (encontradas.length != 1) {
      throw StateError('No se encontró la propuesta en este grupo.');
    }
    if (encontradas.single.creadorId == sesion.usuarioId) {
      throw StateError('Quien creó la propuesta no puede confirmarla.');
    }
    // La RPC valida la sesión y conserva la primera confirmación al reintentar.
    return _repositorio.confirmarPropuesta(
      sesion: sesion,
      propuestaId: propuestaId,
    );
  }
}
