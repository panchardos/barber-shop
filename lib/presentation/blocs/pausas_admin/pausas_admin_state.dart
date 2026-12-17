import '../../../domain/entities/barbero.dart';
import '../../../domain/entities/pausa.dart';

const _sinCambio = Object();

sealed class PausasAdminState {
  const PausasAdminState();
}

final class PausasAdminInitial extends PausasAdminState {
  const PausasAdminInitial();
}

final class PausasAdminLoading extends PausasAdminState {
  const PausasAdminLoading();
}

final class PausasAdminError extends PausasAdminState {
  final String message;

  const PausasAdminError(this.message);
}

final class PausasAdminLoaded extends PausasAdminState {
  final List<Pausa> pausas;
  final List<Barbero> barberos;
  final bool guardando;
  final bool eliminando;
  final String? errorMessage;
  final String? successMessage;

  const PausasAdminLoaded({
    required this.pausas,
    this.barberos = const [],
    this.guardando = false,
    this.eliminando = false,
    this.errorMessage,
    this.successMessage,
  });

  PausasAdminLoaded copyWith({
    List<Pausa>? pausas,
    List<Barbero>? barberos,
    bool? guardando,
    bool? eliminando,
    Object? errorMessage = _sinCambio,
    Object? successMessage = _sinCambio,
  }) {
    return PausasAdminLoaded(
      pausas: pausas ?? this.pausas,
      barberos: barberos ?? this.barberos,
      guardando: guardando ?? this.guardando,
      eliminando: eliminando ?? this.eliminando,
      errorMessage: identical(errorMessage, _sinCambio)
          ? this.errorMessage
          : errorMessage as String?,
      successMessage: identical(successMessage, _sinCambio)
          ? this.successMessage
          : successMessage as String?,
    );
  }
}
