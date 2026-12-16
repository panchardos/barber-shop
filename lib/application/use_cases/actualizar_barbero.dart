import '../../domain/exceptions/domain_exceptions.dart';
import '../../domain/ports/barbero_repository.dart';

class ActualizarBarberoUseCase {
  final BarberoRepository _barberoRepository;

  ActualizarBarberoUseCase(this._barberoRepository);

  Future<void> execute({
    required String id,
    required String nombre,
    required String usuario,
    required bool activo,
    String? password,
  }) async {
    if (id.trim().isEmpty) {
      throw BarberoInvalidoException('El identificador es obligatorio.');
    }
    if (nombre.trim().isEmpty) {
      throw BarberoInvalidoException('Ingresá el nombre.');
    }
    if (usuario.trim().isEmpty) {
      throw BarberoInvalidoException('Ingresá el usuario.');
    }

    final clave = password == null || password.isEmpty ? null : password;
    await _barberoRepository.actualizar(
      id: id.trim(),
      nombre: nombre.trim(),
      usuario: usuario.trim(),
      activo: activo,
      password: clave,
    );
  }
}
