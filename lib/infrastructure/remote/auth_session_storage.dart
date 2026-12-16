import '../../domain/entities/sesion_usuario.dart';

class StoredAuthSession {
  final String token;
  final DateTime expiresAt;
  final RolUsuario rol;
  final String? barberoId;
  final String nombre;

  const StoredAuthSession({
    required this.token,
    required this.expiresAt,
    this.rol = RolUsuario.admin,
    this.barberoId,
    this.nombre = 'Administrador',
  });
}

abstract class AuthSessionStorage {
  StoredAuthSession? read();

  void write(StoredAuthSession session);

  void clear();
}

class MemoryAuthSessionStorage implements AuthSessionStorage {
  StoredAuthSession? _session;

  @override
  StoredAuthSession? read() => _session;

  @override
  void write(StoredAuthSession session) {
    _session = session;
  }

  @override
  void clear() {
    _session = null;
  }
}
