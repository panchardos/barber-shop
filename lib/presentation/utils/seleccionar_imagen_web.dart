import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'imagen_seleccionada.dart';

Future<ImagenSeleccionada?> seleccionarImagen() async {
  final input = web.HTMLInputElement()
    ..type = 'file'
    ..accept = 'image/jpeg,image/png,image/webp';

  final cambio = web.EventStreamProviders.changeEvent.forTarget(input).first;
  input.click();
  await cambio;

  final files = input.files;
  if (files == null || files.length == 0) return null;
  final file = files.item(0);
  if (file == null) return null;

  final reader = web.FileReader();
  final carga = web.EventStreamProviders.loadEvent.forTarget(reader).first;
  reader.readAsArrayBuffer(file);
  await carga;

  final result = reader.result;
  if (result == null) return null;

  final buffer = (result as JSArrayBuffer).toDart;
  return ImagenSeleccionada(
    bytes: buffer.asUint8List(),
    contentType: _inferirContentType(file.name, file.type),
  );
}

String _inferirContentType(String nombre, String declarado) {
  final tipo = declarado.trim().toLowerCase();
  if (tipo.isNotEmpty) return tipo;

  final nombreMin = nombre.toLowerCase();
  if (nombreMin.endsWith('.jpg') || nombreMin.endsWith('.jpeg')) {
    return 'image/jpeg';
  }
  if (nombreMin.endsWith('.png')) return 'image/png';
  if (nombreMin.endsWith('.webp')) return 'image/webp';
  return '';
}
