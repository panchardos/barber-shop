import 'dart:async';

import '../entities/sesion_usuario.dart';

abstract class AuthRepository {
  Future<void> login({required String usuario, required String password});

  Future<void> logout();

  bool get estaAutenticado;

  String? get token;

  SesionUsuario? get sesionActual;

  Stream<void> get sesionExpirada;
}
