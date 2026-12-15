import 'dart:typed_data';

sealed class GaleriaEvent {
  const GaleriaEvent();
}

final class GaleriaCargada extends GaleriaEvent {
  const GaleriaCargada();
}

final class GaleriaFotoSubida extends GaleriaEvent {
  final Uint8List bytes;
  final String contentType;

  const GaleriaFotoSubida({required this.bytes, required this.contentType});
}

final class GaleriaFotoEliminada extends GaleriaEvent {
  final String id;

  const GaleriaFotoEliminada(this.id);
}

final class GaleriaFotoMovida extends GaleriaEvent {
  final String id;
  final int direccion;

  const GaleriaFotoMovida({required this.id, required this.direccion});
}

final class GaleriaMensajeLimpiado extends GaleriaEvent {
  const GaleriaMensajeLimpiado();
}
