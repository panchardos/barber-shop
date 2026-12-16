import '../../domain/entities/barbero.dart';
import '../../domain/exceptions/domain_exceptions.dart';
import '../../domain/ports/barbero_repository.dart';
import 'api_client.dart';

class ApiBarberoAdapter implements BarberoRepository {
  final ApiClient _client;

  ApiBarberoAdapter(this._client);

  @override
  Future<List<Barbero>> findActivos() async {
    try {
      final response = await _client.get('/api/barbers/active');
      if (response is! List) {
        throw PersistenceFailureException(
          'El servidor devolvió barberos inválidos.',
        );
      }
      return response
          .map(
            (item) => _fromJson(item as Map<String, dynamic>, publico: true),
          )
          .toList();
    } on ApiClientException catch (error) {
      throw PersistenceFailureException(error.message);
    }
  }

  @override
  Future<List<Barbero>> findAll() async {
    try {
      final response = await _client.get('/api/barbers');
      if (response is! List) {
        throw PersistenceFailureException(
          'El servidor devolvió barberos inválidos.',
        );
      }
      return response
          .map((item) => _fromJson(item as Map<String, dynamic>))
          .toList();
    } on ApiClientException catch (error) {
      throw PersistenceFailureException(error.message);
    }
  }

  @override
  Future<void> crear({
    required String nombre,
    required String usuario,
    required String password,
  }) async {
    try {
      await _client.post(
        '/api/barbers',
        body: {'nombre': nombre, 'usuario': usuario, 'password': password},
      );
    } on ApiClientException catch (error) {
      throw PersistenceFailureException(error.message);
    }
  }

  @override
  Future<void> actualizar({
    required String id,
    required String nombre,
    required String usuario,
    required bool activo,
    String? password,
  }) async {
    try {
      await _client.patch(
        '/api/barbers/$id',
        body: {
          'nombre': nombre,
          'usuario': usuario,
          'activo': activo,
          if (password != null && password.isNotEmpty) 'password': password,
        },
      );
    } on ApiClientException catch (error) {
      throw PersistenceFailureException(error.message);
    }
  }

  Barbero _fromJson(Map<String, dynamic> json, {bool publico = false}) {
    return Barbero(
      id: json['id'] as String,
      nombre: json['nombre'] as String,
      usuario: publico ? '' : (json['usuario'] as String? ?? ''),
      activo: json['activo'] as bool? ?? true,
    );
  }
}
