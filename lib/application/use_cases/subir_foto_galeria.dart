import 'dart:typed_data';

import '../../domain/exceptions/domain_exceptions.dart';
import '../../domain/ports/galeria_repository.dart';

class SubirFotoGaleriaUseCase {
  static const int maxBytes = 5 * 1024 * 1024;
  static const int maxFotos = 12;
  static const Set<String> tiposPermitidos = {
    'image/jpeg',
    'image/png',
    'image/webp',
  };

  final GaleriaRepository _galeriaRepository;

  SubirFotoGaleriaUseCase(this._galeriaRepository);

  Future<void> execute({
    required Uint8List bytes,
    required String contentType,
  }) async {
    if (bytes.isEmpty) {
      throw GaleriaInvalidaException('La imagen está vacía.');
    }
    if (bytes.length > maxBytes) {
      throw GaleriaInvalidaException('La imagen supera el máximo de 5 MB.');
    }

    var tipo = contentType.trim().toLowerCase();
    if (tipo == 'image/jpg') tipo = 'image/jpeg';
    if (!tiposPermitidos.contains(tipo)) {
      throw GaleriaInvalidaException('Usá una imagen JPG, PNG o WebP.');
    }

    await _galeriaRepository.subir(bytes: bytes, contentType: tipo);
  }
}
