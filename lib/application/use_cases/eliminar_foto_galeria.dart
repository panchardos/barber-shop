import '../../domain/ports/galeria_repository.dart';

class EliminarFotoGaleriaUseCase {
  final GaleriaRepository _galeriaRepository;

  EliminarFotoGaleriaUseCase(this._galeriaRepository);

  Future<void> execute(String id) {
    return _galeriaRepository.eliminar(id);
  }
}
