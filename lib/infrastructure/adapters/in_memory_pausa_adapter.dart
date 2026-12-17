import '../../domain/entities/pausa.dart';
import '../../domain/exceptions/domain_exceptions.dart';
import '../../domain/ports/pausa_repository.dart';

class InMemoryPausaAdapter implements PausaRepository {
  final List<Pausa> _pausas = [];

  List<Pausa> get pausas => List.unmodifiable(_pausas);

  @override
  Future<void> save(Pausa pausa) async {
    final index = _pausas.indexWhere((p) => p.id == pausa.id);
    if (index >= 0) {
      _pausas[index] = pausa;
    } else {
      _pausas.add(pausa);
    }
  }

  @override
  Future<void> delete(String id) async {
    final index = _pausas.indexWhere((p) => p.id == id);
    if (index < 0) {
      throw PausaNotFoundException(id);
    }
    _pausas.removeAt(index);
  }

  @override
  Future<List<Pausa>> findAll() async {
    return List.unmodifiable(_pausas);
  }
}
