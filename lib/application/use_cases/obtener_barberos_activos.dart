import '../../domain/entities/barbero.dart';
import '../../domain/ports/barbero_repository.dart';

class ObtenerBarberosActivosUseCase {
  final BarberoRepository _barberoRepository;

  ObtenerBarberosActivosUseCase(this._barberoRepository);

  Future<List<Barbero>> execute() {
    return _barberoRepository.findActivos();
  }
}
