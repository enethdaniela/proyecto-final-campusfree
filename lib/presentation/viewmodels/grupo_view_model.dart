import 'package:flutter/foundation.dart';

import '../../domain/models/grupo.dart';
import '../../domain/models/grupo_guardado.dart';
import '../../domain/models/sesion_participante.dart';
import '../../domain/models/usuario.dart';
import '../../domain/use_cases/grupo_use_cases.dart';

class EstadoDetalleGrupo {
  const EstadoDetalleGrupo({
    this.grupo,
    this.integrantes = const [],
    this.cargando = false,
    this.error,
  });

  final Grupo? grupo;
  final List<Usuario> integrantes;
  final bool cargando;
  final String? error;
}

class GrupoViewModel extends ChangeNotifier {
  GrupoViewModel(this._casosDeUso);

  final GrupoUseCases _casosDeUso;

  List<GrupoGuardado> grupos = const [];
  final Map<String, EstadoDetalleGrupo> _detallesPorGrupo = {};
  final Map<String, int> _solicitudesDetalle = {};
  bool cargando = false;
  String? error;

  EstadoDetalleGrupo detallePara(String grupoId) =>
      _detallesPorGrupo[grupoId] ?? const EstadoDetalleGrupo();

  Future<void> cargarGrupos() async {
    await _ejecutar(() async {
      grupos = await _casosDeUso.listarGruposLocales();
    });
  }

  Future<GrupoGuardado?> crearGrupo({
    required String nombre,
    required String alias,
  }) async {
    GrupoGuardado? resultado;
    await _ejecutar(() async {
      resultado = await _casosDeUso.crearGrupo(nombre: nombre, alias: alias);
      grupos = [...grupos, resultado!];
    });
    return resultado;
  }

  Future<GrupoGuardado?> unirseAlGrupo({
    required String codigoInvitacion,
    required String alias,
  }) async {
    GrupoGuardado? resultado;
    await _ejecutar(() async {
      resultado = await _casosDeUso.unirseAlGrupo(
        codigoInvitacion: codigoInvitacion,
        alias: alias,
      );
      grupos = [
        ...grupos.where(
          (guardado) => guardado.usuario.id != resultado!.usuario.id,
        ),
        resultado!,
      ];
    });
    return resultado;
  }

  Future<void> cargarDetalle(SesionParticipante sesion) async {
    final grupoId = sesion.grupoId;
    final solicitud = (_solicitudesDetalle[grupoId] ?? 0) + 1;
    _solicitudesDetalle[grupoId] = solicitud;
    final anterior = detallePara(grupoId);
    _detallesPorGrupo[grupoId] = EstadoDetalleGrupo(
      grupo: anterior.grupo,
      integrantes: anterior.integrantes,
      cargando: true,
    );
    notifyListeners();
    try {
      final detalle = await _casosDeUso.cargarDetalle(sesion);
      if (detalle.grupo.id != grupoId ||
          detalle.integrantes.any((usuario) => usuario.grupoId != grupoId)) {
        throw StateError('La respuesta no corresponde al grupo solicitado.');
      }
      if (_solicitudesDetalle[grupoId] == solicitud) {
        _detallesPorGrupo[grupoId] = EstadoDetalleGrupo(
          grupo: detalle.grupo,
          integrantes: List.unmodifiable(detalle.integrantes),
        );
      }
    } on ArgumentError catch (exception) {
      _establecerErrorDetalle(grupoId, solicitud, exception.message.toString());
    } on StateError catch (exception) {
      _establecerErrorDetalle(grupoId, solicitud, exception.message);
    } on Exception {
      _establecerErrorDetalle(
        grupoId,
        solicitud,
        'No se pudo completar la operación. Inténtalo nuevamente.',
      );
    } finally {
      if (_solicitudesDetalle[grupoId] == solicitud) {
        final actual = detallePara(grupoId);
        _detallesPorGrupo[grupoId] = EstadoDetalleGrupo(
          grupo: actual.grupo,
          integrantes: actual.integrantes,
          error: actual.error,
        );
        notifyListeners();
      }
    }
  }

  void _establecerErrorDetalle(String grupoId, int solicitud, String mensaje) {
    if (_solicitudesDetalle[grupoId] != solicitud) {
      return;
    }
    final actual = detallePara(grupoId);
    _detallesPorGrupo[grupoId] = EstadoDetalleGrupo(
      grupo: actual.grupo,
      integrantes: actual.integrantes,
      cargando: true,
      error: mensaje,
    );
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
