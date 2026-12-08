import 'bloque_horario.dart';
import 'propuesta_encuentro.dart';

class HuecoCompartido {
  HuecoCompartido({
    required this.dia,
    required this.inicio,
    required this.fin,
  }) {
    PropuestaEncuentro.validarRango(inicio, fin);
  }

  final DiaSemana dia;
  final int inicio;
  final int fin;

  int get duracion => fin - inicio;

  bool contiene({
    required DiaSemana dia,
    required int inicio,
    required int fin,
  }) =>
      this.dia == dia &&
      inicio >= this.inicio &&
      inicio < fin &&
      fin <= this.fin;
}
