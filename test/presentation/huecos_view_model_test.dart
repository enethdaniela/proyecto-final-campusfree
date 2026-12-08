import 'dart:async';

import 'package:campusfree/domain/use_cases/grupo_use_cases.dart';
import 'package:campusfree/domain/use_cases/huecos_use_cases.dart';
import 'package:campusfree/domain/models/propuesta_encuentro.dart';
import 'package:campusfree/domain/models/sesion_participante.dart';
import 'package:campusfree/presentation/viewmodels/huecos_view_model.dart';
import 'package:campusfree/presentation/screens/huecos_compartidos_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/memory_repositories.dart';

void main() {
  test(
    'carga huecos, crea propuesta y permite confirmarla a otro integrante',
    () async {
      final remoto = MemoryCampusRepository();
      final grupos = GrupoUseCases(remoto, MemoryGroupRepository());
      final creador = await grupos.crearGrupo(
        nombre: 'Grupo de estudio',
        alias: 'Luna',
      );
      final integrante = await grupos.unirseAlGrupo(
        codigoInvitacion: creador.grupo.codigoInvitacion,
        alias: 'Sol',
      );
      await remoto.confirmarHorario(creador.sesion);
      await remoto.confirmarHorario(integrante.sesion);

      final creadorViewModel = HuecosViewModel(
        HuecosUseCases(remoto),
        creador.sesion,
      );
      await creadorViewModel.cargar();

      expect(creadorViewModel.huecos, isNotEmpty);
      expect(creadorViewModel.error, isNull);
      await creadorViewModel.crearPropuesta(
        inicio: 600,
        fin: 630,
        lugar: ' Biblioteca ',
      );
      final propuesta = creadorViewModel.propuestas.single;
      expect(propuesta.lugar, 'Biblioteca');
      expect(creadorViewModel.puedeConfirmar(propuesta), isFalse);

      final integranteViewModel = HuecosViewModel(
        HuecosUseCases(remoto),
        integrante.sesion,
      );
      await integranteViewModel.cargar();
      expect(integranteViewModel.puedeConfirmar(propuesta), isTrue);
      await integranteViewModel.confirmarPropuesta(propuesta.id);

      expect(integranteViewModel.propuestas.single.confirmadoPorAlias, 'Sol');
      expect(integranteViewModel.error, isNull);
      creadorViewModel.dispose();
      integranteViewModel.dispose();
    },
  );

  test(
    'limpia huecos y selección cuando un nuevo integrante no confirmó horario',
    () async {
      final remoto = MemoryCampusRepository();
      final grupos = GrupoUseCases(remoto, MemoryGroupRepository());
      final creador = await grupos.crearGrupo(
        nombre: 'Grupo de estudio',
        alias: 'Luna',
      );
      final integrante = await grupos.unirseAlGrupo(
        codigoInvitacion: creador.grupo.codigoInvitacion,
        alias: 'Sol',
      );
      await remoto.confirmarHorario(creador.sesion);
      await remoto.confirmarHorario(integrante.sesion);

      final viewModel = HuecosViewModel(HuecosUseCases(remoto), creador.sesion);
      await viewModel.cargar();
      expect(viewModel.huecos, isNotEmpty);
      expect(viewModel.huecoSeleccionado, isNotNull);

      await grupos.unirseAlGrupo(
        codigoInvitacion: creador.grupo.codigoInvitacion,
        alias: 'Mar',
      );
      await viewModel.recalcularHuecos();

      expect(viewModel.error, contains('Mar'));
      expect(viewModel.huecos, isEmpty);
      expect(viewModel.huecoSeleccionado, isNull);
      viewModel.dispose();
    },
  );

  test('conserva huecos ante un error transitorio al recalcular', () async {
    final remoto = MemoryCampusRepository();
    final grupos = GrupoUseCases(remoto, MemoryGroupRepository());
    final creador = await grupos.crearGrupo(
      nombre: 'Grupo de estudio',
      alias: 'Luna',
    );
    await remoto.confirmarHorario(creador.sesion);

    final viewModel = HuecosViewModel(HuecosUseCases(remoto), creador.sesion);
    await viewModel.cargar();
    final huecosAnteriores = viewModel.huecos;
    final seleccionAnterior = viewModel.huecoSeleccionado;

    remoto.fallarListarIntegrantes = true;
    await viewModel.recalcularHuecos();

    expect(viewModel.error, contains('integrantes'));
    expect(viewModel.huecos, same(huecosAnteriores));
    expect(viewModel.huecoSeleccionado, same(seleccionAnterior));
    viewModel.dispose();
  });

  testWidgets(
    'no notifica después de dispose si la consulta termina tras salir de la ruta',
    (tester) async {
      final remoto = _PendingProposalsRepository();
      final sesion = SesionParticipante(
        grupoId: 'group-1',
        usuarioId: 'participant-1',
        uuid: '4aa7a533-698d-4e63-9f3b-000000000001',
      );
      final viewModel = HuecosViewModel(HuecosUseCases(remoto), sesion);
      final navigatorKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => _HuecosRouteOwner(viewModel: viewModel),
                      ),
                    );
                  },
                  child: const Text('Abrir huecos'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir huecos'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(remoto.propuestas.isCompleted, isFalse);

      navigatorKey.currentState!.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      remoto.propuestas.complete([]);
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
    },
  );
}

class _PendingProposalsRepository extends MemoryCampusRepository {
  final propuestas = Completer<List<PropuestaEncuentro>>();

  @override
  Future<List<PropuestaEncuentro>> listarPropuestas(
    SesionParticipante sesion,
  ) => propuestas.future;
}

class _HuecosRouteOwner extends StatefulWidget {
  const _HuecosRouteOwner({required this.viewModel});

  final HuecosViewModel viewModel;

  @override
  State<_HuecosRouteOwner> createState() => _HuecosRouteOwnerState();
}

class _HuecosRouteOwnerState extends State<_HuecosRouteOwner> {
  @override
  void dispose() {
    widget.viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      HuecosCompartidosScreen(viewModel: widget.viewModel);
}
