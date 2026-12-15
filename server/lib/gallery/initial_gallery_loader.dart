import 'dart:io';

import 'package:path/path.dart' as p;

import '../database/server_database.dart';
import 'gallery_image_types.dart';
import 'gallery_limits.dart';

const String initialGalleryFolderName = 'galeria_inicial';
const Set<String> _extensionesPermitidas = {
  '.jpg',
  '.jpeg',
  '.png',
  '.webp',
};

class InitialGalleryLoadResult {
  final int importadas;
  final List<String> advertencias;

  const InitialGalleryLoadResult({
    required this.importadas,
    required this.advertencias,
  });
}

/// Importa a la galería las fotos nuevas de [directoryPath].
///
/// Cada archivo se registra por nombre y se importa una sola vez: si luego se
/// elimina desde el panel admin, no vuelve a aparecer al reiniciar el servidor.
Future<InitialGalleryLoadResult> loadInitialGallery(
  ServerDatabase db,
  String directoryPath,
) async {
  final directory = Directory(directoryPath);
  if (!directory.existsSync()) {
    return const InitialGalleryLoadResult(importadas: 0, advertencias: []);
  }

  final archivos = directory.listSync().whereType<File>().where((file) {
    final nombre = p.basename(file.path);
    if (nombre.startsWith('.')) return false;
    return _extensionesPermitidas.contains(p.extension(nombre).toLowerCase());
  }).toList()..sort(
    (a, b) => p.basename(a.path).compareTo(p.basename(b.path)),
  );

  final importados = await db.importedGalleryFiles();
  final existentes = await db.listGalleryPhotos();
  var total = existentes.length;
  var importadas = 0;
  final advertencias = <String>[];

  for (final archivo in archivos) {
    final nombre = p.basename(archivo.path);
    if (importados.contains(nombre)) continue;

    if (total >= maxGalleryPhotos) {
      advertencias.add(
        'Galería inicial: se omitió $nombre porque ya hay $maxGalleryPhotos fotos.',
      );
      continue;
    }

    final bytes = await archivo.readAsBytes();
    if (bytes.isEmpty || bytes.length > maxGalleryPhotoBytes) {
      advertencias.add(
        'Galería inicial: se omitió $nombre (tamaño inválido o supera 5 MB).',
      );
      continue;
    }

    final contentType = detectGalleryImageContentType(bytes);
    if (contentType == null) {
      advertencias.add(
        'Galería inicial: se omitió $nombre (formato no soportado).',
      );
      continue;
    }

    final id = 'GAL-INIT-${DateTime.now().microsecondsSinceEpoch}-$importadas';
    final orden = await db.importGalleryPhoto(
      id: id,
      contentType: contentType,
      bytes: bytes,
      nombreArchivo: nombre,
    );
    if (orden != null) {
      importadas++;
      total++;
      importados.add(nombre);
    }
  }

  return InitialGalleryLoadResult(
    importadas: importadas,
    advertencias: advertencias,
  );
}
