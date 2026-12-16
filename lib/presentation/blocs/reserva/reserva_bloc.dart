import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../application/use_cases/agendar_turno.dart';
import '../../../application/use_cases/obtener_barberos_activos.dart';
import '../../../application/use_cases/obtener_catalogo_servicios.dart';
import '../../../application/use_cases/obtener_configuracion_agenda.dart';
import '../../../application/use_cases/obtener_horarios_disponibles.dart';
import '../../../domain/entities/barbero.dart';
import '../../utils/date_formatters.dart';
import '../../utils/demo_config.dart';
import 'reserva_event.dart';
import 'reserva_state.dart';

class ReservaBloc extends Bloc<ReservaEvent, ReservaState> {
  final ObtenerCatalogoServiciosUseCase _obtenerCatalogo;
  final ObtenerHorariosDisponiblesUseCase _obtenerHorarios;
  final AgendarTurnoUseCase _agendarTurno;
  final ObtenerConfiguracionAgendaUseCase? _obtenerConfiguracion;
  final ObtenerBarberosActivosUseCase? _obtenerBarberos;

  ReservaBloc(
    this._obtenerCatalogo,
    this._obtenerHorarios,
    this._agendarTurno, [
    this._obtenerConfiguracion,
    this._obtenerBarberos,
  ]) : super(const ReservaInitial()) {
    on<ReservaIniciada>(_onIniciada);
    on<ReservaServicioSeleccionado>(_onServicioSeleccionado);
    on<ReservaBarberoSeleccionado>(_onBarberoSeleccionado);
    on<ReservaFechaSeleccionada>(_onFechaSeleccionada);
    on<ReservaHorarioSeleccionado>(_onHorarioSeleccionado);
    on<ReservaConfirmada>(_onConfirmada);
    on<ReservaMensajeLimpiado>(_onMensajeLimpiado);
  }

  Future<void> _onIniciada(
    ReservaIniciada event,
    Emitter<ReservaState> emit,
  ) async {
    var fecha = soloFecha(event.fecha);
    emit(const ReservaLoading());
    await DemoConfig.pausa();

    try {
      DemoConfig.maybeThrowOnce();
      final servicios = await _obtenerCatalogo.execute();
      if (servicios.isEmpty) {
        emit(const ReservaError('No hay servicios disponibles.'));
        return;
      }

      final barberos = _obtenerBarberos == null
          ? const <Barbero>[]
          : await _obtenerBarberos.execute();
      if (_obtenerBarberos != null && barberos.isEmpty) {
        emit(const ReservaError('No hay barberos disponibles.'));
        return;
      }

      final configuracion = await _obtenerConfiguracion?.execute();
      final diasLaborales =
          configuracion?.diasLaborales ??
          const <int>{1, 2, 3, 4, 5, 6, 7};

      if (event.ajustarDiaLaboral && !diasLaborales.contains(fecha.weekday)) {
        fecha = _siguienteDiaLaboral(fecha, diasLaborales);
      }

      final servicio = servicios.first;
      final barberoSeleccionado = event.barberoFijo;
      final horarios = await _obtenerHorarios.execute(
        fechaYMD: fechaYMD(fecha),
        servicio: servicio,
        barberoId: barberoSeleccionado?.id,
      );

      emit(
        ReservaLoaded(
          servicios: servicios,
          servicioSeleccionado: servicio,
          fecha: fecha,
          horarios: horarios,
          horaSeleccionada: null,
          diasLaborales: diasLaborales,
          barberos: barberos,
          barberoSeleccionado: barberoSeleccionado,
          barberoFijo: event.barberoFijo,
        ),
      );
    } catch (e) {
      emit(ReservaError(e.toString()));
    }
  }

