import 'dart:async';

import 'auth_session_storage.dart';

class AuthSession {
  final AuthSessionStorage _storage;
  final DateTime Function() _now;

  String? _token;
  DateTime? _expiresAt;
  Timer? _vencimientoTimer;
  final StreamController<void> _expiraciones =
      StreamController<void>.broadcast();

  AuthSession({AuthSessionStorage? storage, DateTime Function()? now})
    : _storage = storage ?? MemoryAuthSessionStorage(),
      _now = now ?? DateTime.now {
    _restaurarSesion();
  }

  String? get token => _token;

  DateTime? get expiresAt => _expiresAt;

  bool get isAuthenticated =>
      _token != null &&
      _token!.isNotEmpty &&
      _expiresAt != null &&
      _now().isBefore(_expiresAt!);

  Stream<void> get expiraciones => _expiraciones.stream;

  /// Guarda la sesión en memoria y en el almacenamiento persistente.
  /// Devuelve false si el token está vacío o ya venció.
  bool setSession({required String token, required DateTime expiresAt}) {
    if (token.isEmpty || !_now().isBefore(expiresAt)) {
      expire();
      return false;
    }

    _token = token;
    _expiresAt = expiresAt;
    _storage.write(StoredAuthSession(token: token, expiresAt: expiresAt));
    _programarVencimiento();
    return true;
  }

  void clear() {
    _vencimientoTimer?.cancel();
    _vencimientoTimer = null;
    _token = null;
    _expiresAt = null;
    _storage.clear();
  }

  /// Limpia la sesión y notifica que el token dejó de ser válido, por ejemplo
  /// ante un 401 de un endpoint protegido o al vencer el TTL.
  void expire() {
    final teniaSesion = _token != null && _token!.isNotEmpty;
    _vencimientoTimer?.cancel();
    _vencimientoTimer = null;
    _token = null;
    _expiresAt = null;
    _storage.clear();
    if (teniaSesion && !_expiraciones.isClosed) {
      _expiraciones.add(null);
    }
  }

  void dispose() {
    _vencimientoTimer?.cancel();
    _vencimientoTimer = null;
    _expiraciones.close();
  }

  void _restaurarSesion() {
    final guardada = _storage.read();
    if (guardada == null) return;

    if (guardada.token.isEmpty || !_now().isBefore(guardada.expiresAt)) {
      _storage.clear();
      return;
    }

    _token = guardada.token;
    _expiresAt = guardada.expiresAt;
    _programarVencimiento();
  }

  void _programarVencimiento() {
    _vencimientoTimer?.cancel();
    final expira = _expiresAt;
    if (expira == null) return;

    final restante = expira.difference(_now());
    if (restante <= Duration.zero) {
      expire();
      return;
    }
    _vencimientoTimer = Timer(restante, expire);
  }
}
