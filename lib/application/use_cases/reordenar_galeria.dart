import '../../domain/ports/galeria_repository.dart';

class ReordenarGaleriaUseCase {
  final GaleriaRepository _galeriaRepository;

  ReordenarGaleriaUseCase(this._galeriaRepository);

  Future<void> execute(List<String> ids) {
    return _galeriaRepository.reordenar(ids);
  }
}
