import '../../domain/entities/pausa.dart';
import '../../domain/ports/pausa_repository.dart';

class ObtenerPausasUseCase {
  final PausaRepository _pausaRepository;

  ObtenerPausasUseCase(this._pausaRepository);

  Future<List<Pausa>> execute() async {
    return await _pausaRepository.findAll();
  }
}
