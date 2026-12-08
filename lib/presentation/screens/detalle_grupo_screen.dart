import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/models/grupo_guardado.dart';
import '../viewmodels/grupo_view_model.dart';
import '../viewmodels/huecos_view_model.dart';
import '../viewmodels/horario_view_model.dart';
import 'huecos_compartidos_screen.dart';
import 'mi_horario_screen.dart';

class DetalleGrupoScreen extends StatefulWidget {
  const DetalleGrupoScreen({
    super.key,
    required this.viewModel,
    required this.grupoGuardado,
    required this.horarioViewModel,
    required this.huecosViewModel,
  });

  final GrupoViewModel viewModel;
  final GrupoGuardado grupoGuardado;
  final HorarioViewModel horarioViewModel;
  final HuecosViewModel huecosViewModel;

  @override
  State<DetalleGrupoScreen> createState() => _DetalleGrupoScreenState();
}

class _DetalleGrupoScreenState extends State<DetalleGrupoScreen> {
  @override
  void initState() {
    super.initState();
    _cargarDetalleAlFinalDelFrame(widget);
  }

  @override
  void didUpdateWidget(covariant DetalleGrupoScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.viewModel, widget.viewModel) ||
        oldWidget.grupoGuardado.grupo.id != widget.grupoGuardado.grupo.id ||
        oldWidget.grupoGuardado.usuario.id != widget.grupoGuardado.usuario.id) {
      _cargarDetalleAlFinalDelFrame(widget);
    }
  }

  void _cargarDetalleAlFinalDelFrame(DetalleGrupoScreen screen) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(screen.viewModel.cargarDetalle(screen.grupoGuardado.sesion));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de grupo')),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final detalle = widget.viewModel.detallePara(
            widget.grupoGuardado.grupo.id,
          );
          final grupo = detalle.grupo ?? widget.grupoGuardado.grupo;
          final integrantes = detalle.integrantes;
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                grupo.nombre,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Card(
                child: ListTile(
                  title: const Text('Código de invitación'),
                  subtitle: SelectableText(grupo.codigoInvitacion),
                  trailing: IconButton(
                    tooltip: 'Copiar código',
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: grupo.codigoInvitacion),
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Código copiado')),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Integrantes',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (detalle.cargando && integrantes.isEmpty)
                const LinearProgressIndicator(),
              if (detalle.error != null)
                Text(
                  detalle.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              for (final integrante in integrantes)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person_outline),
                  title: Text(integrante.alias),
                  trailing: Text(
                    integrante.horarioConfirmado ? 'Confirmado' : 'Pendiente',
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _abrirHorario,
                icon: const Icon(Icons.calendar_month),
                label: const Text('Mi horario'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _abrirHuecos,
                icon: const Icon(Icons.event_available),
                label: const Text('Huecos libres y propuestas'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _abrirHorario() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => MiHorarioScreen(viewModel: widget.horarioViewModel),
      ),
    );
    if (mounted) {
      await widget.viewModel.cargarDetalle(widget.grupoGuardado.sesion);
    }
  }

  Future<void> _abrirHuecos() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            HuecosCompartidosScreen(viewModel: widget.huecosViewModel),
      ),
    );
  }
}
