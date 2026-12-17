import '../../domain/entities/pausa.dart';
import '../../domain/exceptions/domain_exceptions.dart';
import '../../domain/ports/configuracion_repository.dart';
import '../../domain/ports/pausa_repository.dart';

class CrearPausaUseCase {
  final PausaRepository _pausaRepository;
  final ConfiguracionRepository _configuracionRepository;

  static int _secuencia = 0;

  CrearPausaUseCase(this._pausaRepository, this._configuracionRepository);

  Future<String> execute({
    TipoPausa tipo = TipoPausa.semanal,
    Set<int> diasSemana = const {},
    String? fechaInicio,
    String? fechaFin,
    bool todoElDia = false,
    String? horaInicio,
    String? horaFin,
    String? barberoId,
  }) async {
    final fechas = _normalizarFechas(
      tipo: tipo,
      fechaInicio: fechaInicio,
      fechaFin: fechaFin,
    );
    final dias = tipo == TipoPausa.semanal
        ? {...diasSemana}
        : <int>{};

    if (tipo == TipoPausa.semanal) {
      if (dias.isEmpty || dias.any((dia) => dia < 1 || dia > 7)) {
        throw PausaInvalidaException(
          'Seleccioná al menos un día válido para la pausa.',
        );
      }
    }

    String? inicio;
    String? fin;
    if (!todoElDia) {
      inicio = horaInicio?.trim();
      fin = horaFin?.trim();
      final inicioMin = inicio == null ? null : _horaAMinutos(inicio);
      final finMin = fin == null ? null : _horaAMinutos(fin);
      if (inicio == null ||
          fin == null ||
          inicioMin == null ||
          finMin == null) {
        throw PausaInvalidaException(
          'Las horas de la pausa deben tener formato HH:MM.',
        );
      }
      if (inicioMin >= finMin) {
        throw PausaInvalidaException(
          'La pausa debe comenzar antes de terminar.',
        );
      }

      final configuracion = await _configuracionRepository.getHorarioAtencion();
      final apertura = _horaAMinutos(configuracion.apertura);
      final cierre = _horaAMinutos(configuracion.cierre);
      if (apertura == null || cierre == null) {
        throw PausaInvalidaException(
          'El horario de atención configurado no es válido.',
        );
      }
      if (inicioMin < apertura || finMin > cierre) {
        throw PausaInvalidaException(
          'La pausa debe estar dentro del horario de atención.',
        );
      }
    }

    final barbero = barberoId?.trim();
    final barberoIdLimpio = barbero == null || barbero.isEmpty ? null : barbero;

    _secuencia++;
    final id = 'PAU-${DateTime.now().microsecondsSinceEpoch}-$_secuencia';

    await _pausaRepository.save(
      Pausa(
        id: id,
        tipo: tipo,
        diasSemana: dias,
        fechaInicio: fechas.$1,
        fechaFin: fechas.$2,
        todoElDia: todoElDia,
        horaInicio: todoElDia ? null : inicio,
        horaFin: todoElDia ? null : fin,
        barberoId: barberoIdLimpio,
      ),
    );

    return id;
  }

  (String?, String?) _normalizarFechas({
    required TipoPausa tipo,
    required String? fechaInicio,
    required String? fechaFin,
  }) {
    switch (tipo) {
      case TipoPausa.semanal:
        return (null, null);
      case TipoPausa.fecha:
        final fecha = fechaInicio?.trim() ?? '';
        if (!_fechaValida(fecha)) {
          throw PausaInvalidaException(
            'La fecha debe tener formato YYYY-MM-DD.',
          );
        }
        return (fecha, fecha);
      case TipoPausa.rango:
        final inicio = fechaInicio?.trim() ?? '';
        final fin = fechaFin?.trim() ?? '';
        if (!_fechaValida(inicio) || !_fechaValida(fin)) {
          throw PausaInvalidaException(
            'Las fechas deben tener formato YYYY-MM-DD.',
          );
        }
        if (inicio.compareTo(fin) > 0) {
          throw PausaInvalidaException(
            'La fecha de fin no puede ser anterior a la de inicio.',
          );
        }
        return (inicio, fin);
    }
  }

  bool _fechaValida(String fecha) {
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(fecha)) return false;
    final parsed = DateTime.tryParse(fecha);
    if (parsed == null) return false;
    final anio = parsed.year.toString().padLeft(4, '0');
    final mes = parsed.month.toString().padLeft(2, '0');
    final dia = parsed.day.toString().padLeft(2, '0');
    return '$anio-$mes-$dia' == fecha;
  }

  int? _horaAMinutos(String hora) {
    final partes = hora.split(':');
    if (partes.length != 2) return null;
    final horas = int.tryParse(partes[0]);
    final minutos = int.tryParse(partes[1]);
    if (horas == null ||
        minutos == null ||
        horas < 0 ||
        horas > 23 ||
        minutos < 0 ||
        minutos > 59) {
      return null;
    }
    return (horas * 60) + minutos;
  }
}
