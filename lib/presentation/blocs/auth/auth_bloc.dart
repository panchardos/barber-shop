import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../application/use_cases/cerrar_sesion_admin.dart';
import '../../../application/use_cases/iniciar_sesion_admin.dart';
import '../../../application/use_cases/observar_sesion_admin.dart';
import '../../../application/use_cases/verificar_sesion_admin.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final IniciarSesionAdminUseCase _iniciarSesion;
  final CerrarSesionAdminUseCase _cerrarSesion;
  final VerificarSesionAdminUseCase _verificarSesion;
  final ObservarSesionAdminUseCase _observarSesion;
  late final StreamSubscription<void> _suscripcionExpiracion;

  AuthBloc(
    this._iniciarSesion,
    this._cerrarSesion,
    this._verificarSesion,
    this._observarSesion,
  ) : super(const AuthInitial()) {
    on<AuthIniciado>(_onIniciado);
    on<AuthLoginSolicitado>(_onLogin);
    on<AuthLogoutSolicitado>(_onLogout);
    on<AuthSesionExpirada>(_onSesionExpirada);
    _suscripcionExpiracion = _observarSesion.execute().listen((_) {
      if (!isClosed) add(const AuthSesionExpirada());
    });
  }

  Future<void> _onIniciado(AuthIniciado event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    try {
      final sesion = _verificarSesion.execute();
      emit(
        sesion == null
            ? const AuthUnauthenticated()
            : AuthAuthenticated(sesion: sesion),
      );
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onLogin(
    AuthLoginSolicitado event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await _iniciarSesion.execute(
        usuario: event.usuario,
        password: event.password,
      );
      final sesion = _verificarSesion.execute();
      emit(
        sesion == null
            ? const AuthUnauthenticated()
            : AuthAuthenticated(sesion: sesion),
      );
    } catch (e) {
      emit(AuthError(e.toString()));
    }
  }

  Future<void> _onLogout(
    AuthLogoutSolicitado event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    try {
      await _cerrarSesion.execute();
    } catch (_) {
      // El token local se limpia igual en el adaptador.
    }
    emit(const AuthUnauthenticated());
  }

  void _onSesionExpirada(
    AuthSesionExpirada event,
    Emitter<AuthState> emit,
  ) {
    if (state is AuthUnauthenticated) return;
    emit(const AuthUnauthenticated());
  }

  @override
  Future<void> close() async {
    await _suscripcionExpiracion.cancel();
    return super.close();
  }
}
