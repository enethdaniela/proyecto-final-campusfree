import 'package:campusfree/presentation/campusfree_app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_repositories.dart';

void main() {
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
