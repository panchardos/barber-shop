import 'dart:typed_data';

import '../entities/foto_galeria.dart';

abstract class GaleriaRepository {
  Future<List<FotoGaleria>> findAll();

  Future<void> subir({required Uint8List bytes, required String contentType});

  Future<void> eliminar(String id);

  Future<void> reordenar(List<String> ids);
}
