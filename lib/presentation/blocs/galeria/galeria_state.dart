import '../../../domain/entities/foto_galeria.dart';

const _sinCambio = Object();

sealed class GaleriaState {
  const GaleriaState();
}

final class GaleriaInitial extends GaleriaState {
  const GaleriaInitial();
}

final class GaleriaLoading extends GaleriaState {
  const GaleriaLoading();
}

final class GaleriaLoaded extends GaleriaState {
  final List<FotoGaleria> fotos;
  final bool guardando;
  final String? errorMessage;
  final String? successMessage;

  const GaleriaLoaded({
    required this.fotos,
    this.guardando = false,
    this.errorMessage,
    this.successMessage,
  });

  GaleriaLoaded copyWith({
    List<FotoGaleria>? fotos,
    bool? guardando,
    Object? errorMessage = _sinCambio,
    Object? successMessage = _sinCambio,
  }) {
    return GaleriaLoaded(
      fotos: fotos ?? this.fotos,
      guardando: guardando ?? this.guardando,
      errorMessage: identical(errorMessage, _sinCambio)
          ? this.errorMessage
          : errorMessage as String?,
      successMessage: identical(successMessage, _sinCambio)
          ? this.successMessage
          : successMessage as String?,
    );
  }
}

final class GaleriaError extends GaleriaState {
  final String message;

  const GaleriaError(this.message);
}
