import '../../domain/entities/sesion_usuario.dart';
import '../../domain/ports/auth_repository.dart';

class VerificarSesionAdminUseCase {
  final AuthRepository _authRepository;

  VerificarSesionAdminUseCase(this._authRepository);

  SesionUsuario? execute() {
    return _authRepository.sesionActual;
  }
}
