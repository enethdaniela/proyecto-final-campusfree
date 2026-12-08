import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/models/grupo_guardado.dart';
import '../viewmodels/grupo_view_model.dart';

class GruposScreen extends StatefulWidget {
  const GruposScreen({
    super.key,
    required this.viewModel,
    required this.detalleGrupoBuilder,
    required this.supabaseConfigurado,
  });

  final GrupoViewModel viewModel;
  final Widget Function(GrupoGuardado grupoGuardado) detalleGrupoBuilder;
  final bool supabaseConfigurado;

  @override
  State<GruposScreen> createState() => _GruposScreenState();
}

class _GruposScreenState extends State<GruposScreen> {
  final _nombreController = TextEditingController();
  final _aliasCrearController = TextEditingController();
  final _codigoController = TextEditingController();
  final _aliasUnirseController = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(widget.viewModel.cargarGrupos());
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _aliasCrearController.dispose();
    _codigoController.dispose();
    _aliasUnirseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('CampusFree')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListenableBuilder(
              listenable: widget.viewModel,
              builder: (context, _) => ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Mis grupos',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  if (!widget.supabaseConfigurado)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Text(
                          'Configura SUPABASE_URL y SUPABASE_ANON_KEY para '
                          'crear grupos y sincronizar horarios.',
                        ),
                      ),
                    ),
                  if (widget.viewModel.error != null)
                    _ErrorMessage(message: widget.viewModel.error!),
                  if (widget.viewModel.cargando &&
                      widget.viewModel.grupos.isEmpty)
                    const LinearProgressIndicator(),
                  if (widget.viewModel.grupos.isEmpty &&
                      !widget.viewModel.cargando)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Text('Todavía no tienes grupos guardados.'),
                    ),
                  for (final grupo in widget.viewModel.grupos)
                    _GrupoCard(
                      grupoGuardado: grupo,
                      onTap: () => _abrirDetalle(grupo),
                    ),
                  const SizedBox(height: 12),
                  _FormularioGrupo(
                    titulo: 'Crear grupo',
                    campos: [
                      TextField(
                        controller: _nombreController,
                        decoration: const InputDecoration(
                          labelText: 'Nombre del grupo',
                          border: OutlineInputBorder(),
                        ),
                        textInputAction: TextInputAction.next,
                      ),
                      TextField(
                        controller: _aliasCrearController,
                        decoration: const InputDecoration(
                          labelText: 'Tu alias',
                          border: OutlineInputBorder(),
                        ),
                        textInputAction: TextInputAction.done,
                      ),
                    ],
                    boton: 'Crear grupo',
                    cargando: widget.viewModel.cargando,
                    onEnviar: _crearGrupo,
                  ),
                  const SizedBox(height: 16),
                  _FormularioGrupo(
                    titulo: 'Unirme a un grupo',
                    campos: [
                      TextField(
                        controller: _codigoController,
                        decoration: const InputDecoration(
                          labelText: 'Código de invitación',
                          border: OutlineInputBorder(),
                        ),
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                      ),
                      TextField(
                        controller: _aliasUnirseController,
                        decoration: const InputDecoration(
                          labelText: 'Tu alias',
                          border: OutlineInputBorder(),
                        ),
                        textInputAction: TextInputAction.done,
                      ),
                    ],
                    boton: 'Unirme',
                    cargando: widget.viewModel.cargando,
                    onEnviar: _unirse,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _crearGrupo() async {
    final grupo = await widget.viewModel.crearGrupo(
      nombre: _nombreController.text,
      alias: _aliasCrearController.text,
    );
    if (!mounted) {
      return;
    }
    if (grupo == null) {
      _mostrarError();
      return;
    }
    _nombreController.clear();
    _aliasCrearController.clear();
    await _abrirDetalle(grupo);
  }

  Future<void> _unirse() async {
    final grupo = await widget.viewModel.unirseAlGrupo(
      codigoInvitacion: _codigoController.text,
      alias: _aliasUnirseController.text,
    );
    if (!mounted) {
      return;
    }
    if (grupo == null) {
      _mostrarError();
      return;
    }
    _codigoController.clear();
    _aliasUnirseController.clear();
    await _abrirDetalle(grupo);
  }

  Future<void> _abrirDetalle(GrupoGuardado grupo) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => widget.detalleGrupoBuilder(grupo)),
    );
  }

  void _mostrarError() {
    final mensaje = widget.viewModel.error;
    if (mensaje != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensaje)));
    }
  }
}

class _GrupoCard extends StatelessWidget {
  const _GrupoCard({required this.grupoGuardado, required this.onTap});

  final GrupoGuardado grupoGuardado;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(grupoGuardado.grupo.nombre),
        subtitle: Text('Tu alias: ${grupoGuardado.usuario.alias}'),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _FormularioGrupo extends StatelessWidget {
  const _FormularioGrupo({
    required this.titulo,
    required this.campos,
    required this.boton,
    required this.cargando,
    required this.onEnviar,
  });

  final String titulo;
  final List<Widget> campos;
  final String boton;
  final bool cargando;
  final VoidCallback onEnviar;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(titulo, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            for (final campo in campos) ...[campo, const SizedBox(height: 12)],
            FilledButton(
              onPressed: cargando ? null : onEnviar,
              child: Text(boton),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorMessage extends StatelessWidget {
  const _ErrorMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}
