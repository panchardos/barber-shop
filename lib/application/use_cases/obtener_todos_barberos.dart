import '../../domain/entities/barbero.dart';
import '../../domain/ports/barbero_repository.dart';

class ObtenerTodosBarberosUseCase {
  final BarberoRepository _barberoRepository;

  ObtenerTodosBarberosUseCase(this._barberoRepository);

  Future<List<Barbero>> execute() {
    return _barberoRepository.findAll();
  }
}
