import '../../domain/entities/bloqueo.dart';
import '../../domain/entities/configuracion_agenda.dart';
import '../../domain/entities/servicio.dart';
import '../../domain/entities/turno.dart';
import '../../domain/ports/barbero_repository.dart';
import '../../domain/ports/bloqueo_repository.dart';
import '../../domain/ports/configuracion_repository.dart';
import '../../domain/ports/turno_repository.dart';
import '../../domain/services/disponibilidad_horaria_service.dart';

class ObtenerHorariosDisponiblesUseCase {
  final TurnoRepository _turnoRepository;
  final ConfiguracionRepository _configuracionRepository;
  final DisponibilidadHorariaService _disponibilidadService;
  final BloqueoRepository? _bloqueoRepository;
  final BarberoRepository? _barberoRepository;

  ObtenerHorariosDisponiblesUseCase(
    this._turnoRepository,
    this._configuracionRepository,
    this._disponibilidadService, [
    this._bloqueoRepository,
    this._barberoRepository,
  ]);

  Future<List<String>> execute({
    required String fechaYMD,
    required Servicio servicio,
    DateTime? ahora,
    String? barberoId,
  }) async {
    if (fechaYMD.trim().isEmpty) {
      throw Exception("La fecha es obligatoria para calcular los horarios.");
    }

    final configuracion = await _configuracionRepository.getHorarioAtencion();
    final ocupados = await _turnoRepository.findOcupadosByDate(fechaYMD);
    final bloqueos =
        await _bloqueoRepository?.findByDate(fechaYMD) ?? const [];

    final barberoRepository = _barberoRepository;
    if (barberoRepository == null) {
      return _disponibilidadService.calcularHorariosDisponibles(
        fechaYMD: fechaYMD,
        configuracion: configuracion,
        servicio: servicio,
        turnosDelDia: ocupados,
        bloqueos: bloqueos,
        ahora: ahora,
      );
    }

    final activos = await barberoRepository.findActivos();
    if (barberoId != null) {
      if (!activos.any((barbero) => barbero.id == barberoId)) {
        return const [];
      }
      return _calcularParaBarbero(
        barberoId: barberoId,
        fechaYMD: fechaYMD,
        configuracion: configuracion,
        servicio: servicio,
        ocupados: ocupados,
        bloqueos: bloqueos,
        ahora: ahora,
      );
    }

    if (activos.isEmpty) return const [];

    final unidos = <String>{};
    for (final barbero in activos) {
      unidos.addAll(
        _calcularParaBarbero(
          barberoId: barbero.id,
          fechaYMD: fechaYMD,
          configuracion: configuracion,
          servicio: servicio,
          ocupados: ocupados,
          bloqueos: bloqueos,
          ahora: ahora,
        ),
      );
    }

    final horarios = unidos.toList()..sort();
    return horarios;
  }

  List<String> _calcularParaBarbero({
    required String barberoId,
    required String fechaYMD,
    required ConfiguracionAgenda configuracion,
    required Servicio servicio,
    required List<Turno> ocupados,
    required List<Bloqueo> bloqueos,
    DateTime? ahora,
  }) {
    final turnosDelBarbero = ocupados
        .where(
          (turno) => turno.barberoId == null || turno.barberoId == barberoId,
        )
        .toList();
    return _disponibilidadService.calcularHorariosDisponibles(
      fechaYMD: fechaYMD,
      configuracion: configuracion,
      servicio: servicio,
      turnosDelDia: turnosDelBarbero,
      bloqueos: bloqueos,
      ahora: ahora,
    );
  }
}
