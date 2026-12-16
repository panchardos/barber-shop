class Barbero {
  final String id;
  final String nombre;
  final String usuario;
  final bool activo;

  const Barbero({
    required this.id,
    required this.nombre,
    required this.usuario,
    required this.activo,
  });

  Barbero copyWith({String? nombre, String? usuario, bool? activo}) {
    return Barbero(
      id: id,
      nombre: nombre ?? this.nombre,
      usuario: usuario ?? this.usuario,
      activo: activo ?? this.activo,
    );
  }
}
