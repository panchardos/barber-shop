import '../../domain/entities/turno.dart';
import '../../domain/ports/turno_repository.dart';

class ObtenerTurnosPorDiaUseCase {
  final TurnoRepository _turnoRepository;

  ObtenerTurnosPorDiaUseCase(this._turnoRepository);

  Future<List<Turno>> execute(String fechaYMD, {String? barberoId}) async {
    final turnos = await _turnoRepository.findByDate(
      fechaYMD,
      barberoId: barberoId,
    );
    // Ordenamos por hora para que la agenda se vea bien cronológicamente
    turnos.sort((a, b) {
      final porHora = a.hora.compareTo(b.hora);
      if (porHora != 0) return porHora;
      return (a.barberoNombre ?? '').compareTo(b.barberoNombre ?? '');
    });
    return turnos;
  }
}
