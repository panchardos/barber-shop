import 'package:web/web.dart' as web;

import 'auth_session_storage.dart';

const _tokenKey = 'la_nota_admin_token';
const _expiresAtKey = 'la_nota_admin_expires_at';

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

      return StoredAuthSession(token: token, expiresAt: expiresAt);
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
    } catch (_) {
      // No hay nada que limpiar si localStorage está bloqueado.
    }
  }
}
