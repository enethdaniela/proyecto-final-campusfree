import '../models/bloque_horario.dart';
import '../models/horario.dart';
import '../models/hueco_compartido.dart';
import '../models/propuesta_encuentro.dart';
import '../models/usuario.dart';

class DisponibilidadNoCalculableException extends StateError {
  DisponibilidadNoCalculableException(super.message);
}

/// Complemento de la unión de ocupaciones de todos los integrantes.
/// Trabaja con minutos semanales de la zona horaria común del grupo.
class CalculadoraHuecosCompartidos {
  const CalculadoraHuecosCompartidos();

  List<HuecoCompartido> calcular({
    required String grupoId,
    required List<Usuario> integrantes,
    required List<Horario> horarios,
  }) {
    if (grupoId.trim().isEmpty || integrantes.isEmpty) {
      throw DisponibilidadNoCalculableException(
        'El cálculo requiere un grupo con integrantes.',
      );
    }
    final ids = integrantes.map((usuario) => usuario.id).toSet();
    if (ids.length != integrantes.length ||
        integrantes.any((usuario) => usuario.grupoId != grupoId)) {
      throw DisponibilidadNoCalculableException(
        'Los integrantes no corresponden al grupo solicitado.',
      );
    }
    final porUsuario = <String, Horario>{};
    for (final horario in horarios) {
      if (horario.grupoId != grupoId ||
          !ids.contains(horario.usuarioId) ||
          porUsuario.containsKey(horario.usuarioId)) {
        throw DisponibilidadNoCalculableException(
          'Los horarios no corresponden a los integrantes.',
        );
      }
      porUsuario[horario.usuarioId] = horario;
    }
    final pendientes = integrantes
        .where((usuario) => porUsuario[usuario.id]?.confirmado != true)
        .map((usuario) => usuario.alias)
        .toList();
    if (pendientes.isNotEmpty) {
      throw DisponibilidadNoCalculableException(
        'Falta confirmar el horario de ${pendientes.join(', ')}.',
      );
    }

    final ocupados = List.generate(
      DiaSemana.values.length,
      (_) => <({int inicio, int fin})>[],
    );
    for (final horario in horarios) {
      for (final bloque in horario.bloques) {
        final dia = bloque.dia.index;
        if (bloque.cruzaMedianoche) {
          ocupados[dia].add((inicio: bloque.inicio, fin: 1440));
          if (bloque.fin > 0) {
            ocupados[(dia + 1) % 7].add((inicio: 0, fin: bloque.fin));
          }
        } else {
          ocupados[dia].add((inicio: bloque.inicio, fin: bloque.fin));
        }
      }
    }

    final huecos = <HuecoCompartido>[];
    for (final dia in DiaSemana.values) {
      final bloques = ocupados[dia.index]
        ..sort((a, b) => a.inicio.compareTo(b.inicio));
      var cursor = 0;
      for (final bloque in bloques) {
        if (bloque.inicio - cursor >= PropuestaEncuentro.duracionMinima) {
          huecos.add(
            HuecoCompartido(dia: dia, inicio: cursor, fin: bloque.inicio),
          );
        }
        if (bloque.fin > cursor) {
          cursor = bloque.fin;
        }
      }
      if (1440 - cursor >= PropuestaEncuentro.duracionMinima) {
        huecos.add(HuecoCompartido(dia: dia, inicio: cursor, fin: 1440));
      }
    }
    return List.unmodifiable(huecos);
  }
}
