import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/foto_galeria.dart';
import '../blocs/galeria/galeria_bloc.dart';
import '../blocs/galeria/galeria_event.dart';
import '../blocs/galeria/galeria_state.dart';
import '../theme/app_theme.dart';
import 'foto_galeria_imagen.dart';
import 'foto_galeria_lightbox.dart';
import 'section_title.dart';

class GaleriaPublicaSeccion extends StatelessWidget {
  const GaleriaPublicaSeccion({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GaleriaBloc, GaleriaState>(
      builder: (context, state) {
        return switch (state) {
          GaleriaInitial() || GaleriaLoading() => const _GaleriaCargando(),
          GaleriaError(:final message) => _GaleriaErrorPublica(
            message: message,
            onRetry: () =>
                context.read<GaleriaBloc>().add(const GaleriaCargada()),
          ),
          GaleriaLoaded(:final fotos) => fotos.isEmpty
              ? const SizedBox.shrink()
              : _GaleriaGrilla(fotos: fotos),
        };
      },
    );
  }
}

class _GaleriaCargando extends StatelessWidget {
  const _GaleriaCargando();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle('Nuestro trabajo'),
        SizedBox(
          height: 72,
          child: Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
      ],
    );
  }
}

class _GaleriaGrilla extends StatelessWidget {
  final List<FotoGaleria> fotos;

  const _GaleriaGrilla({required this.fotos});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Nuestro trabajo'),
        LayoutBuilder(
          builder: (context, constraints) {
            final columnas = constraints.maxWidth < 480
                ? 2
                : constraints.maxWidth < 820
                ? 3
                : 4;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: fotos.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columnas,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1,
              ),
              itemBuilder: (context, index) {
                final foto = fotos[index];
                return Semantics(
                  label: 'Ampliar foto de la galería',
                  button: true,
                  image: true,
                  child: GestureDetector(
                    onTap: () => mostrarFotoGaleria(context, foto),
                    child: ClipRRect(
                      key: ValueKey('galeria-publica-${foto.id}'),
                      borderRadius: BorderRadius.circular(10),
                      child: FotoGaleriaImagen(imagenUrl: foto.imagenUrl),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}

class _GaleriaErrorPublica extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _GaleriaErrorPublica({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Nuestro trabajo'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                const Icon(
                  Icons.image_not_supported_outlined,
                  color: AppColors.grisTexto,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.muted,
                ),
                TextButton(
                  onPressed: onRetry,
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
