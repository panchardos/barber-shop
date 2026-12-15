import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../application/use_cases/eliminar_foto_galeria.dart';
import '../../../application/use_cases/obtener_galeria.dart';
import '../../../application/use_cases/reordenar_galeria.dart';
import '../../../application/use_cases/subir_foto_galeria.dart';
import '../../utils/demo_config.dart';
import 'galeria_event.dart';
import 'galeria_state.dart';

class GaleriaBloc extends Bloc<GaleriaEvent, GaleriaState> {
  final ObtenerGaleriaUseCase _obtenerGaleria;
  final SubirFotoGaleriaUseCase _subirFoto;
  final EliminarFotoGaleriaUseCase _eliminarFoto;
  final ReordenarGaleriaUseCase _reordenar;

  GaleriaBloc(
    this._obtenerGaleria,
    this._subirFoto,
    this._eliminarFoto,
    this._reordenar,
  ) : super(const GaleriaInitial()) {
    on<GaleriaCargada>(_onCargada);
    on<GaleriaFotoSubida>(_onSubida);
    on<GaleriaFotoEliminada>(_onEliminada);
    on<GaleriaFotoMovida>(_onMovida);
    on<GaleriaMensajeLimpiado>(_onMensajeLimpiado);
  }

  Future<void> _onCargada(
    GaleriaCargada event,
    Emitter<GaleriaState> emit,
  ) async {
    emit(const GaleriaLoading());
    await DemoConfig.pausa();
    try {
      final fotos = await _obtenerGaleria.execute();
      emit(GaleriaLoaded(fotos: fotos));
    } catch (e) {
      emit(GaleriaError(e.toString()));
    }
  }

  Future<void> _onSubida(
    GaleriaFotoSubida event,
    Emitter<GaleriaState> emit,
  ) async {
    final actual = state;
    if (actual is! GaleriaLoaded) return;

    if (actual.fotos.length >= SubirFotoGaleriaUseCase.maxFotos) {
      emit(
        actual.copyWith(
          errorMessage:
              'La galería permite hasta ${SubirFotoGaleriaUseCase.maxFotos} fotos.',
          successMessage: null,
        ),
      );
      return;
    }

    emit(
      actual.copyWith(
        guardando: true,
        errorMessage: null,
        successMessage: null,
      ),
    );
    await DemoConfig.pausa();

    try {
      await _subirFoto.execute(
        bytes: event.bytes,
        contentType: event.contentType,
      );
      final fotos = await _obtenerGaleria.execute();
      emit(
        GaleriaLoaded(
          fotos: fotos,
          successMessage: 'Foto subida correctamente.',
        ),
      );
    } catch (e) {
      emit(actual.copyWith(guardando: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onEliminada(
    GaleriaFotoEliminada event,
    Emitter<GaleriaState> emit,
  ) async {
    final actual = state;
    if (actual is! GaleriaLoaded) return;

    emit(
      actual.copyWith(
        guardando: true,
        errorMessage: null,
        successMessage: null,
      ),
    );
    await DemoConfig.pausa();

    try {
      await _eliminarFoto.execute(event.id);
      final fotos = await _obtenerGaleria.execute();
      emit(
        GaleriaLoaded(
          fotos: fotos,
          successMessage: 'Foto eliminada correctamente.',
        ),
      );
    } catch (e) {
      emit(actual.copyWith(guardando: false, errorMessage: e.toString()));
    }
  }

  Future<void> _onMovida(
    GaleriaFotoMovida event,
    Emitter<GaleriaState> emit,
  ) async {
    final actual = state;
    if (actual is! GaleriaLoaded) return;

    final index = actual.fotos.indexWhere((foto) => foto.id == event.id);
    final destino = index + event.direccion;
    if (index < 0 || destino < 0 || destino >= actual.fotos.length) return;

    final ids = actual.fotos.map((foto) => foto.id).toList();
    final movido = ids.removeAt(index);
    ids.insert(destino, movido);

    emit(
      actual.copyWith(
        guardando: true,
        errorMessage: null,
        successMessage: null,
      ),
    );
    await DemoConfig.pausa();

    try {
      await _reordenar.execute(ids);
      final fotos = await _obtenerGaleria.execute();
      emit(GaleriaLoaded(fotos: fotos));
    } catch (e) {
      emit(actual.copyWith(guardando: false, errorMessage: e.toString()));
    }
  }

  void _onMensajeLimpiado(
    GaleriaMensajeLimpiado event,
    Emitter<GaleriaState> emit,
  ) {
    final actual = state;
    if (actual is! GaleriaLoaded) return;
    if (actual.errorMessage == null && actual.successMessage == null) return;
    emit(actual.copyWith(errorMessage: null, successMessage: null));
  }
}
