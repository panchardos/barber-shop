import '../../domain/entities/pausa.dart';
import '../../domain/exceptions/domain_exceptions.dart';
import '../../domain/ports/pausa_repository.dart';
import 'api_client.dart';

class ApiPausaAdapter implements PausaRepository {
  final ApiClient _client;

  ApiPausaAdapter(this._client);

  @override
  Future<List<Pausa>> findAll() async {
    try {
      final response = await _client.get('/api/pausas');
      if (response is! List) {
        throw PersistenceFailureException(
          'El servidor devolvió pausas inválidas.',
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
  Future<void> save(Pausa pausa) async {
    try {
      await _client.post(
        '/api/pausas',
        body: {
          'id': pausa.id,
          'tipo': pausa.tipo.name,
          'diasSemana': (pausa.diasSemana.toList()..sort()),
          'fechaInicio': pausa.fechaInicio,
          'fechaFin': pausa.fechaFin,
          'todoElDia': pausa.todoElDia,
          'horaInicio': pausa.horaInicio,
          'horaFin': pausa.horaFin,
          if (pausa.barberoId != null) 'barberoId': pausa.barberoId,
        },
      );
    } on ApiClientException catch (error) {
      throw PersistenceFailureException(error.message);
    }
  }

  @override
  Future<void> delete(String id) async {
    try {
      await _client.delete('/api/pausas/$id');
    } on ApiClientException catch (error) {
      if (error.statusCode == 404) {
        throw PausaNotFoundException(id);
      }
      throw PersistenceFailureException(error.message);
    }
  }

  Pausa _fromJson(Map<String, dynamic> json) {
    final diasRaw = json['diasSemana'];
    final dias = diasRaw is List
        ? diasRaw
              .whereType<num>()
              .map((dia) => dia.toInt())
              .where((dia) => dia >= 1 && dia <= 7)
              .toSet()
        : <int>{};
    final tipo = switch (json['tipo']) {
      'fecha' => TipoPausa.fecha,
      'rango' => TipoPausa.rango,
      _ => TipoPausa.semanal,
    };
    return Pausa(
      id: json['id'] as String,
      tipo: tipo,
      diasSemana: dias,
      fechaInicio: json['fechaInicio'] as String?,
      fechaFin: json['fechaFin'] as String?,
      todoElDia: json['todoElDia'] as bool? ?? false,
      horaInicio: json['horaInicio'] as String?,
      horaFin: json['horaFin'] as String?,
      barberoId: json['barberoId'] as String?,
    );
  }
}
