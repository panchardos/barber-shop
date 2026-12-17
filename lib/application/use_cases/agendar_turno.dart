import '../../domain/entities/barbero.dart';
import '../../domain/entities/cliente.dart';
import '../../domain/entities/pausa.dart';
import '../../domain/entities/servicio.dart';
import '../../domain/entities/turno.dart';
import '../../domain/exceptions/domain_exceptions.dart';
import '../../domain/ports/barbero_repository.dart';
import '../../domain/ports/bloqueo_repository.dart';
import '../../domain/ports/configuracion_repository.dart';
import '../../domain/ports/pausa_repository.dart';
import '../../domain/ports/turno_repository.dart';
import '../../domain/services/disponibilidad_horaria_service.dart';

class AgendarTurnoUseCase {
  final TurnoRepository _turnoRepository;
  final ConfiguracionRepository _configuracionRepository;
  final DisponibilidadHorariaService _disponibilidadService;
  final BloqueoRepository? _bloqueoRepository;
  final BarberoRepository? _barberoRepository;
  final PausaRepository? _pausaRepository;

  static int _secuencia = 0;

  AgendarTurnoUseCase(
    this._turnoRepository,
    this._configuracionRepository,
    this._disponibilidadService, [
    this._bloqueoRepository,
    this._barberoRepository,
    this._pausaRepository,
  ]);

  /// Ejecuta la acción de agendar un turno.
  /// Retorna el ID único del turno generado.
  Future<String> execute({
    required String nombreCliente,
    required String telefonoCliente,
    required Servicio servicioSeleccionado,
    required String fechaYMD,
    required String hora,
    String? barberoId,
  }) async {
    if (nombreCliente.trim().isEmpty || telefonoCliente.trim().isEmpty) {
      throw Exception("Los datos personales del cliente son obligatorios.");
    }
    if (fechaYMD.trim().isEmpty || hora.trim().isEmpty) {
      throw Exception("La fecha y la hora son obligatorias.");
    }

    final configuracion = await _configuracionRepository.getHorarioAtencion();
    final ocupados = await _turnoRepository.findOcupadosByDate(fechaYMD);
    final bloqueos =
        await _bloqueoRepository?.findByDate(fechaYMD) ?? const [];
    final pausas = await _pausaRepository?.findAll() ?? const <Pausa>[];

    Barbero? barberoElegido;
    final barberoRepository = _barberoRepository;
    if (barberoRepository == null) {
      final disponible = _disponibilidadService.estaDisponible(
        fechaYMD: fechaYMD,
        hora: hora,
        configuracion: configuracion,
        servicio: servicioSeleccionado,
        turnosDelDia: ocupados,
        bloqueos: bloqueos,
        pausas: pausas,
      );
      if (!disponible) {
        throw HorarioNoDisponibleException(fechaYMD, hora);
      }
    } else {
      final activos = await barberoRepository.findActivos();
      final candidatos = barberoId == null
          ? activos
          : activos.where((barbero) => barbero.id == barberoId).toList();

      for (final barbero in candidatos) {
        final turnosDelBarbero = ocupados
            .where(
              (turno) =>
                  turno.barberoId == null || turno.barberoId == barbero.id,
            )
            .toList();
        final disponible = _disponibilidadService.estaDisponible(
          fechaYMD: fechaYMD,
          hora: hora,
          configuracion: configuracion,
          servicio: servicioSeleccionado,
          turnosDelDia: turnosDelBarbero,
          bloqueos: bloqueos,
          pausas: pausas,
          barberoId: barbero.id,
        );
        if (disponible) {
          barberoElegido = barbero;
          break;
        }
      }

      if (barberoElegido == null) {
        throw HorarioNoDisponibleException(fechaYMD, hora);
      }
    }

    _secuencia++;
    final idUnico = "TRN-${DateTime.now().microsecondsSinceEpoch}-$_secuencia";

    final nuevoTurno = Turno(
      id: idUnico,
      cliente: Cliente(nombre: nombreCliente, telefono: telefonoCliente),
      servicio: servicioSeleccionado,
      fechaYMD: fechaYMD,
      hora: hora,
      barberoId: barberoElegido?.id,
      barberoNombre: barberoElegido?.nombre,
    );

    await _turnoRepository.save(nuevoTurno);

    return idUnico;
  }
}
