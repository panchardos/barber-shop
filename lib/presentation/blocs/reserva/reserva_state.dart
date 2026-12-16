import '../../../domain/entities/barbero.dart';
import '../../../domain/entities/servicio.dart';

const _sinCambio = Object();

sealed class ReservaState {
  const ReservaState();
}

final class ReservaInitial extends ReservaState {
  const ReservaInitial();
}

final class ReservaLoading extends ReservaState {
  const ReservaLoading();
}

final class ReservaLoaded extends ReservaState {
  final List<Servicio> servicios;
  final Servicio? servicioSeleccionado;
  final DateTime fecha;
  final List<String> horarios;
  final String? horaSeleccionada;
  final bool cargandoHorarios;
  final bool enviando;
  final String? errorMessage;
  final Set<int> diasLaborales;
  final List<Barbero> barberos;
  final Barbero? barberoSeleccionado;
  final Barbero? barberoFijo;

  const ReservaLoaded({
    required this.servicios,
    required this.servicioSeleccionado,
    required this.fecha,
    required this.horarios,
    required this.horaSeleccionada,
    this.cargandoHorarios = false,
    this.enviando = false,
    this.errorMessage,
    this.diasLaborales = const {1, 2, 3, 4, 5, 6, 7},
    this.barberos = const [],
    this.barberoSeleccionado,
    this.barberoFijo,
  });

  ReservaLoaded copyWith({
    List<Servicio>? servicios,
    Object? servicioSeleccionado = _sinCambio,
    DateTime? fecha,
    List<String>? horarios,
    Object? horaSeleccionada = _sinCambio,
    bool? cargandoHorarios,
    bool? enviando,
    Object? errorMessage = _sinCambio,
    Set<int>? diasLaborales,
    List<Barbero>? barberos,
    Object? barberoSeleccionado = _sinCambio,
    Object? barberoFijo = _sinCambio,
  }) {
    return ReservaLoaded(
      servicios: servicios ?? this.servicios,
      servicioSeleccionado: identical(servicioSeleccionado, _sinCambio)
          ? this.servicioSeleccionado
          : servicioSeleccionado as Servicio?,
      fecha: fecha ?? this.fecha,
      horarios: horarios ?? this.horarios,
      horaSeleccionada: identical(horaSeleccionada, _sinCambio)
          ? this.horaSeleccionada
          : horaSeleccionada as String?,
      cargandoHorarios: cargandoHorarios ?? this.cargandoHorarios,
      enviando: enviando ?? this.enviando,
      errorMessage: identical(errorMessage, _sinCambio)
          ? this.errorMessage
          : errorMessage as String?,
      diasLaborales: diasLaborales ?? this.diasLaborales,
      barberos: barberos ?? this.barberos,
      barberoSeleccionado: identical(barberoSeleccionado, _sinCambio)
          ? this.barberoSeleccionado
          : barberoSeleccionado as Barbero?,
      barberoFijo: identical(barberoFijo, _sinCambio)
          ? this.barberoFijo
          : barberoFijo as Barbero?,
    );
  }
}

final class ReservaSuccess extends ReservaState {
  final Servicio servicio;
  final DateTime fecha;
  final String hora;
  final String nombre;

  const ReservaSuccess({
    required this.servicio,
    required this.fecha,
    required this.hora,
    required this.nombre,
  });
}

final class ReservaError extends ReservaState {
  final String message;

  const ReservaError(this.message);
}
