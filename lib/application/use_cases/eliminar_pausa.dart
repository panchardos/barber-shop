import '../../domain/exceptions/domain_exceptions.dart';
import '../../domain/ports/pausa_repository.dart';

class EliminarPausaUseCase {
  final PausaRepository _pausaRepository;

  EliminarPausaUseCase(this._pausaRepository);

  Future<void> execute(String id) async {
    if (id.trim().isEmpty) {
      throw PausaInvalidaException('El ID de la pausa es inválido.');
    }
    await _pausaRepository.delete(id);
  }
}
