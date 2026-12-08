/// Credencial local que el repositorio envía al cuerpo de las RPC.
/// Su valor se excluye de la representación de depuración.
class SesionParticipante {
  SesionParticipante({
    required this.grupoId,
    required this.usuarioId,
    required this.uuid,
  }) {
    if (grupoId.trim().isEmpty || usuarioId.trim().isEmpty) {
      throw ArgumentError('La sesión requiere grupo e integrante.');
    }
    if (!RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-4[0-9a-fA-F]{3}-'
      r'[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
    ).hasMatch(uuid)) {
      throw ArgumentError('La sesión requiere un UUID v4.');
    }
  }

  final String grupoId;
  final String usuarioId;
  final String uuid;

  @override
  String toString() => 'SesionParticipante(credencial reservada)';
}
