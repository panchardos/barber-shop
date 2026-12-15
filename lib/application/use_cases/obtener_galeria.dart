import '../../domain/entities/foto_galeria.dart';
import '../../domain/ports/galeria_repository.dart';

class ObtenerGaleriaUseCase {
  final GaleriaRepository _galeriaRepository;

  ObtenerGaleriaUseCase(this._galeriaRepository);

  Future<List<FotoGaleria>> execute() {
    return _galeriaRepository.findAll();
  }
}
