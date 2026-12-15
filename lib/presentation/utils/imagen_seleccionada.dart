import 'dart:typed_data';

class ImagenSeleccionada {
  final Uint8List bytes;
  final String contentType;

  const ImagenSeleccionada({required this.bytes, required this.contentType});
}
