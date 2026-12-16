sealed class BarberosAdminEvent {
  const BarberosAdminEvent();
}

final class BarberosAdminCargados extends BarberosAdminEvent {
  const BarberosAdminCargados();
}

final class BarberoAgregado extends BarberosAdminEvent {
  final String nombre;
  final String usuario;
  final String password;

  const BarberoAgregado({
    required this.nombre,
    required this.usuario,
    required this.password,
  });
}

final class BarberoActualizado extends BarberosAdminEvent {
  final String id;
  final String nombre;
  final String usuario;
  final bool activo;
  final String? password;

  const BarberoActualizado({
    required this.id,
    required this.nombre,
    required this.usuario,
    required this.activo,
    this.password,
  });
}

final class BarberosAdminMensajeLimpiado extends BarberosAdminEvent {
  const BarberosAdminMensajeLimpiado();
}
