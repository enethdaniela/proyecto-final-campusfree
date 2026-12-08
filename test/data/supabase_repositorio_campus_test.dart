import 'package:campusfree/data/repositories/supabase_repositorio_campus.dart';
import 'package:campusfree/domain/models/sesion_participante.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'reporta configuración ausente antes de requerir un cliente Supabase',
    () async {
      if (SupabaseRepositorioCampus.configurado) {
        return;
      }
      final repositorio = SupabaseRepositorioCampus();
      final sesion = SesionParticipante(
        grupoId: 'group-1',
        usuarioId: 'participant-1',
        uuid: '4aa7a533-698d-4e63-9f3b-060c77827c1d',
      );

      await expectLater(
        repositorio.obtenerGrupo(sesion),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'mensaje',
            contains('SUPABASE_URL'),
          ),
        ),
      );
    },
  );
}
