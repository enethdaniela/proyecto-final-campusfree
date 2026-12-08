import 'package:flutter/material.dart';

import '../data/repositories/supabase_repositorio_campus.dart';
import '../domain/models/grupo_guardado.dart';
import '../domain/repositories/repositorio_campus.dart';
import '../domain/repositories/repositorio_grupos_locales.dart';
import '../domain/use_cases/grupo_use_cases.dart';
import '../domain/use_cases/horario_use_cases.dart';
import 'screens/detalle_grupo_screen.dart';
import 'screens/grupos_screen.dart';
import 'viewmodels/grupo_view_model.dart';
import 'viewmodels/horario_view_model.dart';

class CampusFreeApp extends StatefulWidget {
  const CampusFreeApp({
    super.key,
    required this._repositorio,
    required this._repositorioLocal,
  });

  final RepositorioCampus _repositorio;
  final RepositorioGruposLocales _repositorioLocal;

  @override
  State<CampusFreeApp> createState() => _CampusFreeAppState();
}

class _CampusFreeAppState extends State<CampusFreeApp> {
  late final GrupoViewModel _grupoViewModel;
  late final HorarioUseCases _horarioUseCases;

  @override
  void initState() {
    super.initState();
    _grupoViewModel = GrupoViewModel(
      GrupoUseCases(widget._repositorio, widget._repositorioLocal),
    );
    _horarioUseCases = HorarioUseCases(widget._repositorio);
  }

  @override
  void dispose() {
    _grupoViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CampusFree',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176B58)),
        useMaterial3: true,
      ),
      home: GruposScreen(
        viewModel: _grupoViewModel,
        detalleGrupoBuilder: _crearDetalleGrupo,
        supabaseConfigurado: SupabaseRepositorioCampus.configurado,
      ),
    );
  }

  Widget _crearDetalleGrupo(GrupoGuardado grupoGuardado) => _DetalleGrupoRoute(
    key: ValueKey('${grupoGuardado.grupo.id}:${grupoGuardado.usuario.id}'),
    grupoViewModel: _grupoViewModel,
    grupoGuardado: grupoGuardado,
    horarioUseCases: _horarioUseCases,
  );
}

class _DetalleGrupoRoute extends StatefulWidget {
  const _DetalleGrupoRoute({
    super.key,
    required this.grupoViewModel,
    required this.grupoGuardado,
    required this.horarioUseCases,
  });

  final GrupoViewModel grupoViewModel;
  final GrupoGuardado grupoGuardado;
  final HorarioUseCases horarioUseCases;

  @override
  State<_DetalleGrupoRoute> createState() => _DetalleGrupoRouteState();
}

class _DetalleGrupoRouteState extends State<_DetalleGrupoRoute> {
  late final HorarioViewModel _horarioViewModel;

  @override
  void initState() {
    super.initState();
    _horarioViewModel = HorarioViewModel(
      widget.horarioUseCases,
      widget.grupoGuardado.sesion,
    );
  }

  @override
  void dispose() {
    _horarioViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DetalleGrupoScreen(
    viewModel: widget.grupoViewModel,
    grupoGuardado: widget.grupoGuardado,
    horarioViewModel: _horarioViewModel,
  );
}
