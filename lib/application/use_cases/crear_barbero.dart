import '../../domain/exceptions/domain_exceptions.dart';
import '../../domain/ports/barbero_repository.dart';

class CrearBarberoUseCase {
  final BarberoRepository _barberoRepository;

  CrearBarberoUseCase(this._barberoRepository);

  Future<void> execute({
    required String nombre,
    required String usuario,
    required String password,
  }) async {
    if (nombre.trim().isEmpty) {
      throw BarberoInvalidoException('Ingresá el nombre.');
    }
    if (usuario.trim().isEmpty) {
      throw BarberoInvalidoException('Ingresá el usuario.');
    }
    if (password.isEmpty) {
      throw BarberoInvalidoException('Ingresá una contraseña.');
    }

    await _barberoRepository.crear(
      nombre: nombre.trim(),
      usuario: usuario.trim(),
      password: password,
    );
  }
}
