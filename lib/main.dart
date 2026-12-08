import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data/local/repositorio_grupos_locales.dart';
import 'data/repositories/supabase_repositorio_campus.dart';
import 'presentation/campusfree_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (SupabaseRepositorioCampus.configurado) {
    await Supabase.initialize(
      url: SupabaseRepositorioCampus.supabaseUrl,
      publishableKey: SupabaseRepositorioCampus.supabaseAnonKey,
    );
  }
  runApp(
    CampusFreeApp(
      repositorio: SupabaseRepositorioCampus(),
      repositorioLocal: RepositorioGruposLocales(),
    ),
  );
}
