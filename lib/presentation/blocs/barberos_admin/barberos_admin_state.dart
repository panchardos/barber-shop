import '../../../domain/entities/barbero.dart';

const _sinCambio = Object();

sealed class BarberosAdminState {
  const BarberosAdminState();
}

final class BarberosAdminInitial extends BarberosAdminState {
  const BarberosAdminInitial();
}

final class BarberosAdminLoading extends BarberosAdminState {
  const BarberosAdminLoading();
}

final class BarberosAdminLoaded extends BarberosAdminState {
  final List<Barbero> barberos;
  final bool guardando;
  final String? errorMessage;
  final String? successMessage;

  const BarberosAdminLoaded({
    required this.barberos,
    this.guardando = false,
    this.errorMessage,
    this.successMessage,
  });

  BarberosAdminLoaded copyWith({
    List<Barbero>? barberos,
    bool? guardando,
    Object? errorMessage = _sinCambio,
    Object? successMessage = _sinCambio,
  }) {
    return BarberosAdminLoaded(
      barberos: barberos ?? this.barberos,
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

final class BarberosAdminError extends BarberosAdminState {
  final String message;

  const BarberosAdminError(this.message);
}
