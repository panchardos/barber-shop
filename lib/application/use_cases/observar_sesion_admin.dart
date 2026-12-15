import 'dart:async';

import '../../domain/ports/auth_repository.dart';

class ObservarSesionAdminUseCase {
  final AuthRepository _authRepository;

  ObservarSesionAdminUseCase(this._authRepository);

  Stream<void> execute() {
    return _authRepository.sesionExpirada;
  }
}