  Future<void> _onServicioSeleccionado(
    ReservaServicioSeleccionado event,
    Emitter<ReservaState> emit,
  ) async {
    final actual = state;
    if (actual is! ReservaLoaded) return;

    final base = actual.copyWith(
      servicioSeleccionado: event.servicio,
      horarios: const [],
      horaSeleccionada: null,
      cargandoHorarios: true,
      errorMessage: null,
    );
    emit(base);
    await DemoConfig.pausa();

    try {
      final horarios = await _obtenerHorarios.execute(
        fechaYMD: fechaYMD(base.fecha),
        servicio: event.servicio,
        barberoId: base.barberoSeleccionado?.id,
      );
      emit(base.copyWith(horarios: horarios, cargandoHorarios: false));
    } catch (e) {
      emit(base.copyWith(cargandoHorarios: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onBarberoSeleccionado(
    ReservaBarberoSeleccionado event,
    Emitter<ReservaState> emit,
  ) async {
    final actual = state;
    if (actual is! ReservaLoaded || actual.barberoFijo != null) return;
    if (actual.servicioSeleccionado == null) return;

    final base = actual.copyWith(
      barberoSeleccionado: event.barbero,
      horarios: const [],
      horaSeleccionada: null,
      cargandoHorarios: true,
      errorMessage: null,
    );
    emit(base);
    await DemoConfig.pausa();

    try {
      final horarios = await _obtenerHorarios.execute(
        fechaYMD: fechaYMD(base.fecha),
        servicio: actual.servicioSeleccionado!,
        barberoId: event.barbero?.id,
      );
      emit(base.copyWith(horarios: horarios, cargandoHorarios: false));
    } catch (e) {
      emit(base.copyWith(cargandoHorarios: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onFechaSeleccionada(
    ReservaFechaSeleccionada event,
    Emitter<ReservaState> emit,
  ) async {
    final actual = state;
    if (actual is! ReservaLoaded || actual.servicioSeleccionado == null) {
      return;
    }

    final fecha = soloFecha(event.fecha);
    final base = actual.copyWith(
      fecha: fecha,
      horarios: const [],
      horaSeleccionada: null,
      cargandoHorarios: true,
      errorMessage: null,
    );
    emit(base);
    await DemoConfig.pausa();

    try {
      final horarios = await _obtenerHorarios.execute(
        fechaYMD: fechaYMD(fecha),
        servicio: actual.servicioSeleccionado!,
        barberoId: actual.barberoSeleccionado?.id,
      );
      emit(base.copyWith(horarios: horarios, cargandoHorarios: false));
    } catch (e) {
      emit(base.copyWith(cargandoHorarios: false, errorMessage: e.toString()));
    }
  }

  void _onHorarioSeleccionado(
    ReservaHorarioSeleccionado event,
    Emitter<ReservaState> emit,
  ) {
    final actual = state;
    if (actual is! ReservaLoaded) return;
    emit(actual.copyWith(horaSeleccionada: event.hora, errorMessage: null));
  }

  Future<void> _onConfirmada(
    ReservaConfirmada event,
    Emitter<ReservaState> emit,
  ) async {
    final actual = state;
    if (actual is! ReservaLoaded) return;

    if (actual.servicioSeleccionado == null ||
        actual.horaSeleccionada == null) {
      emit(
        actual.copyWith(errorMessage: 'Seleccioná un servicio y un horario.'),
      );
      return;
    }

    final servicio = actual.servicioSeleccionado!;
    final hora = actual.horaSeleccionada!;
    emit(actual.copyWith(enviando: true, errorMessage: null));
    await DemoConfig.pausa();

    try {
      await _agendarTurno.execute(
        nombreCliente: event.nombre,
        telefonoCliente: event.telefono,
        servicioSeleccionado: servicio,
        fechaYMD: fechaYMD(actual.fecha),
        hora: hora,
        barberoId: actual.barberoSeleccionado?.id,
      );

      emit(
        ReservaSuccess(
          servicio: servicio,
          fecha: actual.fecha,
          hora: hora,
          nombre: event.nombre,
        ),
      );
    } catch (e) {
      emit(actual.copyWith(enviando: false, errorMessage: e.toString()));
    }
  }

  void _onMensajeLimpiado(
    ReservaMensajeLimpiado event,
    Emitter<ReservaState> emit,
  ) {
    final actual = state;
    if (actual is! ReservaLoaded || actual.errorMessage == null) return;
    emit(actual.copyWith(errorMessage: null));
  }

  DateTime _siguienteDiaLaboral(DateTime desde, Set<int> diasLaborales) {
    for (var i = 0; i < 7; i++) {
      final candidato = desde.add(Duration(days: i));
      if (diasLaborales.contains(candidato.weekday)) {
        return candidato;
      }
    }
    return desde;
  }
}
