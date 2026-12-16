import '../../domain/entities/barbero.dart';
import '../../domain/exceptions/domain_exceptions.dart';
import '../../domain/ports/barbero_repository.dart';

/// Adaptador para modo local/memoria: no persiste entre sesiones.
class InMemoryBarberoAdapter implements BarberoRepository {
  final List<Barbero> _barberos = [
    const Barbero(
      id: 'BAR-1',
      nombre: 'Barbero 1',
      usuario: 'barbero1',
      activo: true,
    ),
  ];
  int _secuencia = 1;

  @override
  Future<List<Barbero>> findActivos() async {
    return _barberos.where((barbero) => barbero.activo).toList();
  }

  @override
  Future<List<Barbero>> findAll() async {
    return List.unmodifiable(_barberos);
  }

  @override
  Future<void> crear({
    required String nombre,
    required String usuario,
    required String password,
  }) async {
    final existe = _barberos.any(
      (barbero) => barbero.usuario.toLowerCase() == usuario.toLowerCase(),
    );
    if (existe) {
      throw PersistenceFailureException(
        'Ya existe un barbero con ese usuario.',
      );
    }
    _barberos.add(
      Barbero(
        id: 'BAR-${++_secuencia}',
        nombre: nombre,
        usuario: usuario,
        activo: true,
      ),
    );
  }

  @override
  Future<void> actualizar({
    required String id,
    required String nombre,
    required String usuario,
    required bool activo,
    String? password,
  }) async {
    final index = _barberos.indexWhere((barbero) => barbero.id == id);
    if (index < 0) {
      throw PersistenceFailureException('Barbero no encontrado.');
    }
    final existe = _barberos.any(
      (barbero) =>
          barbero.id != id &&
          barbero.usuario.toLowerCase() == usuario.toLowerCase(),
    );
    if (existe) {
      throw PersistenceFailureException(
        'Ya existe un barbero con ese usuario.',
      );
    }
    _barberos[index] = _barberos[index].copyWith(
      nombre: nombre,
      usuario: usuario,
      activo: activo,
    );
  }
}
