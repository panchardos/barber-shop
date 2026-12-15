import 'dart:typed_data';

import '../../domain/entities/foto_galeria.dart';
import '../../domain/exceptions/domain_exceptions.dart';
import '../../domain/ports/galeria_repository.dart';

/// Adaptador para modo local/memoria: las fotos no persisten entre sesiones.
class InMemoryGaleriaAdapter implements GaleriaRepository {
  static const int maxFotos = 12;

  final List<FotoGaleria> _fotos = [];
  int _secuencia = 0;

  List<FotoGaleria> get fotos => List.unmodifiable(_fotos);

  @override
  Future<List<FotoGaleria>> findAll() async {
    final ordenadas = [..._fotos]..sort((a, b) => a.orden.compareTo(b.orden));
    return List.unmodifiable(ordenadas);
  }

  @override
  Future<void> subir({
    required Uint8List bytes,
    required String contentType,
  }) async {
    if (_fotos.length >= maxFotos) {
      throw PersistenceFailureException(
        'La galería permite hasta $maxFotos fotos.',
      );
    }
    final id = 'GAL-${++_secuencia}';
    _fotos.add(FotoGaleria(id: id, imagenUrl: '', orden: _fotos.length));
  }

  @override
  Future<void> eliminar(String id) async {
    final index = _fotos.indexWhere((foto) => foto.id == id);
    if (index < 0) {
      throw FotoGaleriaNotFoundException(id);
    }
    _fotos.removeAt(index);
    _reindexar();
  }

  @override
  Future<void> reordenar(List<String> ids) async {
    if (ids.length != _fotos.length || ids.toSet().length != ids.length) {
      throw PersistenceFailureException('La lista de fotos es inválida.');
    }

    final porId = {for (final foto in _fotos) foto.id: foto};
    final reordenadas = <FotoGaleria>[];
    for (var i = 0; i < ids.length; i++) {
      final foto = porId[ids[i]];
      if (foto == null) {
        throw PersistenceFailureException('La lista de fotos es inválida.');
      }
      reordenadas.add(
        FotoGaleria(id: foto.id, imagenUrl: foto.imagenUrl, orden: i),
      );
    }

    _fotos
      ..clear()
      ..addAll(reordenadas);
  }

  void _reindexar() {
    for (var i = 0; i < _fotos.length; i++) {
      final foto = _fotos[i];
      _fotos[i] = FotoGaleria(
        id: foto.id,
        imagenUrl: foto.imagenUrl,
        orden: i,
      );
    }
  }
}
