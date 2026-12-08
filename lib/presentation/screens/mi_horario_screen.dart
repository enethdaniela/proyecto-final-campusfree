import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/models/bloque_horario.dart';
import '../viewmodels/horario_view_model.dart';

class MiHorarioScreen extends StatefulWidget {
  const MiHorarioScreen({super.key, required this.viewModel});

  final HorarioViewModel viewModel;

  @override
  State<MiHorarioScreen> createState() => _MiHorarioScreenState();
}

class _MiHorarioScreenState extends State<MiHorarioScreen> {
  @override
  void initState() {
    super.initState();
    _cargarAlFinalDelFrame(widget.viewModel);
  }

  @override
  void didUpdateWidget(covariant MiHorarioScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.viewModel, widget.viewModel)) {
      _cargarAlFinalDelFrame(widget.viewModel);
    }
  }

  void _cargarAlFinalDelFrame(HorarioViewModel viewModel) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(viewModel.cargar());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi horario semanal')),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            DropdownButtonFormField<DiaSemana>(
              initialValue: widget.viewModel.diaSeleccionado,
              decoration: const InputDecoration(
                labelText: 'Día',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final dia in DiaSemana.values)
                  DropdownMenuItem(value: dia, child: Text(_nombreDia(dia))),
              ],
              onChanged: widget.viewModel.cargando
                  ? null
                  : (dia) {
                      if (dia != null) {
                        widget.viewModel.seleccionarDia(dia);
                      }
                    },
            ),
            const SizedBox(height: 12),
            if (widget.viewModel.horario?.confirmado == true)
              const Text('Horario confirmado')
            else
              const Text('Horario pendiente de confirmar'),
            if (widget.viewModel.error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  widget.viewModel.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (widget.viewModel.cargando && widget.viewModel.horario == null)
              const LinearProgressIndicator(),
            const SizedBox(height: 8),
            for (final bloque in widget.viewModel.bloquesDelDia)
              Card(
                child: ListTile(
                  title: Text(
                    '${_hora(bloque.inicio)} - ${_hora(bloque.fin)}'
                    '${bloque.cruzaMedianoche ? '  +1 día' : ''}',
                  ),
                  trailing: Wrap(
                    children: [
                      IconButton(
                        tooltip: 'Editar bloque',
                        onPressed:
                            widget.viewModel.cargando ||
                                widget.viewModel.horario == null
                            ? null
                            : () => _editar(bloque),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Eliminar bloque',
                        onPressed:
                            widget.viewModel.cargando ||
                                widget.viewModel.horario == null
                            ? null
                            : () => widget.viewModel.eliminarBloque(bloque),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
              ),
            if (widget.viewModel.bloquesDelDia.isEmpty &&
                widget.viewModel.horario != null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('No hay bloques ocupados este día.'),
              ),
            OutlinedButton.icon(
              onPressed:
                  widget.viewModel.cargando || widget.viewModel.horario == null
                  ? null
                  : _agregar,
              icon: const Icon(Icons.add),
              label: const Text('Agregar bloque'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed:
                  widget.viewModel.cargando || widget.viewModel.horario == null
                  ? null
                  : widget.viewModel.confirmarHorario,
              child: const Text('Confirmar horario'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _agregar() async {
    final rango = await _pedirRango(context);
    if (rango != null && mounted) {
      await widget.viewModel.agregarBloque(inicio: rango.$1, fin: rango.$2);
    }
  }

  Future<void> _editar(BloqueHorario bloque) async {
    final rango = await _pedirRango(
      context,
      inicio: bloque.inicio,
      fin: bloque.fin,
      editar: true,
    );
    if (rango != null && mounted) {
      await widget.viewModel.editarBloque(
        bloque: bloque,
        inicio: rango.$1,
        fin: rango.$2,
      );
    }
  }
}

Future<(int, int)?> _pedirRango(
  BuildContext context, {
  int inicio = 540,
  int fin = 600,
  bool editar = false,
}) async {
  TimeOfDay horaInicio = _timeOfDay(inicio);
  TimeOfDay horaFin = _timeOfDay(fin);
  bool finDelDia = fin == 1440;
  return showDialog<(int, int)>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(editar ? 'Editar bloque' : 'Agregar bloque'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Inicio'),
              trailing: TextButton(
                onPressed: () async {
                  final hora = await showTimePicker(
                    context: context,
                    initialTime: horaInicio,
                  );
                  if (hora != null) {
                    setState(() => horaInicio = hora);
                  }
                },
                child: Text(horaInicio.format(context)),
              ),
            ),
            ListTile(
              title: const Text('Fin'),
              trailing: TextButton(
                onPressed: () async {
                  final hora = await showTimePicker(
                    context: context,
                    initialTime: horaFin,
                  );
                  if (hora != null) {
                    setState(() {
                      horaFin = hora;
                      finDelDia = false;
                    });
                  }
                },
                child: Text(finDelDia ? '24:00' : horaFin.format(context)),
              ),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Termina a las 24:00'),
              value: finDelDia,
              onChanged: (value) => setState(() => finDelDia = value ?? false),
            ),
            const Text(
              'Si el fin es anterior al inicio, termina al día siguiente.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, (
              horaInicio.hour * 60 + horaInicio.minute,
              finDelDia ? 1440 : horaFin.hour * 60 + horaFin.minute,
            )),
            child: const Text('Guardar'),
          ),
        ],
      ),
    ),
  );
}

TimeOfDay _timeOfDay(int minutes) {
  if (minutes == 1440) {
    return const TimeOfDay(hour: 23, minute: 59);
  }
  return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
}

String _hora(int minutos) {
  if (minutos == 1440) {
    return '24:00';
  }
  final hora = (minutos ~/ 60).toString().padLeft(2, '0');
  final minuto = (minutos % 60).toString().padLeft(2, '0');
  return '$hora:$minuto';
}

String _nombreDia(DiaSemana dia) => switch (dia) {
  DiaSemana.lunes => 'Lunes',
  DiaSemana.martes => 'Martes',
  DiaSemana.miercoles => 'Miércoles',
  DiaSemana.jueves => 'Jueves',
  DiaSemana.viernes => 'Viernes',
  DiaSemana.sabado => 'Sábado',
  DiaSemana.domingo => 'Domingo',
};
