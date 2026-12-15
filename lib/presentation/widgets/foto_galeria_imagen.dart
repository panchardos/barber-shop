import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class FotoGaleriaImagen extends StatelessWidget {
  final String imagenUrl;
  final BoxFit fit;

  const FotoGaleriaImagen({
    super.key,
    required this.imagenUrl,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    if (imagenUrl.trim().isEmpty) {
      return const _PlaceholderFoto();
    }

    return Image.network(
      imagenUrl,
      fit: fit,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const _PlaceholderFoto(cargando: true);
      },
      errorBuilder: (context, error, stackTrace) =>
          const _PlaceholderFoto(icono: Icons.broken_image_outlined),
    );
  }
}

class _PlaceholderFoto extends StatelessWidget {
  final IconData icono;
  final bool cargando;

  const _PlaceholderFoto({
    this.icono = Icons.image_outlined,
    this.cargando = false,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.grisFondo,
      child: Center(
        child: cargando
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(icono, color: AppColors.grisTexto),
      ),
    );
  }
}
