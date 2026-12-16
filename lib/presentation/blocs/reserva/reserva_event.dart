import '../../../domain/entities/barbero.dart';
import '../../../domain/entities/servicio.dart';

sealed class ReservaEvent {
  const ReservaEvent();
}

final class ReservaIniciada extends ReservaEvent {
  final DateTime fecha;
  final bool ajustarDiaLaboral;
  final Barbero? barberoFijo;

  const ReservaIniciada(
    this.fecha, {
    this.ajustarDiaLaboral = false,
    this.barberoFijo,
  });
}

final class ReservaServicioSeleccionado extends ReservaEvent {
  final Servicio servicio;

  const ReservaServicioSeleccionado(this.servicio);
}

final class ReservaBarberoSeleccionado extends ReservaEvent {
  final Barbero? barbero;

  const ReservaBarberoSeleccionado(this.barbero);
}

final class ReservaFechaSeleccionada extends ReservaEvent {
  final DateTime fecha;

  const ReservaFechaSeleccionada(this.fecha);
}

final class ReservaHorarioSeleccionado extends ReservaEvent {
  final String hora;

  const ReservaHorarioSeleccionado(this.hora);
}

final class ReservaConfirmada extends ReservaEvent {
  final String nombre;
  final String telefono;

  const ReservaConfirmada({required this.nombre, required this.telefono});
}

final class ReservaMensajeLimpiado extends ReservaEvent {
  const ReservaMensajeLimpiado();
}
