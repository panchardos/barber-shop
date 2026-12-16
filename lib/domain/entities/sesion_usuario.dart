enum RolUsuario { admin, barbero }

class SesionUsuario {
  final RolUsuario rol;
  final String? barberoId;
  final String nombre;

  const SesionUsuario({
    required this.rol,
    this.barberoId,
    required this.nombre,
  });

  bool get esAdmin => rol == RolUsuario.admin;

  bool get esBarbero => rol == RolUsuario.barbero;
}
