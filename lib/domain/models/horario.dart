import 'bloque_horario.dart';

class Horario {
  Horario({
    required this.grupoId,
    required this.usuarioId,
    required this.confirmado,
    required List<BloqueHorario> bloques,
  }) : bloques = List.unmodifiable(bloques) {
    if (grupoId.trim().isEmpty || usuarioId.trim().isEmpty) {
      throw ArgumentError('El horario requiere grupo e integrante.');
    }
    if (bloques.any(
      (bloque) => bloque.grupoId != grupoId || bloque.usuarioId != usuarioId,
    )) {
      throw ArgumentError(
        'Los bloques deben pertenecer al titular del horario.',
      );
    }
    if (bloques.map((bloque) => bloque.id).toSet().length != bloques.length) {
      throw ArgumentError('El horario contiene identificadores repetidos.');
    }
  }

  final String grupoId;
  final String usuarioId;
  final bool confirmado;
  final List<BloqueHorario> bloques;
}
