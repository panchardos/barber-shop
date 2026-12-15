import 'dart:io';

import 'package:barber_shop_server/database/server_database.dart';
import 'package:barber_shop_server/gallery/initial_gallery_loader.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:test/test.dart';

void main() {
  late Directory dir;
  late ServerDatabase db;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('galeria_inicial_');
    db = await ServerDatabase.open(path: inMemoryDatabasePath);
  });

  tearDown(() async {
    await db.close();
    if (dir.existsSync()) {
      await dir.delete(recursive: true);
    }
  });

  List<int> png([int extra = 0]) => [
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
    extra,
  ];

  List<int> jpeg([int extra = 0]) => [0xFF, 0xD8, 0xFF, 0xE0, extra];

  List<int> webp([int extra = 0]) => [
    0x52,
    0x49,
    0x46,
    0x46,
    0,
    0,
    0,
    0,
    0x57,
    0x45,
    0x42,
    0x50,
    extra,
  ];

  test('importa fotos nuevas una sola vez y respeta las eliminadas', () async {
    File(p.join(dir.path, '01.png')).writeAsBytesSync(png(1));
    File(p.join(dir.path, '02.jpg')).writeAsBytesSync(jpeg(2));
    File(p.join(dir.path, '03.png')).writeAsBytesSync([1, 2, 3]);
    File(p.join(dir.path, 'nota.txt')).writeAsStringSync('ignorada');

    final primera = await loadInitialGallery(db, dir.path);
    expect(primera.importadas, 2);
    expect(primera.advertencias, hasLength(1));
    expect(await db.importedGalleryFiles(), {'01.png', '02.jpg'});

    var fotos = await db.listGalleryPhotos();
    expect(fotos, hasLength(2));
    final primeraId = fotos.first['id'] as String;

    await db.deleteGalleryPhoto(primeraId);

    final segunda = await loadInitialGallery(db, dir.path);
    expect(segunda.importadas, 0);

    fotos = await db.listGalleryPhotos();
    expect(fotos, hasLength(1));
    expect(fotos.first['id'], isNot(primeraId));

    File(p.join(dir.path, '04.webp')).writeAsBytesSync(webp(4));
    final tercera = await loadInitialGallery(db, dir.path);
    expect(tercera.importadas, 1);
    expect(await db.listGalleryPhotos(), hasLength(2));
  });

  test('omite archivos inválidos y respeta el máximo de 12 fotos', () async {
    File(p.join(dir.path, '00_invalida.png')).writeAsBytesSync([1, 2, 3]);
    for (var i = 1; i <= 13; i++) {
      final nombre = '${i.toString().padLeft(2, '0')}.png';
      File(p.join(dir.path, nombre)).writeAsBytesSync(png(i));
    }

    final resultado = await loadInitialGallery(db, dir.path);

    expect(resultado.importadas, 12);
    expect(resultado.advertencias, hasLength(2));
    expect(await db.listGalleryPhotos(), hasLength(12));
    expect(
      await db.importedGalleryFiles(),
      isNot(contains('00_invalida.png')),
    );
    expect(await db.importedGalleryFiles(), isNot(contains('13.png')));
  });

  test('devuelve cero si la carpeta inicial no existe', () async {
    final resultado = await loadInitialGallery(
      db,
      p.join(dir.path, 'no_existe'),
    );

    expect(resultado.importadas, 0);
    expect(resultado.advertencias, isEmpty);
  });
}
