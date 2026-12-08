import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/models/bloque_horario.dart';
import '../../domain/models/hueco_compartido.dart';
import '../../domain/models/propuesta_encuentro.dart';
import '../viewmodels/huecos_view_model.dart';

class HuecosCompartidosScreen extends StatefulWidget {
  const HuecosCompartidosScreen({super.key, required this.viewModel});

  final HuecosViewModel viewModel;

  @override
  State<HuecosCompartidosScreen> createState() =>
      _HuecosCompartidosScreenState();
}

class _HuecosCompartidosScreenState extends State<HuecosCompartidosScreen> {
  final _inicioController = TextEditingController();
  final _finController = TextEditingController();
  final _lugarController = TextEditingController();
  String? _huecoSincronizado;
  String? _errorFormulario;

  @override
  void initState() {
    super.initState();
    unawaited(widget.viewModel.cargar());
  }

  @override
  void didUpdateWidget(covariant HuecosCompartidosScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.viewModel, widget.viewModel)) {
      unawaited(widget.viewModel.cargar());
    }
  }

  @override
  void dispose() {
    _inicioController.dispose();
    _finController.dispose();
    _lugarController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Huecos compartidos y encuentros')),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          _sincronizarRangoSeleccionado();
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Huecos libres compartidos',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (widget.viewModel.cargando && widget.viewModel.huecos.isEmpty)
                const LinearProgressIndicator(),
              if (widget.viewModel.error != null)
                _MensajeError(mensaje: widget.viewModel.error!),
              if (widget.viewModel.huecos.isEmpty && !widget.viewModel.cargando)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No hay huecos disponibles. Confirma los horarios de '
                    'todos los integrantes y vuelve a calcular.',
                  ),
                ),
              if (widget.viewModel.huecos.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  key: ValueKey(
                    widget.viewModel.huecoSeleccionado == null
                        ? null
                        : _claveHueco(widget.viewModel.huecoSeleccionado!),
                  ),
                  initialValue: widget.viewModel.huecoSeleccionado == null
                      ? null
                      : _claveHueco(widget.viewModel.huecoSeleccionado!),
                  decoration: const InputDecoration(
                    labelText: 'Selecciona un hueco (mínimo 30 minutos)',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final hueco in widget.viewModel.huecos)
                      DropdownMenuItem(
                        value: _claveHueco(hueco),
                        child: Text(_etiquetaHueco(hueco)),
                      ),
                  ],
                  onChanged: widget.viewModel.cargando
                      ? null
                      : (clave) {
                          if (clave == null) {
                            return;
                          }
                          final indice = widget.viewModel.huecos.indexWhere(
                            (hueco) => _claveHueco(hueco) == clave,
                          );
                          if (indice < 0) {
                            return;
                          }
                          widget.viewModel.seleccionarHueco(
                            widget.viewModel.huecos[indice],
                          );
                          _sincronizarRangoSeleccionado();
                        },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _inicioController,
                  enabled: !widget.viewModel.cargando,
                  keyboardType: TextInputType.datetime,
                  decoration: const InputDecoration(
                    labelText: 'Inicio (HH:mm)',
                    hintText: '10:00',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _finController,
                  enabled: !widget.viewModel.cargando,
                  keyboardType: TextInputType.datetime,
                  decoration: const InputDecoration(
                    labelText: 'Fin (HH:mm; 24:00 permitido)',
                    hintText: '10:30',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _lugarController,
                  enabled: !widget.viewModel.cargando,
                  decoration: const InputDecoration(
                    labelText: 'Lugar/tema en campus (máximo 60 caracteres)',
                    hintText: 'Biblioteca',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (_errorFormulario != null)
                  _MensajeError(mensaje: _errorFormulario!),
                FilledButton.icon(
                  onPressed: widget.viewModel.cargando ? null : _crearPropuesta,
                  icon: const Icon(Icons.event_available),
                  label: const Text('Proponer encuentro'),
                ),
              ],
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: widget.viewModel.cargando
                    ? null
                    : widget.viewModel.recalcularHuecos,
                icon: const Icon(Icons.refresh),
                label: const Text('Recalcular huecos'),
              ),
              const SizedBox(height: 20),
              Text(
                'Propuestas de encuentro',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (widget.viewModel.propuestas.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Todavía no hay propuestas para este grupo.'),
                ),
              for (final propuesta in widget.viewModel.propuestas)
                _PropuestaCard(
                  propuesta: propuesta,
                  puedeConfirmar: widget.viewModel.puedeConfirmar(propuesta),
                  cargando: widget.viewModel.cargando,
                  onConfirmar: () =>
                      widget.viewModel.confirmarPropuesta(propuesta.id),
                ),
            ],
          );
        },
      ),
    );
  }

  void _sincronizarRangoSeleccionado() {
    final hueco = widget.viewModel.huecoSeleccionado;
    if (hueco == null) {
      _huecoSincronizado = null;
      return;
    }
    final clave = _claveHueco(hueco);
    if (_huecoSincronizado == clave) {
      return;
    }
    _huecoSincronizado = clave;
    _inicioController.text = _hora(hueco.inicio);
    _finController.text = _hora(hueco.fin);
    _errorFormulario = null;
  }

  Future<void> _crearPropuesta() async {
    final inicio = _parsearHora(_inicioController.text);
    final fin = _parsearHora(_finController.text, permitirFinDelDia: true);
    if (inicio == null || fin == null) {
      setState(() {
        _errorFormulario = 'Usa el formato HH:mm para indicar el rango.';
      });
      return;
    }
    setState(() => _errorFormulario = null);
    await widget.viewModel.crearPropuesta(
      inicio: inicio,
      fin: fin,
      lugar: _lugarController.text,
    );
  }
}

