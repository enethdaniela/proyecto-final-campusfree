import 'bloque_horario.dart';

enum EstadoPropuesta { pendiente, confirmada }

class PropuestaEncuentro {
  PropuestaEncuentro({
    required this.id,
    required this.grupoId,
    required this.creadorId,
    required this.aliasCreador,
    required this.dia,
    required this.inicio,
    required this.fin,
    String? lugar,
    this.estado = EstadoPropuesta.pendiente,
    this.confirmadoPorId,
    this.confirmadoPorAlias,
  }) : lugar = normalizarLugar(lugar) {
    if ([
      id,
      grupoId,
      creadorId,
      aliasCreador,
    ].any((valor) => valor.trim().isEmpty)) {
      throw ArgumentError('La propuesta requiere grupo y autor identificados.');
    }
    validarRango(inicio, fin);
    if (estado == EstadoPropuesta.pendiente) {
      if (confirmadoPorId != null || confirmadoPorAlias != null) {
        throw ArgumentError('Una propuesta pendiente carece de confirmador.');
      }
    } else if (confirmadoPorId == null ||
        confirmadoPorId!.trim().isEmpty ||
        confirmadoPorAlias == null ||
        confirmadoPorAlias!.trim().isEmpty ||
        confirmadoPorId == creadorId ||
        confirmadoPorAlias == aliasCreador) {
      throw ArgumentError('Debe confirmar otro integrante del grupo.');
    }
  }

  static const int duracionMinima = 30;

  final String id;
  final String grupoId;
  final String creadorId;
  final String aliasCreador;
  final DiaSemana dia;
  final int inicio;
  final int fin;
  final String lugar;
  final EstadoPropuesta estado;
  final String? confirmadoPorId;
  final String? confirmadoPorAlias;

  static void validarRango(int inicio, int fin) {
    RangeError.checkValueInInterval(inicio, 0, 1439, 'inicio');
    RangeError.checkValueInInterval(fin, 0, 1440, 'fin');
    if (fin - inicio < duracionMinima) {
      throw ArgumentError(
        'El encuentro debe durar al menos 30 minutos del día.',
      );
    }
  }

  static String normalizarLugar(String? valor) {
    final lugar = valor?.trim() ?? '';
    if (lugar.runes.length > 60) {
      throw ArgumentError('El lugar admite hasta 60 caracteres.');
    }
    return lugar.isEmpty ? 'Por definir' : lugar;
  }
}
