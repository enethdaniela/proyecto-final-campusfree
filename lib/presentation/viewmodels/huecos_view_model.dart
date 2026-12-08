import 'package:flutter/foundation.dart';

import '../../domain/models/hueco_compartido.dart';
import '../../domain/models/propuesta_encuentro.dart';
import '../../domain/models/sesion_participante.dart';
import '../../domain/services/calculadora_huecos_compartidos.dart';
import '../../domain/use_cases/huecos_use_cases.dart';

class HuecosViewModel extends ChangeNotifier {
  HuecosViewModel(this._casosDeUso, this._sesion);

  final HuecosUseCases _casosDeUso;
  final SesionParticipante _sesion;

  List<HuecoCompartido> huecos = const [];
  List<PropuestaEncuentro> propuestas = const [];
  HuecoCompartido? huecoSeleccionado;
  bool cargando = false;
  String? error;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  bool puedeConfirmar(PropuestaEncuentro propuesta) =>
      propuesta.grupoId == _sesion.grupoId &&
      propuesta.estado == EstadoPropuesta.pendiente &&
      propuesta.creadorId != _sesion.usuarioId;

  void seleccionarHueco(HuecoCompartido hueco) {
    if (_disposed) {
      return;
    }
    huecoSeleccionado = hueco;
    notifyListeners();
  }

  Future<void> cargar() => _ejecutar(() async {
    final propuestasCargadas = await _casosDeUso.listarPropuestas(_sesion);
    if (_disposed) {
      return;
    }
    propuestas = propuestasCargadas;
    final huecosCalculados = await _casosDeUso.calcularHuecos(_sesion);
    if (_disposed) {
      return;
    }
    huecos = huecosCalculados;
    _conservarSeleccion();
  });

  Future<void> recalcularHuecos() => _ejecutar(() async {
    final huecosCalculados = await _casosDeUso.calcularHuecos(_sesion);
    if (_disposed) {
      return;
    }
    huecos = huecosCalculados;
    _conservarSeleccion();
  });

  Future<void> crearPropuesta({
    required int inicio,
    required int fin,
    String? lugar,
  }) => _ejecutar(() async {
    final hueco = huecoSeleccionado;
    if (hueco == null) {
      throw StateError('Selecciona un hueco libre común.');
    }
    final propuesta = await _casosDeUso.crearPropuesta(
      sesion: _sesion,
      dia: hueco.dia,
      inicio: inicio,
      fin: fin,
      lugar: lugar,
    );
    if (_disposed) {
      return;
    }
    propuestas = [
      ...propuestas.where((actual) => actual.id != propuesta.id),
      propuesta,
    ];
  });

  Future<void> confirmarPropuesta(String propuestaId) => _ejecutar(() async {
    final propuesta = await _casosDeUso.confirmarPropuesta(
      sesion: _sesion,
      propuestaId: propuestaId,
    );
    if (_disposed) {
      return;
    }
    propuestas = [
      for (final actual in propuestas)
        if (actual.id == propuesta.id) propuesta else actual,
    ];
  });

  void _conservarSeleccion() {
    final seleccion = huecoSeleccionado;
    if (seleccion == null) {
      huecoSeleccionado = huecos.isEmpty ? null : huecos.first;
      return;
    }
    for (final hueco in huecos) {
      if (hueco.dia == seleccion.dia &&
          hueco.inicio == seleccion.inicio &&
          hueco.fin == seleccion.fin) {
        huecoSeleccionado = hueco;
        return;
      }
    }
    huecoSeleccionado = huecos.isEmpty ? null : huecos.first;
  }

  Future<void> _ejecutar(Future<void> Function() accion) async {
    if (_disposed || cargando) {
      return;
    }
    cargando = true;
    error = null;
    notifyListeners();
    try {
      await accion();
    } on DisponibilidadNoCalculableException catch (exception) {
      if (_disposed) {
        return;
      }
      huecos = const [];
      huecoSeleccionado = null;
      error = exception.message;
    } on ArgumentError catch (exception) {
      if (!_disposed) {
        error = exception.message.toString();
      }
    } on StateError catch (exception) {
      if (!_disposed) {
        error = exception.message;
      }
    } on Exception {
      if (!_disposed) {
        error = 'No se pudo completar la operación. Inténtalo nuevamente.';
      }
    } finally {
      if (!_disposed) {
        cargando = false;
        notifyListeners();
      }
    }
  }
}