class _PropuestaCard extends StatelessWidget {
  const _PropuestaCard({
    required this.propuesta,
    required this.puedeConfirmar,
    required this.cargando,
    required this.onConfirmar,
  });

  final PropuestaEncuentro propuesta;
  final bool puedeConfirmar;
  final bool cargando;
  final VoidCallback onConfirmar;

  @override
  Widget build(BuildContext context) {
    final confirmada = propuesta.estado == EstadoPropuesta.confirmada;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_nombreDia(propuesta.dia)} '
              '${_hora(propuesta.inicio)} - ${_hora(propuesta.fin)}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              '${propuesta.lugar} · propuesta por ${propuesta.aliasCreador}',
            ),
            Text(
              confirmada
                  ? 'Confirmada por ${propuesta.confirmadoPorAlias}'
                  : 'Pendiente de confirmación',
            ),
            if (puedeConfirmar)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: cargando ? null : onConfirmar,
                  icon: const Icon(Icons.check),
                  label: const Text('Confirmar'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MensajeError extends StatelessWidget {
  const _MensajeError({required this.mensaje});

  final String mensaje;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      mensaje,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}

int? _parsearHora(String valor, {bool permitirFinDelDia = false}) {
  final coincidencia = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(valor.trim());
  if (coincidencia == null) {
    return null;
  }
  final hora = int.parse(coincidencia.group(1)!);
  final minuto = int.parse(coincidencia.group(2)!);
  if (permitirFinDelDia && hora == 24 && minuto == 0) {
    return 1440;
  }
  if (hora > 23 || minuto > 59) {
    return null;
  }
  return hora * 60 + minuto;
}

String _etiquetaHueco(HuecoCompartido hueco) =>
    '${_nombreDia(hueco.dia)} ${_hora(hueco.inicio)} - ${_hora(hueco.fin)}';

String _claveHueco(HuecoCompartido hueco) =>
    '${hueco.dia.index}:${hueco.inicio}:${hueco.fin}';

String _hora(int minutos) {
  if (minutos == 1440) {
    return '24:00';
  }
  return '${(minutos ~/ 60).toString().padLeft(2, '0')}:'
      '${(minutos % 60).toString().padLeft(2, '0')}';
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
