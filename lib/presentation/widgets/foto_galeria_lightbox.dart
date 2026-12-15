import 'package:flutter/material.dart';

import '../../domain/entities/foto_galeria.dart';
import 'foto_galeria_imagen.dart';

Future<void> mostrarFotoGaleria(
  BuildContext context,
  FotoGaleria foto,
) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.75),
    builder: (_) => FotoGaleriaLightbox(
      key: const ValueKey('foto-galeria-lightbox'),
      foto: foto,
    ),
  );
}

class FotoGaleriaLightbox extends StatelessWidget {
  final FotoGaleria foto;

  const FotoGaleriaLightbox({super.key, required this.foto});

  @override
  Widget build(BuildContext context) {
    final tamano = MediaQuery.sizeOf(context);
    final anchoMaximo = tamano.width * 0.9;
    final altoMaximo = tamano.height * 0.8;

    return Center(
      child: ConstrainedBox(
        key: const ValueKey('foto-galeria-lightbox-imagen'),
        constraints: BoxConstraints(
          maxWidth: anchoMaximo,
          maxHeight: altoMaximo,
        ),
        child: GestureDetector(
          onTap: () {},
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: FotoGaleriaImagen(
              imagenUrl: foto.imagenUrl,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}
