import 'package:campusfree/domain/models/grupo.dart';
import 'package:campusfree/domain/models/grupo_guardado.dart';
import 'package:campusfree/domain/models/sesion_participante.dart';
import 'package:campusfree/domain/models/usuario.dart';
import 'package:campusfree/presentation/campusfree_app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_repositories.dart';

void main() {
  testWidgets('abrir grupos distintos muestra integrantes de su propio grupo', (
    tester,
  ) async {
    final repositorio = MemoryCampusRepository();
    final local = MemoryGroupRepository();
    final primerGrupo = _membresia(
      grupoId: 'group-one',
      nombre: 'Grupo uno',
      participantId: 'participant-one',
      alias: 'Luna',
      token: '4aa7a533-698d-4e63-9f3b-060c77827c1d',
    );
    final segundoGrupo = _membresia(
      grupoId: 'group-two',
      nombre: 'Grupo dos',
      participantId: 'participant-two',
      alias: 'Sol',
      token: '4aa7a533-698d-4e63-9f3b-060c77827c2d',
    );
    local.grupos
      ..[primerGrupo.usuario.id] = primerGrupo
      ..[segundoGrupo.usuario.id] = segundoGrupo;
    repositorio.detallesPorGrupo['group-one'] = (
      grupo: primerGrupo.grupo,
      integrantes: [primerGrupo.usuario],
    );
    repositorio.detallesPorGrupo['group-two'] = (
      grupo: segundoGrupo.grupo,
      integrantes: [segundoGrupo.usuario],
    );

    await tester.pumpWidget(
      CampusFreeApp(repositorio: repositorio, repositorioLocal: local),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Grupo uno'));
    await tester.pumpAndSettle();
    expect(find.text('Luna'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Grupo dos'));
    await tester.pumpAndSettle();
    expect(find.text('Sol'), findsOneWidget);
    expect(find.text('Luna'), findsNothing);
  });

  testWidgets('muestra la pantalla de grupos', (tester) async {
    final repositorio = MemoryCampusRepository();
    await tester.pumpWidget(
      CampusFreeApp(
        repositorio: repositorio,
        repositorioLocal: MemoryGroupRepository(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CampusFree'), findsOneWidget);
    expect(find.text('Mis grupos'), findsOneWidget);
    expect(find.text('Crear grupo'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('conserva los formularios cuando falla crear un grupo', (
    tester,
  ) async {
    final repositorio = MemoryCampusRepository()..fallarCrearGrupo = true;
    await tester.pumpWidget(
      CampusFreeApp(
        repositorio: repositorio,
        repositorioLocal: MemoryGroupRepository(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Grupo de estudio');
    await tester.enterText(find.byType(TextField).at(1), 'Luna');
    final boton = find.widgetWithText(FilledButton, 'Crear grupo');
    await tester.ensureVisible(boton);
    await tester.tap(boton);
    await tester.pumpAndSettle();

    expect(find.text('No se pudo crear el grupo.'), findsOneWidget);
    expect(find.byType(TextField).at(0), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
      'Grupo de estudio',
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
      'Luna',
    );
  });
}

GrupoGuardado _membresia({
  required String grupoId,
  required String nombre,
  required String participantId,
  required String alias,
  required String token,
}) {
  final grupo = Grupo(
    id: grupoId,
    nombre: nombre,
    codigoInvitacion: 'CODE${grupoId.toUpperCase()}',
  );
  final usuario = Usuario(id: participantId, grupoId: grupoId, alias: alias);
  return GrupoGuardado(
    grupo: grupo,
    usuario: usuario,
    sesion: SesionParticipante(
      grupoId: grupoId,
      usuarioId: participantId,
      uuid: token,
    ),
  );
}
