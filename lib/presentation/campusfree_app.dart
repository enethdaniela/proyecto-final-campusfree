import 'package:flutter/material.dart';

import '../data/repositories/supabase_repositorio_campus.dart';
import '../domain/models/grupo_guardado.dart';
import '../domain/repositories/repositorio_campus.dart';
import '../domain/repositories/repositorio_grupos_locales.dart';
import '../domain/use_cases/grupo_use_cases.dart';
import '../domain/use_cases/huecos_use_cases.dart';
import '../domain/use_cases/horario_use_cases.dart';
import 'screens/detalle_grupo_screen.dart';
import 'screens/grupos_screen.dart';
import 'viewmodels/grupo_view_model.dart';
import 'viewmodels/huecos_view_model.dart';
import 'viewmodels/horario_view_model.dart';

class CampusFreeApp extends StatefulWidget {
  const CampusFreeApp({
    super.key,
    required this.repositorio,
    required this.repositorioLocal,
  });

  final RepositorioCampus repositorio;
  final RepositorioGruposLocales repositorioLocal;

  @override
  State<CampusFreeApp> createState() => _CampusFreeAppState();
}

class _CampusFreeAppState extends State<CampusFreeApp> {
  late final GrupoViewModel _grupoViewModel;
  late final HorarioUseCases _horarioUseCases;
  late final HuecosUseCases _huecosUseCases;

  @override
  void initState() {
    super.initState();
    _grupoViewModel = GrupoViewModel(
      GrupoUseCases(widget.repositorio, widget.repositorioLocal),
    );
    _horarioUseCases = HorarioUseCases(widget.repositorio);
    _huecosUseCases = HuecosUseCases(widget.repositorio);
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
    huecosUseCases: _huecosUseCases,
  );
}

class _DetalleGrupoRoute extends StatefulWidget {
  const _DetalleGrupoRoute({
    super.key,
    required this.grupoViewModel,
    required this.grupoGuardado,
    required this.horarioUseCases,
    required this.huecosUseCases,
  });

  final GrupoViewModel grupoViewModel;
  final GrupoGuardado grupoGuardado;
  final HorarioUseCases horarioUseCases;
  final HuecosUseCases huecosUseCases;

  @override
  State<_DetalleGrupoRoute> createState() => _DetalleGrupoRouteState();
}

class _DetalleGrupoRouteState extends State<_DetalleGrupoRoute> {
  late final HorarioViewModel _horarioViewModel;
  late final HuecosViewModel _huecosViewModel;

  @override
  void initState() {
    super.initState();
    _horarioViewModel = HorarioViewModel(
      widget.horarioUseCases,
      widget.grupoGuardado.sesion,
    );
    _huecosViewModel = HuecosViewModel(
      widget.huecosUseCases,
      widget.grupoGuardado.sesion,
    );
  }

  @override
  void dispose() {
    _horarioViewModel.dispose();
    _huecosViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DetalleGrupoScreen(
    viewModel: widget.grupoViewModel,
    grupoGuardado: widget.grupoGuardado,
    horarioViewModel: _horarioViewModel,
    huecosViewModel: _huecosViewModel,
  );
}
