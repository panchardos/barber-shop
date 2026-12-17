import '../../domain/entities/configuracion_agenda.dart';
import '../../domain/exceptions/domain_exceptions.dart';
import '../../domain/ports/configuracion_repository.dart';

class ConfigurarAgendaUseCase {
  final ConfiguracionRepository _configRepository;

  ConfigurarAgendaUseCase(this._configRepository);

  Future<void> guardarHorario({
    required String apertura,
    required String cierre,
    required int duracionBloque,
    Set<int>? diasLaborales,
  }) async {
    final dias = diasLaborales ?? ConfiguracionAgenda.diasLaboralesPorDefecto;
    if (dias.isEmpty || dias.any((dia) => dia < 1 || dia > 7)) {
      throw ConfiguracionInvalidaException(
        'Seleccioná al menos un día de atención válido.',
      );
    }

    await _configRepository.saveHorarioAtencion(
      ConfiguracionAgenda(
        apertura: apertura,
        cierre: cierre,
        duracionBloqueMinutos: duracionBloque,
        diasLaborales: dias,
      ),
    );
  }

  Future<ConfiguracionAgenda> obtenerHorario() async {
    return await _configRepository.getHorarioAtencion();
  }
}
