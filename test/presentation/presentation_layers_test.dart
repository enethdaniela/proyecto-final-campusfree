import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('las pantallas no construyen ViewModels ni importan casos de uso', () {
    final directorio = Directory(
      'lib${Platform.pathSeparator}presentation${Platform.pathSeparator}screens',
    );
    final pantallas = directorio.listSync().whereType<File>().where(
      (archivo) => archivo.path.endsWith('.dart'),
    );

    expect(pantallas, isNotEmpty);
    for (final pantalla in pantallas) {
      final codigo = pantalla.readAsStringSync();
      expect(
        codigo,
        isNot(contains('domain/use_cases/')),
        reason:
            '${pantalla.path} no debe depender directamente de casos de uso',
      );
      expect(
        codigo,
        isNot(matches(RegExp(r'\bGrupoViewModel\s*\('))),
        reason: '${pantalla.path} no debe construir GrupoViewModel',
      );
      expect(
        codigo,
        isNot(matches(RegExp(r'\bHorarioViewModel\s*\('))),
        reason: '${pantalla.path} no debe construir HorarioViewModel',
      );
    }
  });
}
