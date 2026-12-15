import 'dart:async';

class AuthSession {
  String? _token;
  final StreamController<void> _expiraciones =
      StreamController<void>.broadcast();

  String? get token => _token;

  bool get isAuthenticated => _token != null && _token!.isNotEmpty;

  Stream<void> get expiraciones => _expiraciones.stream;

  void setToken(String token) {
    _token = token;
  }

  void clear() {
    _token = null;
  }

  /// Limpia la sesión y notifica que el token dejó de ser válido, por ejemplo
  /// ante un 401 de un endpoint protegido.
  void expire() {
    final teniaSesion = isAuthenticated;
    _token = null;
    if (teniaSesion) {
      _expiraciones.add(null);
    }
  }

  void dispose() {
    _expiraciones.close();
  }
}
