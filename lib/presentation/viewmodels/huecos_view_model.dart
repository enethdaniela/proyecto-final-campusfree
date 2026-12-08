import 'package:flutter/foundation.dart';

import '../../domain/models/hueco_compartido.dart';
import '../../domain/models/propuesta_encuentro.dart';
import '../../domain/models/sesion_participante.dart';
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

  bool puedeConfirmar(PropuestaEncuentro propuesta) =>
      propuesta.grupoId == _sesion.grupoId &&
      propuesta.estado == EstadoPropuesta.pendiente &&
      propuesta.creadorId != _sesion.usuarioId;

  void seleccionarHueco(HuecoCompartido hueco) {
    huecoSeleccionado = hueco;
    notifyListeners();
  }

  Future<void> cargar() => _ejecutar(() async {
    propuestas = await _casosDeUso.listarPropuestas(_sesion);
    huecos = await _casosDeUso.calcularHuecos(_sesion);
    _conservarSeleccion();
  });

  Future<void> recalcularHuecos() => _ejecutar(() async {
    huecos = await _casosDeUso.calcularHuecos(_sesion);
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
