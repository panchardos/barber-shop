import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../application/use_cases/subir_foto_galeria.dart';
import '../../domain/entities/foto_galeria.dart';
import '../../injection_container.dart';
import '../blocs/galeria/galeria_bloc.dart';
import '../blocs/galeria/galeria_event.dart';
import '../blocs/galeria/galeria_state.dart';
import '../theme/app_theme.dart';
import '../utils/seleccionar_imagen.dart';
import '../widgets/admin_scaffold.dart';
import '../widgets/foto_galeria_imagen.dart';
import '../widgets/section_title.dart';

class GaleriaAdminPage extends StatelessWidget {
  const GaleriaAdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<GaleriaBloc>()..add(const GaleriaCargada()),
      child: const _GaleriaAdminView(),
    );
  }
}

class _GaleriaAdminView extends StatelessWidget {
  const _GaleriaAdminView();

  Future<void> _subirFoto(BuildContext context) async {
    if (!kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'La selección de imágenes está disponible en la versión web.',
          ),
        ),
      );
      return;
    }

    final imagen = await seleccionarImagen();
    if (imagen == null || !context.mounted) return;

    context.read<GaleriaBloc>().add(
      GaleriaFotoSubida(
        bytes: imagen.bytes,
        contentType: imagen.contentType,
      ),
    );
  }

  Future<void> _eliminarFoto(BuildContext context, FotoGaleria foto) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar foto'),
        content: const Text('¿Querés eliminar esta foto de la galería?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmado == true && context.mounted) {
      context.read<GaleriaBloc>().add(GaleriaFotoEliminada(foto.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<GaleriaBloc, GaleriaState>(
      listenWhen: (previous, current) =>
          current is GaleriaLoaded &&
          (current.errorMessage != null || current.successMessage != null),
      listener: (context, state) {
        if (state is! GaleriaLoaded) return;
        final mensaje = state.errorMessage ?? state.successMessage;
        if (mensaje == null) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(mensaje)));
        context.read<GaleriaBloc>().add(const GaleriaMensajeLimpiado());
      },
      child: BlocBuilder<GaleriaBloc, GaleriaState>(
        builder: (context, state) {
          return AdminScaffold(
            selected: AdminSection.galeria,
            body: switch (state) {
              GaleriaInitial() || GaleriaLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
              GaleriaError(:final message) => _GaleriaAdminError(
                message: message,
                onRetry: () =>
                    context.read<GaleriaBloc>().add(const GaleriaCargada()),
              ),
              GaleriaLoaded() => _contenido(context, state),
            },
          );
        },
      ),
    );
  }

  Widget _contenido(BuildContext context, GaleriaLoaded state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            'Galería de fotos',
            trailing: Text(
              '${state.fotos.length} / ${SubirFotoGaleriaUseCase.maxFotos}',
              style: AppTextStyles.muted,
            ),
          ),
          const Text(
            'JPG, PNG o WebP. Máximo 5 MB por foto.',
            style: AppTextStyles.muted,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: state.guardando ? null : () => _subirFoto(context),
            icon: const Icon(Icons.upload_outlined),
            label: const Text('SUBIR FOTO'),
          ),
          const SizedBox(height: 16),
          if (state.guardando)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: LinearProgressIndicator(minHeight: 2),
            ),
          if (state.fotos.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Text(
                'No hay fotos en la galería.',
                textAlign: TextAlign.center,
                style: AppTextStyles.muted,
              ),
            )
          else
            ...state.fotos.indexed.map(
              (entrada) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _FotoAdminCard(
                  foto: entrada.$2,
                  indice: entrada.$1,
                  total: state.fotos.length,
                  bloqueado: state.guardando,
                  onSubir: () => context.read<GaleriaBloc>().add(
                    GaleriaFotoMovida(id: entrada.$2.id, direccion: -1),
                  ),
                  onBajar: () => context.read<GaleriaBloc>().add(
                    GaleriaFotoMovida(id: entrada.$2.id, direccion: 1),
                  ),
                  onEliminar: () => _eliminarFoto(context, entrada.$2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FotoAdminCard extends StatelessWidget {
  final FotoGaleria foto;
  final int indice;
  final int total;
  final bool bloqueado;
  final VoidCallback onSubir;
  final VoidCallback onBajar;
  final VoidCallback onEliminar;

  const _FotoAdminCard({
    required this.foto,
    required this.indice,
    required this.total,
    required this.bloqueado,
    required this.onSubir,
    required this.onBajar,
    required this.onEliminar,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              height: 64,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: FotoGaleriaImagen(imagenUrl: foto.imagenUrl),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Foto ${indice + 1}', style: AppTextStyles.cardTitle),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Subir foto',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 38,
                          minHeight: 38,
                        ),
                        iconSize: 20,
                        onPressed: bloqueado || indice == 0 ? null : onSubir,
                        icon: const Icon(Icons.arrow_upward),
                      ),
                      IconButton(
                        tooltip: 'Bajar foto',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 38,
                          minHeight: 38,
                        ),
                        iconSize: 20,
                        onPressed: bloqueado || indice == total - 1
                            ? null
                            : onBajar,
                        icon: const Icon(Icons.arrow_downward),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Eliminar foto',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              onPressed: bloqueado ? null : onEliminar,
              icon: const Icon(Icons.delete_outline, color: AppColors.rojo),
            ),
          ],
        ),
      ),
    );
  }
}

class _GaleriaAdminError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _GaleriaAdminError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 46, color: AppColors.rojo),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.grisTexto),
            ),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: onRetry, child: const Text('REINTENTAR')),
          ],
        ),
      ),
    );
  }
}
