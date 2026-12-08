class Grupo {
  Grupo({
    required this.id,
    required String nombre,
    required String codigoInvitacion,
  }) : nombre = nombre.trim(),
       codigoInvitacion = codigoInvitacion.trim() {
    if (id.trim().isEmpty ||
        this.nombre.isEmpty ||
        this.codigoInvitacion.isEmpty) {
      throw ArgumentError('El grupo requiere identificador, nombre y código.');
    }
  }

  final String id;
  final String nombre;
  final String codigoInvitacion;
}
