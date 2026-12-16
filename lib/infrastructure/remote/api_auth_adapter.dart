import 'dart:async';

import '../../domain/entities/sesion_usuario.dart';
import '../../domain/exceptions/domain_exceptions.dart';
import '../../domain/ports/auth_repository.dart';
import 'api_client.dart';
import 'auth_session.dart';

class ApiAuthAdapter implements AuthRepository {
  final ApiClient _client;
  final AuthSession _session;

  ApiAuthAdapter(this._client, this._session);

  @override
  Future<void> login({
    required String usuario,
    required String password,
  }) async {
    try {
      final response = await _client.post(
        '/api/auth/login',
        body: {'usuario': usuario, 'password': password},
      );

      if (response is! Map<String, dynamic> ||
          response['token'] is! String ||
          (response['token'] as String).isEmpty ||
          response['expiresAt'] is! String ||
          response['rol'] is! String) {
        throw AuthenticationFailureException(
          'El servidor no devolvió una sesión válida.',
        );
      }

      final expiresAt = DateTime.tryParse(response['expiresAt'] as String);
      if (expiresAt == null) {
        throw AuthenticationFailureException(
          'El servidor no devolvió un vencimiento válido.',
        );
      }

      final rol = switch (response['rol'] as String) {
        'admin' => RolUsuario.admin,
        'barbero' => RolUsuario.barbero,
        _ => throw AuthenticationFailureException(
          'El servidor no devolvió un rol válido.',
        ),
      };
      final barberoIdRaw = response['barberoId'];
      final barberoId = barberoIdRaw is String && barberoIdRaw.isNotEmpty
          ? barberoIdRaw
          : null;
      final nombreRaw = response['nombre'];
      final nombre = nombreRaw is String && nombreRaw.trim().isNotEmpty
          ? nombreRaw.trim()
          : rol == RolUsuario.admin
          ? 'Administrador'
          : 'Barbero';

      final guardada = _session.setSession(
        token: response['token'] as String,
        expiresAt: expiresAt,
        rol: rol,
        barberoId: barberoId,
        nombre: nombre,
      );
      if (!guardada) {
        throw AuthenticationFailureException(
          'El servidor devolvió una sesión vencida.',
        );
      }
    } on ApiClientException catch (error) {
      throw AuthenticationFailureException(error.message);
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _client.post('/api/auth/logout');
    } catch (_) {
      // El token local se limpia igual.
    } finally {
      _session.clear();
    }
  }

  @override
  bool get estaAutenticado => _session.isAuthenticated;

  @override
  String? get token => _session.token;

  @override
  SesionUsuario? get sesionActual => _session.sesion;

  @override
  Stream<void> get sesionExpirada => _session.expiraciones;
}
