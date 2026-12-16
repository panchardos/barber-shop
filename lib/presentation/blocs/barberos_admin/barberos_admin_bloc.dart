import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../application/use_cases/actualizar_barbero.dart';
import '../../../application/use_cases/crear_barbero.dart';
import '../../../application/use_cases/obtener_todos_barberos.dart';
import '../../utils/demo_config.dart';
import 'barberos_admin_event.dart';
import 'barberos_admin_state.dart';

class BarberosAdminBloc
    extends Bloc<BarberosAdminEvent, BarberosAdminState> {
  final ObtenerTodosBarberosUseCase _obtenerBarberos;
  final CrearBarberoUseCase _crearBarbero;
  final ActualizarBarberoUseCase _actualizarBarbero;

  BarberosAdminBloc(
    this._obtenerBarberos,
    this._crearBarbero,
    this._actualizarBarbero,
  ) : super(const BarberosAdminInitial()) {
    on<BarberosAdminCargados>(_onCargados);
    on<BarberoAgregado>(_onAgregado);
    on<BarberoActualizado>(_onActualizado);
    on<BarberosAdminMensajeLimpiado>(_onMensajeLimpiado);
  }

  Future<void> _onCargados(
    BarberosAdminCargados event,
    Emitter<BarberosAdminState> emit,
  ) async {
    emit(const BarberosAdminLoading());
    await DemoConfig.pausa();
    try {
      final barberos = await _obtenerBarberos.execute();
      emit(BarberosAdminLoaded(barberos: barberos));
    } catch (e) {
      emit(BarberosAdminError(e.toString()));
    }
  }

  Future<void> _onAgregado(
    BarberoAgregado event,
    Emitter<BarberosAdminState> emit,
  ) async {
    final actual = await _estadoBase();
    emit(
      actual.copyWith(
        guardando: true,
        errorMessage: null,
        successMessage: null,
      ),
    );
    await DemoConfig.pausa();

    try {
      await _crearBarbero.execute(
        nombre: event.nombre,
        usuario: event.usuario,
        password: event.password,
      );
      final barberos = await _obtenerBarberos.execute();
      emit(
        BarberosAdminLoaded(
          barberos: barberos,
          successMessage: 'Barbero creado correctamente.',
        ),
      );
    } catch (e) {
      emit(actual.copyWith(guardando: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onActualizado(
    BarberoActualizado event,
    Emitter<BarberosAdminState> emit,
  ) async {
    final actual = await _estadoBase();
    emit(
      actual.copyWith(
        guardando: true,
        errorMessage: null,
        successMessage: null,
      ),
    );
    await DemoConfig.pausa();

    try {
      await _actualizarBarbero.execute(
        id: event.id,
        nombre: event.nombre,
        usuario: event.usuario,
        activo: event.activo,
        password: event.password,
      );
      final barberos = await _obtenerBarberos.execute();
      emit(
        BarberosAdminLoaded(
          barberos: barberos,
          successMessage: 'Barbero actualizado correctamente.',
        ),
      );
    } catch (e) {
      emit(actual.copyWith(guardando: false, errorMessage: e.toString()));
    }
  }

  void _onMensajeLimpiado(
    BarberosAdminMensajeLimpiado event,
    Emitter<BarberosAdminState> emit,
  ) {
    final actual = state;
    if (actual is! BarberosAdminLoaded) return;
    if (actual.errorMessage == null && actual.successMessage == null) return;
    emit(actual.copyWith(errorMessage: null, successMessage: null));
  }

  Future<BarberosAdminLoaded> _estadoBase() async {
    final actual = state;
    if (actual is BarberosAdminLoaded) return actual;
    return BarberosAdminLoaded(barberos: await _obtenerBarberos.execute());
  }
}
