import 'dart:convert';
import 'dart:typed_data';

import '../../domain/entities/foto_galeria.dart';
import '../../domain/exceptions/domain_exceptions.dart';
import '../../domain/ports/galeria_repository.dart';
import 'api_client.dart';

class ApiGaleriaAdapter implements GaleriaRepository {
  final ApiClient _client;

  ApiGaleriaAdapter(this._client);

  @override
  Future<List<FotoGaleria>> findAll() async {
    try {
      final response = await _client.get('/api/gallery');
      if (response is! List) {
        throw PersistenceFailureException(
          'El servidor devolvió una galería inválida.',
        );
      }
      return response
          .map((item) => _fotoFromJson(item as Map<String, dynamic>))
          .toList();
    } on ApiClientException catch (error) {
      throw PersistenceFailureException(error.message);
    }
  }

  @override
  Future<void> subir({
    required Uint8List bytes,
    required String contentType,
  }) async {
    try {
      await _client.post(
        '/api/gallery',
        body: {
          'contentType': contentType,
          'dataBase64': base64Encode(bytes),
        },
      );
    } on ApiClientException catch (error) {
      throw PersistenceFailureException(error.message);
    }
  }

  @override
  Future<void> eliminar(String id) async {
    try {
      await _client.delete('/api/gallery/$id');
    } on ApiClientException catch (error) {
      if (error.statusCode == 404) {
        throw FotoGaleriaNotFoundException(id);
      }
      throw PersistenceFailureException(error.message);
    }
  }

  @override
  Future<void> reordenar(List<String> ids) async {
    try {
      await _client.put('/api/gallery/order', body: {'ids': ids});
    } on ApiClientException catch (error) {
      throw PersistenceFailureException(error.message);
    }
  }

  FotoGaleria _fotoFromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    return FotoGaleria(
      id: id,
      imagenUrl: _client.baseUrl.resolve('/api/gallery/$id/image').toString(),
      orden: (json['orden'] as num?)?.toInt() ?? 0,
    );
  }
}
