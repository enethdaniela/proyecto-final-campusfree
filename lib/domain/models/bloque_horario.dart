enum DiaSemana { lunes, martes, miercoles, jueves, viernes, sabado, domingo }

/// Minutos desde las 00:00. Un fin anterior al inicio cruza al día siguiente.
class BloqueHorario {
  BloqueHorario({
    required this.id,
    required this.grupoId,
    required this.usuarioId,
    required this.dia,
    required this.inicio,
    required this.fin,
  }) {
    if (id.trim().isEmpty ||
        grupoId.trim().isEmpty ||
        usuarioId.trim().isEmpty) {
      throw ArgumentError('El bloque requiere identificadores de titularidad.');
    }
    RangeError.checkValueInInterval(inicio, 0, 1439, 'inicio');
    RangeError.checkValueInInterval(fin, 0, 1440, 'fin');
    if (inicio == fin) {
      throw ArgumentError('El bloque ocupado debe tener duración positiva.');
    }
  }

  final String id;
  final String grupoId;
  final String usuarioId;
  final DiaSemana dia;
  final int inicio;
  final int fin;

  bool get cruzaMedianoche => fin < inicio;
}
