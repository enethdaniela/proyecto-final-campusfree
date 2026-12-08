import 'package:flutter/foundation.dart';

import '../../domain/models/bloque_horario.dart';
import '../../domain/models/horario.dart';
import '../../domain/models/sesion_participante.dart';
import '../../domain/use_cases/horario_use_cases.dart';

class HorarioViewModel extends ChangeNotifier {
  HorarioViewModel(this._casosDeUso, this._sesion);

  final HorarioUseCases _casosDeUso;
  final SesionParticipante _sesion;

  Horario? horario;
  DiaSemana diaSeleccionado = DiaSemana.lunes;
  bool cargando = false;
  String? error;

  List<BloqueHorario> get bloquesDelDia {
    final bloques =
        horario?.bloques
            .where((bloque) => bloque.dia == diaSeleccionado)
            .toList() ??
        <BloqueHorario>[];
    bloques.sort((a, b) => a.inicio.compareTo(b.inicio));
    return List.unmodifiable(bloques);
  }

  void seleccionarDia(DiaSemana dia) {
    diaSeleccionado = dia;
    notifyListeners();
  }

  Future<void> cargar() => _ejecutar(() async {
    horario = await _casosDeUso.cargarHorario(_sesion);
  });

  Future<void> agregarBloque({required int inicio, required int fin}) =>
      _ejecutar(() async {
        final actual = _horarioActual();
        final nuevo = await _casosDeUso.agregarBloque(
          sesion: _sesion,
          dia: diaSeleccionado,
          inicio: inicio,
          fin: fin,
        );
        _reemplazarHorario([...actual.bloques, nuevo]);
      });

  Future<void> editarBloque({
    required BloqueHorario bloque,
    required int inicio,
    required int fin,
  }) => _ejecutar(() async {
    final actual = _horarioActual();
    final actualizado = await _casosDeUso.editarBloque(
      sesion: _sesion,
      bloqueId: bloque.id,
      dia: diaSeleccionado,
      inicio: inicio,
      fin: fin,
    );
    _reemplazarHorario(
      actual.bloques
          .map((actual) => actual.id == bloque.id ? actualizado : actual)
          .toList(),
    );
  });

  Future<void> eliminarBloque(BloqueHorario bloque) => _ejecutar(() async {
    final actual = _horarioActual();
    await _casosDeUso.eliminarBloque(sesion: _sesion, bloqueId: bloque.id);
    _reemplazarHorario(
      actual.bloques
          .where((bloqueActual) => bloqueActual.id != bloque.id)
          .toList(),
    );
  });

  Future<void> confirmarHorario() => _ejecutar(() async {
    _horarioActual();
    horario = await _casosDeUso.confirmarHorario(_sesion);
  });

  void _reemplazarHorario(List<BloqueHorario> bloques) {
    final anterior = _horarioActual();
    horario = Horario(
      grupoId: anterior.grupoId,
      usuarioId: anterior.usuarioId,
      confirmado: anterior.confirmado,
      bloques: bloques,
    );
  }

  Horario _horarioActual() {
    final actual = horario;
    if (actual == null) {
      throw StateError('Espera a que se cargue tu horario.');
    }
    return actual;
  }

  Future<void> _ejecutar(Future<void> Function() accion) async {
    if (cargando) {
      return;
    }
    cargando = true;
    error = null;
    notifyListeners();
    try {
      await accion();
    } on ArgumentError catch (exception) {
      error = exception.message.toString();
    } on StateError catch (exception) {
      error = exception.message;
    } on Exception {
      error = 'No se pudo completar la operación. Inténtalo nuevamente.';
    } finally {
      cargando = false;
      notifyListeners();
    }
  }
}
