import '../models/bloque_horario.dart';
import '../models/horario.dart';
import '../models/sesion_participante.dart';
import '../repositories/repositorio_campus.dart';

class HorarioUseCases {
  HorarioUseCases(this._repositorio);

  final RepositorioCampus _repositorio;

  Future<Horario> cargarHorario(SesionParticipante sesion) async {
    final horarios = await _repositorio.obtenerHorarios(sesion);
    for (final horario in horarios) {
      if (horario.grupoId == sesion.grupoId &&
          horario.usuarioId == sesion.usuarioId) {
        return horario;
      }
    }
    throw StateError('No se encontró el horario de este integrante.');
  }

  Future<BloqueHorario> agregarBloque({
    required SesionParticipante sesion,
    required DiaSemana dia,
    required int inicio,
    required int fin,
  }) {
    _validarRango(inicio, fin);
    return _repositorio.agregarBloque(
      sesion: sesion,
      dia: dia,
      inicio: inicio,
      fin: fin,
    );
  }

  Future<BloqueHorario> editarBloque({
    required SesionParticipante sesion,
    required String bloqueId,
    required DiaSemana dia,
    required int inicio,
    required int fin,
  }) {
    _validarRango(inicio, fin);
    if (bloqueId.trim().isEmpty) {
      throw ArgumentError('Selecciona un bloque para editar.');
    }
    return _repositorio.editarBloque(
      sesion: sesion,
      bloqueId: bloqueId,
      dia: dia,
      inicio: inicio,
      fin: fin,
    );
  }

  Future<void> eliminarBloque({
    required SesionParticipante sesion,
    required String bloqueId,
  }) {
    if (bloqueId.trim().isEmpty) {
      throw ArgumentError('Selecciona un bloque para eliminar.');
    }
    return _repositorio.eliminarBloque(sesion: sesion, bloqueId: bloqueId);
  }

  Future<Horario> confirmarHorario(SesionParticipante sesion) =>
      _repositorio.confirmarHorario(sesion);

  void _validarRango(int inicio, int fin) {
    RangeError.checkValueInInterval(inicio, 0, 1439, 'inicio');
    RangeError.checkValueInInterval(fin, 0, 1440, 'fin');
    if (inicio == fin) {
      throw ArgumentError('El bloque ocupado debe tener duración positiva.');
    }
  }
}
