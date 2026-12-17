import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../application/use_cases/crear_pausa.dart';
import '../../../application/use_cases/eliminar_pausa.dart';
import '../../../application/use_cases/obtener_barberos_activos.dart';
import '../../../application/use_cases/obtener_pausas.dart';
import '../../utils/demo_config.dart';
import 'pausas_admin_event.dart';
import 'pausas_admin_state.dart';

class PausasAdminBloc extends Bloc<PausasAdminEvent, PausasAdminState> {
  final ObtenerPausasUseCase _obtenerPausas;
  final CrearPausaUseCase _crearPausa;
  final EliminarPausaUseCase _eliminarPausa;
  final ObtenerBarberosActivosUseCase _obtenerBarberos;

  PausasAdminBloc(
    this._obtenerPausas,
    this._crearPausa,
    this._eliminarPausa,
    this._obtenerBarberos,
  ) : super(const PausasAdminInitial()) {
    on<PausasAdminCargadas>(_onCargadas);
    on<PausaAgregada>(_onAgregada);
    on<PausaEliminada>(_onEliminada);
    on<PausasAdminMensajeLimpiado>(_onMensajeLimpiado);
  }

  Future<void> _onCargadas(
    PausasAdminCargadas event,
    Emitter<PausasAdminState> emit,
  ) async {
    emit(const PausasAdminLoading());
    await DemoConfig.pausa();
    try {
      final pausas = await _obtenerPausas.execute();
      final barberos = await _obtenerBarberos.execute();
      emit(PausasAdminLoaded(pausas: pausas, barberos: barberos));
    } catch (e) {
      emit(PausasAdminError(e.toString()));
    }
  }

  Future<void> _onAgregada(
    PausaAgregada event,
    Emitter<PausasAdminState> emit,
  ) async {
    final actual = state;
    if (actual is! PausasAdminLoaded) return;

    emit(
      actual.copyWith(
        guardando: true,
        errorMessage: null,
        successMessage: null,
      ),
    );
    await DemoConfig.pausa();

    try {
      await _crearPausa.execute(
        tipo: event.tipo,
        diasSemana: event.diasSemana,
        fechaInicio: event.fechaInicio,
        fechaFin: event.fechaFin,
        todoElDia: event.todoElDia,
        horaInicio: event.horaInicio,
        horaFin: event.horaFin,
        barberoId: event.barberoId,
      );
      final pausas = await _obtenerPausas.execute();
      emit(
        actual.copyWith(
          pausas: pausas,
          guardando: false,
          successMessage: 'Pausa agregada correctamente.',
        ),
      );
    } catch (e) {
      emit(actual.copyWith(guardando: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onEliminada(
    PausaEliminada event,
    Emitter<PausasAdminState> emit,
  ) async {
    final actual = state;
    if (actual is! PausasAdminLoaded) return;

    emit(
      actual.copyWith(
        eliminando: true,
        errorMessage: null,
        successMessage: null,
      ),
    );
    await DemoConfig.pausa();

    try {
      await _eliminarPausa.execute(event.id);
      final pausas = await _obtenerPausas.execute();
      emit(
        actual.copyWith(
          pausas: pausas,
          eliminando: false,
          successMessage: 'Pausa eliminada correctamente.',
        ),
      );
    } catch (e) {
      emit(actual.copyWith(eliminando: false, errorMessage: e.toString()));
    }
  }

  void _onMensajeLimpiado(
    PausasAdminMensajeLimpiado event,
    Emitter<PausasAdminState> emit,
  ) {
    final actual = state;
    if (actual is! PausasAdminLoaded) return;
    if (actual.errorMessage == null && actual.successMessage == null) return;
    emit(actual.copyWith(errorMessage: null, successMessage: null));
  }
}
