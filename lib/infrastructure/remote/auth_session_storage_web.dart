import 'package:web/web.dart' as web;

import '../../domain/entities/sesion_usuario.dart';
import 'auth_session_storage.dart';

const _tokenKey = 'la_nota_admin_token';
const _expiresAtKey = 'la_nota_admin_expires_at';
const _rolKey = 'la_nota_admin_rol';
const _barberoIdKey = 'la_nota_admin_barbero_id';
const _nombreKey = 'la_nota_admin_nombre';

AuthSessionStorage crearAuthSessionStorage() => WebAuthSessionStorage();

class WebAuthSessionStorage implements AuthSessionStorage {
  @override
  StoredAuthSession? read() {
    try {
      final storage = web.window.localStorage;
      final token = storage.getItem(_tokenKey);
      final expiraRaw = storage.getItem(_expiresAtKey);

      if (token == null || token.isEmpty || expiraRaw == null) return null;

      final expiresAt = DateTime.tryParse(expiraRaw);
      if (expiresAt == null) {
        clear();
        return null;
      }

      final rolRaw = storage.getItem(_rolKey);
      final rol = RolUsuario.values.firstWhere(
        (value) => value.name == rolRaw,
        orElse: () => RolUsuario.admin,
      );
      final barberoIdRaw = storage.getItem(_barberoIdKey);

      return StoredAuthSession(
        token: token,
        expiresAt: expiresAt,
        rol: rol,
        barberoId: barberoIdRaw == null || barberoIdRaw.isEmpty
            ? null
            : barberoIdRaw,
        nombre: storage.getItem(_nombreKey) ?? 'Administrador',
      );
    } catch (_) {
      // Si el navegador bloquea localStorage, no hay sesión persistida.
      return null;
    }
  }

  @override
  void write(StoredAuthSession session) {
    try {
      final storage = web.window.localStorage;
      storage.setItem(_tokenKey, session.token);
      storage.setItem(
        _expiresAtKey,
        session.expiresAt.toUtc().toIso8601String(),
      );
      storage.setItem(_rolKey, session.rol.name);
      final barberoId = session.barberoId;
      if (barberoId == null || barberoId.isEmpty) {
        storage.removeItem(_barberoIdKey);
      } else {
        storage.setItem(_barberoIdKey, barberoId);
      }
      storage.setItem(_nombreKey, session.nombre);
    } catch (_) {
      // La sesión sigue viva en memoria aunque no se pueda persistir.
    }
  }

  @override
  void clear() {
    try {
      final storage = web.window.localStorage;
      storage.removeItem(_tokenKey);
      storage.removeItem(_expiresAtKey);
      storage.removeItem(_rolKey);
      storage.removeItem(_barberoIdKey);
      storage.removeItem(_nombreKey);
    } catch (_) {
      // No hay nada que limpiar si localStorage está bloqueado.
    }
  }
}
