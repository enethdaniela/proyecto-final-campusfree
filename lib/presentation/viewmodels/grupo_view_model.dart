import 'package:flutter/foundation.dart';

import '../../domain/models/grupo.dart';
import '../../domain/models/grupo_guardado.dart';
import '../../domain/models/sesion_participante.dart';
import '../../domain/models/usuario.dart';
import '../../domain/use_cases/grupo_use_cases.dart';

class GrupoViewModel extends ChangeNotifier {
  GrupoViewModel(this._casosDeUso);

  final GrupoUseCases _casosDeUso;

  List<GrupoGuardado> grupos = const [];
  Grupo? grupo;
  List<Usuario> integrantes = const [];
  bool cargando = false;
  String? error;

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
        ...grupos.where((guardado) => guardado.grupo.id != resultado!.grupo.id),
        resultado!,
      ];
    });
    return resultado;
  }

  Future<void> cargarDetalle(SesionParticipante sesion) async {
    await _ejecutar(() async {
      final detalle = await _casosDeUso.cargarDetalle(sesion);
      grupo = detalle.grupo;
      integrantes = detalle.integrantes;
    });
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
