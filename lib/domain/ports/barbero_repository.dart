import '../entities/barbero.dart';

abstract class BarberoRepository {
  Future<List<Barbero>> findActivos();

  Future<List<Barbero>> findAll();

  Future<void> crear({
    required String nombre,
    required String usuario,
    required String password,
  });

  Future<void> actualizar({
    required String id,
    required String nombre,
    required String usuario,
    required bool activo,
    String? password,
  });
}
