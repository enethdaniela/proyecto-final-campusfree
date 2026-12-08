/// Una membresía identificada por alias dentro de un grupo.
class Usuario {
  Usuario({
    required this.id,
    required this.grupoId,
    required String alias,
    this.horarioConfirmado = false,
  }) : alias = alias.trim() {
    if (id.trim().isEmpty || grupoId.trim().isEmpty || this.alias.isEmpty) {
      throw ArgumentError('La membresía requiere identificadores y alias.');
    }
  }

  final String id;
  final String grupoId;
  final String alias;
  final bool horarioConfirmado;
}
